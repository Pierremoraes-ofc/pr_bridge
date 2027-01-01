-- SPDX-License-Identifier: Apache-2.0
local vehicle_key = {}
if ActiveBridges["vehicle_key"] ~= "fsx" then return end

function vehicle_key.GetResourceName()
    return "fsx_core"
end

function vehicle_key.IsLocked(vehicle)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
        return false
    end
    local state = Entity(vehicle).state
    return state and state["fsx:locked"] == true or false
end

function vehicle_key.HasKey()
    -- Authoritative vehicle key checks live on the server in FSX Core.
    return false
end

return vehicle_key
