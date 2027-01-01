-- SPDX-License-Identifier: Apache-2.0
local framework = {}
if ActiveBridges["frameworks"] ~= "fsx" then return end

local rpc = PRCore.load("@pr_bridge/bridge/frameworks/fsx/rpc", _ENV)
local localUsableHandlers = {}

if Debug then
    Debug("SUCCESS", Lang:t("Debug.FrameworkDetected", { framework = "FSX Core" }))
end

function framework.GetResourceName()
    return "fsx_core"
end

function framework.getPlayerFromId(source)
    return rpc.call("getPlayer", tonumber(source))
end

framework.GetPlayer = framework.getPlayerFromId
framework.GetPlayerFromId = framework.getPlayerFromId

function framework.GetPlayerFromIdentifier(identifier)
    return rpc.call("getPlayerFromIdentifier", tostring(identifier or ""))
end

function framework.getPlayerSourceFromPlayer(player)
    return type(player) == "table" and tonumber(player.source) or nil
end

function framework.GetIdentifier(source)
    return rpc.call("getIdentifier", tonumber(source))
end

framework.GetPlayerIdentifier = framework.GetIdentifier

function framework.getPlayerName(source)
    local player = framework.getPlayerFromId(source)
    return player and player.fullName or "Unknown"
end

function framework.GetPlayerName(source)
    local player = framework.getPlayerFromId(source)
    if not player then
        return { fullName = "", firstName = "", lastName = "" }
    end
    return {
        fullName = player.fullName or "",
        firstName = player.firstName or "",
        lastName = player.lastName or "",
    }
end

function framework.getPlayerDOB(source)
    local player = framework.getPlayerFromId(source)
    return player and player.dob or nil
end

framework.GetPlayerDob = framework.getPlayerDOB

function framework.getPlayerSex(source)
    local player = framework.getPlayerFromId(source)
    return player and player.gender or nil
end

framework.GetPlayerGender = framework.getPlayerSex

function framework.GetCoords(source, withHeading)
    local ped = GetPlayerPed(tonumber(source))
    if not ped or ped == 0 then return nil end
    local coords = GetEntityCoords(ped)
    return withHeading and vector4(coords.x, coords.y, coords.z, GetEntityHeading(ped)) or coords
end

function framework.GetPlayerData(source)
    return framework.getPlayerFromId(source)
end

function framework.getPlayerMetadata(source, key)
    return rpc.call("getMetadata", tonumber(source), tostring(key or ""))
end

framework.GetPlayerMetadata = framework.getPlayerMetadata

function framework.setPlayerMetadata(source, key, value)
    local ok = rpc.call("setMetadata", tonumber(source), tostring(key or ""), value)
    return ok == true
end

framework.SetPlayerMetadata = framework.setPlayerMetadata

function framework.getPlayerGroup(source)
    local player = framework.getPlayerFromId(source)
    if not player or not player.job or player.job.name == "" then
        return "user"
    end
    return player.job.name
end

framework.GetPlayerGroup = framework.getPlayerGroup

function framework.GetPlayerStatus(source, statusId)
    return rpc.call("getStatus", tonumber(source), statusId)
end

framework.getPlayerStatus = framework.GetPlayerStatus

function framework.SetPlayerStatus(source, statusId, value)
    local ok, err = rpc.call("setStatus", tonumber(source), tostring(statusId), value)
    return ok == true, err
end

framework.setPlayerStatus = framework.SetPlayerStatus

function framework.AddPlayerStatus(source, statusId, amount)
    local ok, err = rpc.call("addStatus", tonumber(source), tostring(statusId), amount)
    return ok == true, err
end

framework.addPlayerStatus = framework.AddPlayerStatus

function framework.GetPlayerJob(source)
    return rpc.call("getPlayerJob", tonumber(source))
        or { name = "", label = "", grade = 0, gradeLabel = "", gradeName = "", onduty = false, boss = false }
end

function framework.getPlayerJob(source, dataType)
    local job = framework.GetPlayerJob(source)
    if dataType == "gradeName" then return job.gradeLabel end
    return dataType and job[dataType] or job
