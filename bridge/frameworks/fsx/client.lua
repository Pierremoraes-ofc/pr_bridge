-- SPDX-License-Identifier: Apache-2.0
local framework = {}
if ActiveBridges["frameworks"] ~= "fsx" then return end

local rpc = PRCore.load("@pr_bridge/bridge/frameworks/fsx/rpc", _ENV)

local function minorScale()
    local digits = Config and Config.FSX and tonumber(Config.FSX.MinorDigits) or 0
    digits = math.max(0, math.min(4, math.floor(digits)))
    return math.floor(10 ^ digits)
end

local function fromMinorUnits(value)
    local n = tonumber(value)
    if not n then return 0 end
    return math.floor(n / minorScale())
end

function framework.GetResourceName()
    return "fsx_core"
end

function framework.IsPlayerLoaded()
    return rpc.call("isLoaded") == true
end

function framework.GetPlayer()
    local profile = rpc.call("getField", "profile")
    if type(profile) ~= "table" then return nil end
    local firstName = profile.firstName or profile.first_name or ""
    local lastName = profile.lastName or profile.last_name or ""
    local fullName = (firstName .. " " .. lastName):match("^%s*(.-)%s*$")
    if fullName == "" then
        fullName = profile.name or profile.displayName or ""
    end
    return {
        fullName = fullName,
        firstName = firstName,
        lastName = lastName,
        dob = profile.dob or profile.dateOfBirth or profile.birthdate,
        gender = profile.gender or profile.sex,
    }
end

function framework.GetPlayerData()
    return rpc.call("getSnapshot") or {}
end

function framework.GetMoney(account)
    local key = tostring(account or ""):lower()
    local cfg = Config and Config.FSX and Config.FSX.DefaultAccounts or {}
    local kind = key
    if key == "" or key == "cash" or key == "money" then
        kind = cfg.cash or "cash"
    elseif key == "bank" then
        kind = cfg.bank or "bank"
    elseif key == "black" or key == "black_money" then
        kind = cfg.black
    end
    if not kind then return 0 end

    local accounts = rpc.call("getField", "accounts")
    if type(accounts) == "table" and accounts[kind] ~= nil then
        return fromMinorUnits(accounts[kind])
    end
    if kind == "bank" then
        return fromMinorUnits(rpc.call("getField", "balance"))
    end
    return 0
end

function framework.GetPlayerJob()
    local job = rpc.call("getField", "job")
    if type(job) ~= "table" then
        return { name = "", label = "", grade = 0, gradeLabel = "", onduty = false }
    end
    return {
        name = job.groupId or "",
        label = job.label or job.groupId or "",
        grade = tonumber(job.grade) or 0,
        gradeLabel = job.gradeLabel or tostring(job.grade or 0),
        onduty = job.onDuty ~= false,
    }
end

function framework.getPlayerJob(dataType)
    local job = framework.GetPlayerJob()
    return dataType and job[dataType] or job
end

function framework.GetJobInfo()
    local job = framework.GetPlayerJob()
    return {
        grade = job.grade,
        gradeName = job.gradeLabel,
        jobName = job.name,
        jobLabel = job.label,
        onduty = job.onduty,
    }
end

function framework.PlayerHasJob(jobName, grade)
    local job = framework.GetPlayerJob()
    if not job or tostring(job.name or ""):lower() ~= tostring(jobName or ""):lower() then
        return false
    end
    if grade == nil then return true end
    return (tonumber(job.grade) or 0) >= (tonumber(grade) or 0)
end

function framework.GetPlayerStatus(statusId)
    local statuses = rpc.call("getField", "status")
    if type(statuses) ~= "table" then return nil end
    if statusId == nil then return statuses end
    local entry = statuses[tostring(statusId)]
    if type(entry) == "table" then
        return entry.value ~= nil and entry.value or entry
    end
    return entry
end

function framework.GetPlayerMetadata(key)
    local snap = rpc.call("getSnapshot")
    if type(snap) ~= "table" then return nil end
    if key == nil then return snap end
    return snap[key]
end

function framework.GetPlayerInventory()
    local inv = rpc.call("getField", "inventory")
    if type(inv) ~= "table" then return {} end
    return inv.items or {}
end

function framework.GetItemCount(itemName)
    local target = tostring(itemName or "")
    local total = 0
    for _, entry in ipairs(framework.GetPlayerInventory()) do
        if type(entry) == "table" and (entry.itemId == target or entry.name == target) then
            total = total + (tonumber(entry.quantity or entry.count or entry.amount) or 0)
        end
    end
    return total
end

function framework.HasItem(itemName, count)
    return framework.GetItemCount(itemName) >= (tonumber(count) or 1)
end

return framework
