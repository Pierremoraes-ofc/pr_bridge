-- SPDX-License-Identifier: Apache-2.0
local target = {}
if ActiveBridges["target"] ~= "fsx" then return end

if Debug then
    Debug("SUCCESS", Lang:t("Debug.TargetDetected", { target = "FSX Target" }))
end

function target.GetResourceName()
    return "fsx_target"
end

function target.checkEntity(source, netId, rules)
    return exports.fsx_target:checkEntity(source, netId, rules)
end

function target.checkPoint(source, coords, distance, bucket)
    return exports.fsx_target:checkPoint(source, coords, distance, bucket)
end

return target
