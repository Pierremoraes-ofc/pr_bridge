-- SPDX-License-Identifier: Apache-2.0
local vehicle_key = {}
if ActiveBridges["vehicle_key"] ~= "fsx" then return end

local rpc = PRCore.load("@pr_bridge/bridge/frameworks/fsx/rpc", _ENV)

function vehicle_key.GetResourceName()
    return "fsx_core"
end

function vehicle_key.GiveKey(source, plate)
    local ok, err = rpc.call("vehGiveKey", tonumber(source), tostring(plate or ""))
    return ok == true, err
end

function vehicle_key.RemoveKey(source, plate)
    local ok, err = rpc.call("vehRemoveKey", tonumber(source), tostring(plate or ""))
    return ok == true, err
end

function vehicle_key.GiveTempKeys(source, plate)
    return vehicle_key.GiveKey(source, plate)
end

function vehicle_key.RemoveTempKeys(source, plate)
    return vehicle_key.RemoveKey(source, plate)
end

function vehicle_key.HasKey(source, plate)
    return rpc.call("vehHasKey", tonumber(source), tostring(plate or "")) == true
end

function vehicle_key.HavePermanentKey(source, plate)
    return vehicle_key.HasKey(source, plate)
end

function vehicle_key.HaveTemporaryKey(source, plate)
    return vehicle_key.HasKey(source, plate)
end

function vehicle_key.GetAllKeys(source)
    return rpc.call("vehGetAllKeys", tonumber(source)) or {}
end

return vehicle_key