end

function framework.SetPlayerJob(source, jobName, grade)
    local ok, err = rpc.call("setPlayerJob", tonumber(source), tostring(jobName or ""), tonumber(grade) or 0)
    return ok == true, err
end

function framework.SetPlayerDuty(source, onDuty)
    local ok, err = rpc.call("setPlayerDuty", tonumber(source), onDuty == true)
    return ok == true, err
end

function framework.PlayerHasJob(source, jobName, grade)
    local job = framework.GetPlayerJob(source)
    if not job or tostring(job.name or ""):lower() ~= tostring(jobName or ""):lower() then
        return false
    end
    if grade == nil then return true end
    return (tonumber(job.grade) or 0) >= (tonumber(grade) or 0)
end

function framework.GetJobCount(jobName)
    return tonumber(rpc.call("getJobCount", tostring(jobName or ""))) or 0
end

function framework.GetFrameworkJobs()
    return rpc.call("getFrameworkJobs") or {}
end

function framework.GetFrameworkGangs()
    return rpc.call("getFrameworkGangs") or {}
end

function framework.GetAllPlayers()
    return rpc.call("getAllPlayers") or {}
end

function framework.getPlayerMoney(source, account)
    return tonumber(rpc.call("getMoney", tonumber(source), account)) or 0
end

framework.GetAccountBalance = framework.getPlayerMoney
framework.GetPlayerAccountBalance = framework.getPlayerMoney

function framework.addPlayerMoney(source, account, amount, reason)
    local ok, err = rpc.call("addMoney", tonumber(source), account, amount, reason)
    return ok == true, err
end

framework.AddAccountBalance = framework.addPlayerMoney
framework.AddPlayerAccountBalance = framework.addPlayerMoney

function framework.removePlayerMoney(source, account, amount, reason)
    local ok, err = rpc.call("removeMoney", tonumber(source), account, amount, reason)
    return ok == true, err
end

framework.RemoveAccountBalance = framework.removePlayerMoney
framework.RemovePlayerAccountBalance = framework.removePlayerMoney

function framework.GetJobAccountBalance(account, source)
    return tonumber(rpc.call("getJobAccountBalance", tostring(account or ""), source)) or 0
end

function framework.AddJobAccountBalance(account, amount, reason, source)
    local ok, err = rpc.call("addJobAccountBalance", tostring(account or ""), amount, reason, source)
    return ok == true, err
end

function framework.RemoveJobAccountBalance(account, amount, reason, source)
    local ok, err = rpc.call("removeJobAccountBalance", tostring(account or ""), amount, reason, source)
    return ok == true, err
end

framework.addSocietyBalance = framework.AddJobAccountBalance
framework.removeSocietyBalance = framework.RemoveJobAccountBalance

function framework.GetLicenses(source)
    return rpc.call("getLicenses", tonumber(source)) or {}
end

function framework.HasLicense(source, licenseId)
    return rpc.call("hasLicense", tonumber(source), tostring(licenseId or "")) == true
end

function framework.RegisterCallback(name, callback)
    if PRCore and PRCore.callback and type(PRCore.callback.register) == "function" then
        PRCore.callback.register(name, callback)
        return true
    end
    return false
end

function framework.RegisterUsableItem(itemName, callback)
    if type(itemName) ~= "string" or itemName == "" or type(callback) ~= "function" then
        return false
    end

    local owner = GetCurrentResourceName()
    local eventName = ("pr_bridge:fsx:useItem:%s:%s"):format(owner, itemName)
    if not localUsableHandlers[eventName] then
        localUsableHandlers[eventName] = true
        AddEventHandler(eventName, function(src, itemData)
            local ok, err = pcall(callback, src, itemData)
            if not ok and Debug then
                Debug("ERROR", ("[fsx] usable item '%s' failed: %s"):format(itemName, tostring(err)))
            end
        end)
    end

    local ok = rpc.call("registerUsableItem", itemName, eventName)
    return ok == true
end

return framework
