-- SPDX-License-Identifier: Apache-2.0
local banking = {}
if ActiveBridges["banking"] ~= "fsx" then return end

local rpc = PRCore.load("@pr_bridge/bridge/frameworks/fsx/rpc", _ENV)

function banking.GetResourceName()
    return "fsx_core"
end

function banking.GetPlayerAccountBalance(player, accountType)
    return tonumber(rpc.call("getMoney", tonumber(player), accountType)) or 0
end

function banking.AddPlayerAccountBalance(player, accountType, amount, reason)
    local ok, err = rpc.call("addMoney", tonumber(player), accountType, amount, reason)
    return ok == true, err
end

function banking.RemovePlayerAccountBalance(player, accountType, amount, reason)
    local ok, err = rpc.call("removeMoney", tonumber(player), accountType, amount, reason)
    return ok == true, err
end

function banking.GetJobAccountBalance(account, source)
    return tonumber(rpc.call("getJobAccountBalance", tostring(account or ""), source)) or 0
end

function banking.AddJobAccountBalance(account, amount, reason, source)
    local ok, err = rpc.call("addJobAccountBalance", tostring(account or ""), amount, reason, source)
    return ok == true, err
end

function banking.RemoveJobAccountBalance(account, amount, reason, source)
    local ok, err = rpc.call("removeJobAccountBalance", tostring(account or ""), amount, reason, source)
    return ok == true, err
end

banking.GetAccountBalance = banking.GetPlayerAccountBalance
banking.AddAccountBalance = banking.AddPlayerAccountBalance
banking.RemoveAccountBalance = banking.RemovePlayerAccountBalance

return banking
