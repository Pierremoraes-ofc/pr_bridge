-- SPDX-License-Identifier: Apache-2.0
if ActiveBridges["menus"] ~= "fsx_lib" then return end

if Debug then
    Debug("SUCCESS", Lang:t("Debug.MenuDetected", { menu = "FSX Lib" }))
end

return {}
