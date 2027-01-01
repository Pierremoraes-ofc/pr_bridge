-- SPDX-License-Identifier: Apache-2.0
if ActiveBridges["progressbar"] ~= "fsx_lib" then return end

if Debug then
    Debug("SUCCESS", Lang:t("Debug.ProgressbarDetected", { progressbar = "FSX Lib progressbar" }))
end

return {}
