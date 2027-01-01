-- SPDX-License-Identifier: Apache-2.0
-- Server-side self-hosted FSX SDK bridge inside `pr_bridge`.
-- Loads @fsx_core/server/sdk.lua dynamically ONLY inside `pr_bridge` when `fsx_core`
-- is started/starting, keeping non-FSX deployments unaffected and avoiding per-consumer
-- fsx_grants.

if _G.__pr_bridge_fsx_host_server then
    return _G.__pr_bridge_fsx_host_server
end

assert(PRCore.context == "server", "fsx host_server must run on the server")
assert(GetCurrentResourceName() == "pr_bridge", "fsx host_server must only run inside pr_bridge")

local Ops = PRCore.load("@pr_bridge/bridge/frameworks/fsx/ops", _ENV)

local function getFsxConfig()
    return (Config and Config.FSX) or {}
end

local function getMinorDigits()
    local cfg = getFsxConfig()
    return tonumber(cfg.MinorDigits) or 0
end

local function mapAccountKind(account)
    local cfg = getFsxConfig()
    local defaults = cfg.DefaultAccounts or {}
    local key = tostring(account or ""):lower()
    if key == "" or key == "cash" or key == "money" then
        return defaults.cash or "cash"
    end
    if key == "bank" then
        return defaults.bank or "bank"
    end
    if key == "black" or key == "black_money" then
        return defaults.black
    end
    return key
end

local function buildAllowedSet()
    local set = {}
    local cfg = getFsxConfig()
    if type(cfg.AllowedResources) == "table" then
        for _, res in ipairs(cfg.AllowedResources) do
            if type(res) == "string" and res ~= "" then
                set[res] = true
            end
        end
        for k, v in pairs(cfg.AllowedResources) do
            if type(k) == "string" and v == true then
                set[k] = true
            end
        end
    end
    return set
end

local function assertAllowed(invokingResource, isWrite)
    if not isWrite then return true end
    local cfg = getFsxConfig()
    if cfg.StrictCallerPolicy ~= true then return true end
    if invokingResource == nil or invokingResource == "" or invokingResource == "pr_bridge" then
        return true
    end
    local allowed = buildAllowedSet()
    if allowed[invokingResource] == true then return true end
    return false, ("caller_not_allowed:%s"):format(tostring(invokingResource))
end

local function loadFsxServerSdk()
    if type(_G.FSX) == "table" and type(_G.FSX.actor) == "function" then
        return _G.FSX
    end

    local state = GetResourceState("fsx_core")
    if state ~= "started" and state ~= "starting" then
        return nil
    end

    local chunk = LoadResourceFile("fsx_core", "server/sdk.lua")
    if not chunk then return nil end

    local fn, err = load(chunk, "@@fsx_core/server/sdk.lua", "t", _ENV)
    if not fn then
        if Debug then
            Debug("ERROR", ("[fsx] failed to compile @fsx_core/server/sdk.lua: %s"):format(tostring(err)))
        end
        return nil
    end

    local ok, runErr = pcall(fn)
    if not ok then
        if Debug then
            Debug("ERROR", ("[fsx] failed to execute @fsx_core/server/sdk.lua: %s"):format(tostring(runErr)))
        end
        return nil
    end

    return _G.FSX or _ENV.FSX
end

local function getSdk()
    local sdk = _G.FSX or _ENV.FSX
    if type(sdk) == "table" and type(sdk.actor) == "function" then
        return sdk
    end
    return loadFsxServerSdk()
end

local function serializeProfile(sdk, actor)
    if not actor then return nil end
    local profile = sdk.player(actor, "profile") or {}
    local job = sdk.player(actor, "job")
    local groups = sdk.player(actor, "groups") or {}
    local accounts = sdk.player(actor, "accounts") or {}
    local status = sdk.player(actor, "status") or {}
    local licenses = sdk.player(actor, "licenses") or {}

    local firstName = profile.firstName or profile.first_name or ""
    local lastName = profile.lastName or profile.last_name or ""
    local fullName = (firstName .. " " .. lastName):match("^%s*(.-)%s*$")
    if fullName == "" then
        fullName = profile.name or profile.displayName or actor.characterId or ""
    end

    local money = {}
    for kind, amountStr in pairs(accounts) do
        money[kind] = Ops.FromMinorUnits(amountStr, getMinorDigits()) or 0
    end

    local formattedJob = {
        name = job and job.groupId or "",
        label = job and (job.label or job.groupId) or "",
        grade = job and (tonumber(job.grade) or 0) or 0,
        gradeLabel = job and (job.gradeLabel or tostring(job.grade or 0)) or "",
        gradeName = job and (job.gradeLabel or tostring(job.grade or 0)) or "",
        onduty = job and (job.onDuty ~= false) or false,
        boss = job and (job.isBoss == true) or false,
    }

    return {
        source = tonumber(actor.source),
        id = actor.characterId,
        characterId = actor.characterId,
        identifier = actor.characterId,
        citizenid = actor.characterId,
        firstName = firstName,
        lastName = lastName,
        fullName = fullName,
        name = fullName,
        dob = profile.dob or profile.dateOfBirth or profile.birthdate,
        gender = profile.gender or profile.sex,
        job = formattedJob,
        groups = groups,
        money = money,
        accounts = money,
        status = status,
        licenses = licenses,
        profile = profile,
    }
end

local function listAllInventoryItems(sdk, actor)
    local all = {}
    local cursor = nil
    local bagVersion = nil
    for _ = 1, 20 do
        local page, err = sdk.inventory.list(actor, cursor)
        if err or type(page) ~= "table" then break end
        if page.version ~= nil then bagVersion = page.version end
        for _, entry in ipairs(page.items or {}) do
            all[#all + 1] = entry
        end
        if not page.nextCursor then break end
        cursor = page.nextCursor
    end
    return all, bagVersion
end

local function formatInventoryList(sdk, actor)
    local catalog = sdk.inventory.catalog() or {}
    local items = listAllInventoryItems(sdk, actor)
    local out = {}
    for _, entry in ipairs(items) do
        local def = catalog[entry.itemId] or {}
        out[#out + 1] = {
            slot = tonumber(entry.slot) or 0,
            name = entry.itemId,
            label = def.label or entry.itemId,
            count = tonumber(entry.quantity) or 0,
            amount = tonumber(entry.quantity) or 0,
            weight = tonumber(def.massG or def.mass_g) or 0,
            instanceId = entry.instanceId,
            metadata = type(entry.metadata) == "table" and entry.metadata or {},
        }
    end
    return out
end

local function resolveStashId(rawName)
    local cfg = getFsxConfig()
    local prefix = cfg.StashPrefix or "pr_"
    return Ops.ToFsxId(rawName, prefix)
end

local function getActorForGroup(sdk, source, groupId)
    if source ~= nil then
        local actor = sdk.actor(tonumber(source))
        if actor then return actor end
    end
    if type(groupId) == "string" and groupId ~= "" then
        for _, actor in ipairs(sdk.players() or {}) do
            local groups = sdk.player(actor, "groups")
            if type(groups) == "table" then
                for _, m in ipairs(groups) do
                    if m.groupId == groupId then
                        return actor
                    end
                end
            end
        end
    end
    return nil
end

local function findDataItem(page, key)
    if type(page) ~= "table" or type(page.items) ~= "table" then return nil end
    for _, item in ipairs(page.items) do
        if type(item) == "table" and item.key == key then
            return item
        end
    end
    return nil
end

local function readDataKey(sdk, actor, key)
    local page, err = sdk.data.get(actor, { keys = { key } })
    if err then return nil, nil, err end
    local item = findDataItem(page, key)
    if not item then return nil, 0, nil end
    return item.value, item.version or 0, nil
end

local function readSharedKey(sdk, key)
    local page, err = sdk.data.getShared({ keys = { key } })
    if err then return nil, nil, err end
    local item = findDataItem(page, key)
    if not item then return nil, 0, nil end
    return item.value, item.version or 0, nil
end

local function readAccountKey(sdk, actorOrAccount, key)
    local page, err = sdk.data.getAccount(actorOrAccount, { keys = { key } })
    if err then return nil, nil, err end
    local item = findDataItem(page, key)
    if not item then return nil, 0, nil end
    return item.value, item.version or 0, nil
end

local usableItemHandlers = {}
local writeOps = {
    setPlayerJob = true,
    setPlayerDuty = true,
    addMoney = true,
    removeMoney = true,
    setStatus = true,
    addStatus = true,
    setMetadata = true,
    registerUsableItem = true,
    addJobAccountBalance = true,
    removeJobAccountBalance = true,
    invAddItem = true,
    invRemoveItem = true,
    invClearInventory = true,
    invSetMetadata = true,
    invRegisterStash = true,
    invClearStash = true,
    vehGiveKey = true,
    vehRemoveKey = true,
    dataSet = true,
    dataSetShared = true,
    dataSetAccount = true,
}

local ops = {}

-- ============================================================================
-- Framework
-- ============================================================================

function ops.isReady()
    local sdk = getSdk()
    return type(sdk) == "table" and type(sdk.actor) == "function"
end

function ops.getPlayer(source)
    local sdk = getSdk()
    if not sdk then return nil end
    local actor = sdk.actor(tonumber(source))
    return serializeProfile(sdk, actor)
end

function ops.getPlayerFromIdentifier(identifier)
    local sdk = getSdk()
    if not sdk or type(identifier) ~= "string" or identifier == "" then return nil end
    local actor = sdk.find(identifier)
    return serializeProfile(sdk, actor)
end

function ops.getIdentifier(source)
    local sdk = getSdk()
    if not sdk then return nil end
    local actor = sdk.actor(tonumber(source))
    return actor and actor.characterId or nil
end

function ops.getPlayerJob(source)
    local data = ops.getPlayer(source)
    return data and data.job or { name = "", label = "", grade = 0, gradeLabel = "", gradeName = "", onduty = false, boss = false }
end

function ops.setPlayerJob(source, jobName, grade)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local actor = sdk.actor(tonumber(source))
    if not actor then return false, "character_not_loaded" end
    if type(jobName) ~= "string" or jobName == "" then return false, "invalid_job" end

    local targetGrade = math.max(0, math.floor(tonumber(grade) or 0))
    local expectedGrade = "absent"
    local groups = sdk.player(actor, "groups")
    if type(groups) == "table" then
        for _, m in ipairs(groups) do
            if m.groupId == jobName then
                expectedGrade = tonumber(m.grade) or 0
                break
            end
        end
    end

    local receipt, err = Ops.RunDurableAny(sdk, function(opId)
        return sdk.groups.assignAny({
            targetId = actor.characterId,
            groupId = jobName,
            grade = targetGrade,
            expectedGrade = expectedGrade,
            reason = "pr_bridge_set_job",
        }, opId)
    end)
    if not Ops.IsCommitted(receipt) then
        return false, (receipt and receipt.reason) or (err and err.code) or "assign_failed"
    end

    local pReceipt, pErr = Ops.RunDurableAny(sdk, function(opId)
        return sdk.groups.setPrimaryAny({
            targetId = actor.characterId,
            groupId = jobName,
            reason = "pr_bridge_set_primary",
        }, opId)
    end)
    if not Ops.IsCommitted(pReceipt) then
        return false, (pReceipt and pReceipt.reason) or (pErr and pErr.code) or "primary_failed"
    end

    return true
end

function ops.setPlayerDuty(source, onDuty)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local actor = sdk.actor(tonumber(source))
    if not actor then return false, "character_not_loaded" end
    local fresh = sdk.readFresh(actor, "job")
    local rev = fresh and fresh.rev or nil
    local _, err = sdk.groups.setDuty(actor, onDuty == true, rev)
    if err then return false, err.code end
    return true
end

function ops.getJobCount(jobName)
    local sdk = getSdk()
    if not sdk or type(jobName) ~= "string" or jobName == "" then return 0 end
    local count = sdk.groups.count(jobName)
    return tonumber(count) or 0
end

function ops.getFrameworkJobs()
    local sdk = getSdk()
    if not sdk then return {} end
    local catalog = sdk.groups.catalog()
    if type(catalog) ~= "table" then return {} end
    local out = {}
    for id, def in pairs(catalog) do
        if (def.type or "job") == "job" then
            local grades = {}
            for gk, gv in pairs(def.grades or {}) do
                local key = tostring(gk)
                local label = type(gv) == "table" and (gv.label or gv.name or key) or tostring(gv)
                local salary = type(gv) == "table" and tonumber(gv.salary) or 0
                grades[key] = {
                    name = label,
                    label = label,
                    payment = salary,
                    salary = salary,
                    isboss = (tonumber(gk) or 0) >= (tonumber(def.managerMinGrade) or 99),
                }
            end
            out[id] = {
                name = id,
                label = def.label or id,
                type = def.type or "job",
                defaultDuty = def.defaultDuty == true,
                grades = grades,
            }
        end
    end
    return out
end

function ops.getFrameworkGangs()
    local sdk = getSdk()
    if not sdk then return {} end
    local catalog = sdk.groups.catalog()
    if type(catalog) ~= "table" then return {} end
    local out = {}
    for id, def in pairs(catalog) do
        if def.type == "gang" or def.type == "faction" then
            local grades = {}
            for gk, gv in pairs(def.grades or {}) do
                local key = tostring(gk)
                local label = type(gv) == "table" and (gv.label or gv.name or key) or tostring(gv)
                grades[key] = {
                    name = label,
                    label = label,
                    isboss = (tonumber(gk) or 0) >= (tonumber(def.managerMinGrade) or 99),
                }
            end
            out[id] = {
                name = id,
                label = def.label or id,
                type = def.type,
                grades = grades,
            }
        end
    end
    return out
end

function ops.getAllPlayers()
    local sdk = getSdk()
    if not sdk then return {} end
    local out = {}
    for _, actor in ipairs(sdk.players() or {}) do
        if actor and actor.source then
            out[#out + 1] = tonumber(actor.source)
        end
    end
    return out
end

function ops.getMoney(source, account)
    local sdk = getSdk()
    if not sdk then return 0 end
    local kind = mapAccountKind(account)
    if not kind then return 0 end
    local actor = sdk.actor(tonumber(source))
    if not actor then return 0 end
    local accounts = sdk.player(actor, "accounts")
    if type(accounts) == "table" and accounts[kind] ~= nil then
        return Ops.FromMinorUnits(accounts[kind], getMinorDigits()) or 0
    end
    if kind == "bank" then
        return Ops.FromMinorUnits(sdk.player(actor, "balance"), getMinorDigits()) or 0
    end
    return 0
end

function ops.addMoney(source, account, amount, reason)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local kind = mapAccountKind(account)
    if not kind then return false, "invalid_account" end
    local actor = sdk.actor(tonumber(source))
    if not actor then return false, "character_not_loaded" end
    local minor = Ops.ToMinorUnits(amount, getMinorDigits())
    if not minor or minor == "0" then return false, "invalid_amount" end
    local cleanReason = Ops.SanitizeReason(reason, "pr_bridge_pay")

    local receipt, err = Ops.RunDurable(sdk, actor, function(opId)
        return sdk.money.pay(actor, {
            kind = kind,
            amount = minor,
            reason = cleanReason,
        }, opId)
    end)
    if not Ops.IsCommitted(receipt) then
        return false, (receipt and receipt.reason) or (err and err.code) or "pay_failed"
    end
    return true
end

function ops.removeMoney(source, account, amount, reason)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local kind = mapAccountKind(account)
    if not kind then return false, "invalid_account" end
    local actor = sdk.actor(tonumber(source))
    if not actor then return false, "character_not_loaded" end
    local minor = Ops.ToMinorUnits(amount, getMinorDigits())
    if not minor or minor == "0" then return false, "invalid_amount" end
    local cleanReason = Ops.SanitizeReason(reason, "pr_bridge_charge")

    local receipt, err = Ops.RunDurable(sdk, actor, function(opId)
        return sdk.money.charge(actor, {
            kind = kind,
            amount = minor,
            reason = cleanReason,
        }, opId)
    end)
    if not Ops.IsCommitted(receipt) then
        return false, (receipt and receipt.reason) or (err and err.code) or "charge_failed"
    end
    return true
end

function ops.getStatus(source, statusId)
    local sdk = getSdk()
    if not sdk then return nil end
    local actor = sdk.actor(tonumber(source))
    if not actor then return nil end
    local statuses = sdk.player(actor, "status")
    if type(statuses) ~= "table" then return nil end
    if statusId == nil then return statuses end
    local entry = statuses[tostring(statusId)]
    if type(entry) == "table" then
        return entry.value ~= nil and entry.value or entry
    end
    return entry
end

function ops.addStatus(source, statusId, deltaPoints, reason)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local actor = sdk.actor(tonumber(source))
    if not actor then return false, "character_not_loaded" end
    local n = tonumber(deltaPoints)
    if not n or n == 0 or n ~= n or n == math.huge or n == -math.huge then
        return false, "invalid_delta"
    end
    local thousandths = math.floor(n * 1000 + (n >= 0 and 0.5 or -0.5))
    if thousandths == 0 then return false, "invalid_delta" end

    local receipt, err = Ops.RunDurable(sdk, actor, function(opId)
        return sdk.status.adjust(actor, {
            statusId = tostring(statusId),
            delta = thousandths,
            reason = Ops.SanitizeReason(reason, "pr_bridge_status"),
        }, opId)
    end)
    if not Ops.IsCommitted(receipt) then
        return false, (receipt and receipt.reason) or (err and err.code) or "status_adjust_failed"
    end
    return true
end

function ops.setStatus(source, statusId, targetValue, reason)
    local current = ops.getStatus(source, statusId)
    local curNum = tonumber(current) or 0
    local tgtNum = tonumber(targetValue)
    if not tgtNum then return false, "invalid_value" end
    local delta = tgtNum - curNum
    if math.abs(delta) < 0.001 then return true end
    return ops.addStatus(source, statusId, delta, reason)
end

function ops.getMetadata(source, key)
    local sdk = getSdk()
    if not sdk or type(key) ~= "string" or key == "" then return nil end
    local actor = sdk.actor(tonumber(source))
    if not actor then return nil end
    local cleanKey = Ops.ToFsxId(key)
    local val, _, err = readDataKey(sdk, actor, cleanKey)
    if err then return nil, err.code end
    if type(val) == "table" and val.__pr_primitive == true then
        return val.v
    end
    return val
end

function ops.setMetadata(source, key, value)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    if type(key) ~= "string" or key == "" then return false, "invalid_key" end
    local actor = sdk.actor(tonumber(source))
    if not actor then return false, "character_not_loaded" end

    local cleanKey = Ops.ToFsxId(key)
    local _, version, rErr = readDataKey(sdk, actor, cleanKey)
    if rErr then return false, rErr.code end

    local stored = value
    if value ~= nil and type(value) ~= "table" then
        stored = { __pr_primitive = true, v = value }
    end

    local receipt, err = Ops.RunDurable(sdk, actor, function(opId)
        return sdk.data.set(actor, {
            key = cleanKey,
            value = stored,
            expectedVersion = version or 0,
        }, opId)
    end)
    if not Ops.IsCommitted(receipt) then
        return false, (receipt and receipt.reason) or (err and err.code) or "metadata_set_failed"
    end
    return true
end

function ops.getLicenses(source)
    local sdk = getSdk()
    if not sdk then return {} end
    local actor = sdk.actor(tonumber(source))
    if not actor then return {} end
    local res, err = sdk.licenses.list({ characterId = actor.characterId })
    if err or type(res) ~= "table" then return {} end
    return res.items or res
end

function ops.hasLicense(source, licenseId)
    local sdk = getSdk()
    if not sdk or type(licenseId) ~= "string" or licenseId == "" then return false end
    local actor = sdk.actor(tonumber(source))
    if not actor then return false end
    local res, err = sdk.licenses.check({ characterId = actor.characterId, licenseId = licenseId })
    if err or type(res) ~= "table" then return false end
    return res.active == true or res.effective == "active" or res.status == "active"
end

function ops.registerUsableItem(itemId, eventName)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    if type(itemId) ~= "string" or itemId == "" or type(eventName) ~= "string" or eventName == "" then
        return false, "invalid_usable_item"
    end

    usableItemHandlers[itemId] = eventName
    local ok, err = pcall(function()
        sdk.inventory.onUse(itemId, function(actor, item)
            local targetEvent = usableItemHandlers[itemId]
            if not targetEvent then return false end
            local src = actor and tonumber(actor.source) or nil
            if not src then return false end
            TriggerEvent(targetEvent, src, item or { name = itemId })
            return true
        end)
    end)
    if not ok then return false, tostring(err) end
    return true
end

-- ============================================================================
-- Banking / Group Society Accounts
-- ============================================================================

function ops.getJobAccountBalance(groupId, source)
    local sdk = getSdk()
    if not sdk or type(groupId) ~= "string" or groupId == "" then return 0 end
    local actor = getActorForGroup(sdk, source, groupId)
    if not actor then return 0, "no_online_group_actor" end
    local res, err = sdk.money.groupBalance(actor, groupId)
    if err or type(res) ~= "table" then return 0, err and err.code or "group_balance_failed" end
    return Ops.FromMinorUnits(res.balance or res.amount, getMinorDigits()) or 0
end

function ops.addJobAccountBalance(groupId, amount, reason, source)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local actor = getActorForGroup(sdk, source, groupId)
    if not actor then return false, "no_online_group_actor" end
    local minor = Ops.ToMinorUnits(amount, getMinorDigits())
    if not minor or minor == "0" then return false, "invalid_amount" end

    local receipt, err = Ops.RunDurable(sdk, actor, function(opId)
        return sdk.money.groupMove(actor, {
            groupId = tostring(groupId),
            direction = "deposit",
            amount = minor,
        }, opId)
    end)
    if not Ops.IsCommitted(receipt) then
        return false, (receipt and receipt.reason) or (err and err.code) or "group_deposit_failed"
    end
    return true
end

function ops.removeJobAccountBalance(groupId, amount, reason, source)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local actor = getActorForGroup(sdk, source, groupId)
    if not actor then return false, "no_online_group_actor" end
    local minor = Ops.ToMinorUnits(amount, getMinorDigits())
    if not minor or minor == "0" then return false, "invalid_amount" end

    local receipt, err = Ops.RunDurable(sdk, actor, function(opId)
        return sdk.money.groupMove(actor, {
            groupId = tostring(groupId),
            direction = "withdraw",
            amount = minor,
        }, opId)
    end)
    if not Ops.IsCommitted(receipt) then
        return false, (receipt and receipt.reason) or (err and err.code) or "group_withdraw_failed"
    end
    return true
end

-- ============================================================================
-- Inventory & Stashes
-- ============================================================================

function ops.invAddItem(source, item, count, metadata)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local actor = sdk.actor(tonumber(source))
    if not actor then return false, "character_not_loaded" end
    local qty = math.max(1, math.floor(tonumber(count) or 1))
    local cleanMeta = metadata and Ops.SanitizeMetadata(metadata) or nil

    local receipt, err = Ops.RunDurable(sdk, actor, function(opId)
        return sdk.inventory.grant(actor, {
            itemId = tostring(item),
            quantity = qty,
            metadata = cleanMeta,
            reason = "pr_bridge_add_item",
        }, opId)
    end)
    if not Ops.IsCommitted(receipt) then
        return false, (receipt and receipt.reason) or (err and err.code) or "grant_failed"
    end
    return true
end

function ops.invRemoveItem(source, item, count, metadata)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local actor = sdk.actor(tonumber(source))
    if not actor then return false, "character_not_loaded" end
    local qty = math.max(1, math.floor(tonumber(count) or 1))
    local cleanMeta = metadata and Ops.SanitizeMetadata(metadata) or nil

    local receipt, err = Ops.RunDurable(sdk, actor, function(opId)
        return sdk.inventory.takeItem(actor, {
            itemId = tostring(item),
            quantity = qty,
            metadata = cleanMeta,
            reason = "pr_bridge_remove_item",
        }, opId)
    end)
    if not Ops.IsCommitted(receipt) then
        return false, (receipt and receipt.reason) or (err and err.code) or "take_failed"
    end
    return true
end

function ops.invGetItemCount(source, item)
    local sdk = getSdk()
    if not sdk then return 0 end
    local actor = sdk.actor(tonumber(source))
    if not actor then return 0 end
    local count = sdk.inventory.count(actor, tostring(item))
    return tonumber(count) or 0
end

function ops.invCanCarry(source, item, count)
    local sdk = getSdk()
    if not sdk then return false end
    local actor = sdk.actor(tonumber(source))
    if not actor then return false end
    local ok = sdk.inventory.canCarry(actor, tostring(item), math.max(1, math.floor(tonumber(count) or 1)))
    return ok == true
end

function ops.invItems(itemName)
    local sdk = getSdk()
    if not sdk then return nil end
    local catalog = sdk.inventory.catalog()
    if type(catalog) ~= "table" then return nil end
    if itemName ~= nil then
        local def = catalog[tostring(itemName)]
        if not def then return nil end
        return {
            name = tostring(itemName),
            label = def.label or tostring(itemName),
            weight = tonumber(def.massG or def.mass_g) or 0,
            stack = (tonumber(def.stackLimit or def.stack_limit) or 1) > 1,
            unique = def.unique == true,
            description = def.description or "",
        }
    end
    local out = {}
    for id, def in pairs(catalog) do
        out[id] = {
            name = id,
            label = def.label or id,
            weight = tonumber(def.massG or def.mass_g) or 0,
            stack = (tonumber(def.stackLimit or def.stack_limit) or 1) > 1,
            unique = def.unique == true,
            description = def.description or "",
        }
    end
    return out
end

function ops.invGetInventory(source)
    local sdk = getSdk()
    if not sdk then return {} end
    local actor = sdk.actor(tonumber(source))
    if not actor then return {} end
    return formatInventoryList(sdk, actor)
end

function ops.invGetItem(source, item, returnsCount)
    local count = ops.invGetItemCount(source, item)
    if returnsCount then return count end
    local inv = ops.invGetInventory(source)
    local target = tostring(item)
    for _, entry in ipairs(inv) do
        if entry.name == target then
            return entry
        end
    end
    return nil
end

function ops.invClearInventory(source)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local actor = sdk.actor(tonumber(source))
    if not actor then return false, "character_not_loaded" end
    local items = listAllInventoryItems(sdk, actor)
    for _, entry in ipairs(items) do
        local qty = tonumber(entry.quantity) or 0
        if entry.itemId and qty > 0 then
            Ops.RunDurable(sdk, actor, function(opId)
                return sdk.inventory.takeItem(actor, {
                    itemId = entry.itemId,
                    quantity = qty,
                    reason = "pr_bridge_clear_inv",
                }, opId)
            end)
        end
    end
    return true
end

function ops.invSetMetadata(source, slot, metadata)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local actor = sdk.actor(tonumber(source))
    if not actor then return false, "character_not_loaded" end
    local targetSlot = math.floor(tonumber(slot) or 0)
    local cleanMeta = Ops.SanitizeMetadata(metadata)
    if not cleanMeta then return false, "invalid_metadata" end

    local items, bagVersion = listAllInventoryItems(sdk, actor)
    local instanceId = nil
    for _, entry in ipairs(items) do
        if tonumber(entry.slot) == targetSlot then
            instanceId = entry.instanceId
            break
        end
    end
    if not instanceId then return false, "unique_instance_required" end

    local receipt, err = Ops.RunDurable(sdk, actor, function(opId)
        return sdk.inventory.setMetadata(actor, {
            slot = targetSlot,
            instanceId = instanceId,
            metadata = cleanMeta,
            expectedVersion = bagVersion or 0,
        }, opId)
    end)
    if not Ops.IsCommitted(receipt) then
        return false, (receipt and receipt.reason) or (err and err.code) or "set_metadata_failed"
    end
    return true
end

function ops.invRegisterStash(id, label, slots, maxWeight, owner)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local stashId = resolveStashId(id)
    local ownerMode = owner == true and { kind = "character" } or nil
    if type(owner) == "table" then ownerMode = owner end

    local receipt, err = Ops.RunDurableAny(sdk, function(opId)
        return sdk.stash.define({
            stashId = stashId,
            label = tostring(label or id):sub(1, 48),
            slotLimit = math.max(1, math.min(64, math.floor(tonumber(slots) or 30))),
            massLimitG = math.max(1, math.min(1000000, math.floor(tonumber(maxWeight) or 100000))),
            owner = ownerMode,
        }, opId)
    end)
    if not Ops.IsCommitted(receipt) then
        return false, (receipt and receipt.reason) or (err and err.code) or "stash_define_failed"
    end
    return true, stashId
end

function ops.invClearStash(id)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local stashId = resolveStashId(id)
    local receipt, err = Ops.RunDurableAny(sdk, function(opId)
        return sdk.stash.remove({ stashId = stashId }, opId)
    end)
    if not Ops.IsCommitted(receipt) then
        return false, (receipt and receipt.reason) or (err and err.code) or "stash_remove_failed"
    end
    return true
end

function ops.invOpenStash(source, id)
    if GetResourceState("fsx_inventory") ~= "started" then return false, "fsx_inventory_unavailable" end
    local stashId = resolveStashId(id)
    return exports.fsx_inventory:openStash(tonumber(source), stashId) == true
end

function ops.invOpenInventory(source)
    if GetResourceState("fsx_inventory") ~= "started" then return false, "fsx_inventory_unavailable" end
    exports.fsx_inventory:open(tonumber(source))
    return true
end

function ops.invCloseInventory(source)
    if GetResourceState("fsx_inventory") ~= "started" then return false, "fsx_inventory_unavailable" end
    return exports.fsx_inventory:close(tonumber(source)) == true
end

function ops.invSearchPlayer(source, target)
    if GetResourceState("fsx_inventory") ~= "started" then return false, "fsx_inventory_unavailable" end
    return exports.fsx_inventory:search(tonumber(source), tonumber(target)) == true
end

-- ============================================================================
-- Vehicle Keys
-- ============================================================================

local function getVehicleByPlate(sdk, plate)
    if type(plate) ~= "string" or plate == "" then return nil end
    local normalized = plate:gsub("^%s+", ""):gsub("%s+$", ""):upper()
    local vehicle, err = sdk.vehicles.get({ plate = normalized })
    if err or type(vehicle) ~= "table" then return nil end
    return vehicle
end

function ops.vehGetByPlate(plate)
    local sdk = getSdk()
    if not sdk then return nil end
    return getVehicleByPlate(sdk, plate)
end

function ops.vehHasKey(source, plate)
    local sdk = getSdk()
    if not sdk then return false end
    local actor = sdk.actor(tonumber(source))
    if not actor then return false end
    local veh = getVehicleByPlate(sdk, plate)
    if not veh then return false end
    if veh.ownerKind == "character" and veh.owner == actor.characterId then
        return true
    end
    for _, holder in ipairs(veh.keys or {}) do
        if holder == actor.characterId then return true end
    end
    return false
end

function ops.vehGiveKey(source, plate)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local actor = sdk.actor(tonumber(source))
    if not actor then return false, "character_not_loaded" end
    local veh = getVehicleByPlate(sdk, plate)
    if not veh then return false, "vehicle_not_found" end

    local keys = {}
    local seen = {}
    for _, holder in ipairs(veh.keys or {}) do
        if not seen[holder] then
            seen[holder] = true
            keys[#keys + 1] = holder
        end
    end
    if seen[actor.characterId] then return true end
    if #keys >= 8 then return false, "key_limit_reached" end
    keys[#keys + 1] = actor.characterId

    local ownerActor = veh.ownerKind == "character" and sdk.find(veh.owner) or actor
    if not ownerActor then return false, "owner_offline" end

    local receipt, err = Ops.RunDurable(sdk, ownerActor, function(opId)
        return sdk.vehicles.setKeys(ownerActor, {
            vehicleId = veh.vehicleId,
            keys = keys,
            expectedVersion = veh.version or 0,
        }, opId)
    end)
    if not Ops.IsCommitted(receipt) then
        return false, (receipt and receipt.reason) or (err and err.code) or "set_keys_failed"
    end
    return true
end

function ops.vehRemoveKey(source, plate)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local actor = sdk.actor(tonumber(source))
    if not actor then return false, "character_not_loaded" end
    local veh = getVehicleByPlate(sdk, plate)
    if not veh then return false, "vehicle_not_found" end

    local keys = {}
    local removed = false
    for _, holder in ipairs(veh.keys or {}) do
        if holder == actor.characterId then
            removed = true
        else
            keys[#keys + 1] = holder
        end
    end
    if not removed then return true end

    local ownerActor = veh.ownerKind == "character" and sdk.find(veh.owner) or actor
    if not ownerActor then return false, "owner_offline" end

    local receipt, err = Ops.RunDurable(sdk, ownerActor, function(opId)
        return sdk.vehicles.setKeys(ownerActor, {
            vehicleId = veh.vehicleId,
            keys = keys,
            expectedVersion = veh.version or 0,
        }, opId)
    end)
    if not Ops.IsCommitted(receipt) then
        return false, (receipt and receipt.reason) or (err and err.code) or "set_keys_failed"
    end
    return true
end

function ops.vehGetAllKeys(source)
    local sdk = getSdk()
    if not sdk then return {} end
    local actor = sdk.actor(tonumber(source))
    if not actor then return {} end
    local page, err = sdk.vehicles.list(actor)
    if err or type(page) ~= "table" then return {} end
    local plates = {}
    for _, veh in ipairs(page.items or {}) do
        if veh.plate then
            plates[#plates + 1] = veh.plate
        end
    end
    return plates
end

-- ============================================================================
-- Native FSX Structured Storage (FSX.data.* backed by world.sqlite3)
-- ============================================================================

function ops.dataGet(sourceOrCharId, key)
    local sdk = getSdk()
    if not sdk then return nil, "fsx_unavailable" end
    local cleanKey = Ops.ToFsxId(key)
    local actor = type(sourceOrCharId) == "number" and sdk.actor(sourceOrCharId) or sdk.find(tostring(sourceOrCharId))
    if not actor then return nil, "character_not_loaded" end
    local val, version, err = readDataKey(sdk, actor, cleanKey)
    if err then return nil, err.code end
    return val, version
end

function ops.dataSet(sourceOrCharId, key, value, expectedVersion)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local cleanKey = Ops.ToFsxId(key)
    local actor = type(sourceOrCharId) == "number" and sdk.actor(sourceOrCharId) or sdk.find(tostring(sourceOrCharId))
    if not actor then return false, "character_not_loaded" end
    local ver = expectedVersion
    if ver == nil then
        local _, currentVer, rErr = readDataKey(sdk, actor, cleanKey)
        if rErr then return false, rErr.code end
        ver = currentVer or 0
    end
    local receipt, err = Ops.RunDurable(sdk, actor, function(opId)
        return sdk.data.set(actor, {
            key = cleanKey,
            value = value,
            expectedVersion = ver,
        }, opId)
    end)
    if not Ops.IsCommitted(receipt) then
        return false, (receipt and receipt.reason) or (err and err.code) or "data_set_failed"
    end
    return true, receipt.result
end

function ops.dataGetShared(key, namespace)
    local sdk = getSdk()
    if not sdk then return nil, "fsx_unavailable" end
    local cleanKey = Ops.ToFsxId(key)
    local page, err = sdk.data.getShared({ keys = { cleanKey }, namespace = namespace })
    if err then return nil, err.code end
    local item = findDataItem(page, cleanKey)
    if not item then return nil, 0 end
    return item.value, item.version or 0
end

function ops.dataListShared(prefix, cursor, namespace)
    local sdk = getSdk()
    if not sdk then return nil, "fsx_unavailable" end
    local page, err = sdk.data.listShared({
        prefix = prefix and tostring(prefix):sub(1, 48) or nil,
        cursor = cursor,
        namespace = namespace,
    })
    if err then return nil, err.code end
    return page
end

function ops.dataSetShared(key, value, expectedVersion)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local cleanKey = Ops.ToFsxId(key)
    local ver = expectedVersion
    if ver == nil then
        local _, currentVer, rErr = readSharedKey(sdk, cleanKey)
        if rErr then return false, rErr.code end
        ver = currentVer or 0
    end
    local receipt, err = Ops.RunDurableAny(sdk, function(opId)
        return sdk.data.setShared({
            key = cleanKey,
            value = value,
            expectedVersion = ver,
        }, opId)
    end)
    if not Ops.IsCommitted(receipt) then
        return false, (receipt and receipt.reason) or (err and err.code) or "shared_data_set_failed"
    end
    return true, receipt.result
end

function ops.dataGetAccount(source, key)
    local sdk = getSdk()
    if not sdk then return nil, "fsx_unavailable" end
    local actor = sdk.actor(tonumber(source)) or sdk.account(tonumber(source))
    if not actor then return nil, "account_not_ready" end
    local cleanKey = Ops.ToFsxId(key)
    local val, version, err = readAccountKey(sdk, actor, cleanKey)
    if err then return nil, err.code end
    return val, version
end

function ops.dataSetAccount(source, key, value, expectedVersion)
    local sdk = getSdk()
    if not sdk then return false, "fsx_unavailable" end
    local actor = sdk.actor(tonumber(source)) or sdk.account(tonumber(source))
    if not actor then return false, "account_not_ready" end
    local cleanKey = Ops.ToFsxId(key)
    local ver = expectedVersion
    if ver == nil then
        local _, currentVer, rErr = readAccountKey(sdk, actor, cleanKey)
        if rErr then return false, rErr.code end
        ver = currentVer or 0
    end
    local receipt, err = Ops.RunDurable(sdk, actor, function(opId)
        return sdk.data.setAccount(actor, {
            key = cleanKey,
            value = value,
            expectedVersion = ver,
        }, opId)
    end)
    if not Ops.IsCommitted(receipt) then
        return false, (receipt and receipt.reason) or (err and err.code) or "account_data_set_failed"
    end
    return true, receipt.result
end

local function dispatch(invokingResource, op, ...)
    local handler = ops[op]
    if not handler then
        return nil, ("unknown_fsx_op:%s"):format(tostring(op))
    end
    local okPolicy, policyErr = assertAllowed(invokingResource, writeOps[op] == true)
    if not okPolicy then
        return false, policyErr
    end
    return handler(...)
end

exports("pr_bridge_fsx_call", function(op, ...)
    return dispatch(GetInvokingResource(), op, ...)
end)

-- Forward FSX Core lifecycle events into standard pr_bridge events once SDK is loaded
CreateThread(function()
    local sdk = getSdk()
    if not sdk or type(sdk.on) ~= "function" then return end
    sdk.on("player.loaded", function(e)
        if e and e.actor and e.actor.source then
            TriggerEvent("pr_bridge:server:OnPlayerLoaded", tonumber(e.actor.source))
        end
    end)
    sdk.on("player.closed", function(e)
        if e and e.actor and e.actor.source then
            TriggerEvent("pr_bridge:server:OnPlayerUnloaded", tonumber(e.actor.source))
        end
    end)
end)

local host = {
    call = function(op, ...)
        return dispatch("pr_bridge", op, ...)
    end,
}

_G.__pr_bridge_fsx_host_server = host
return host
