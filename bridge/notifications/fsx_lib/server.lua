-- SPDX-License-Identifier: Apache-2.0
local notifications = {}
if ActiveBridges["notification"] ~= "fsx_lib" then return end

if Debug then
    Debug("SUCCESS", Lang:t("Debug.NotificationDetected", { notification = "FSX Lib Notification" }))
end

local function normalizeKind(kind)
    local k = tostring(kind or "info"):lower()
    if k == "inform" or k == "primary" then return "info" end
    if k == "warn" then return "warning" end
    if k == "danger" then return "error" end
    return k
end

function notifications.GetResourceName()
    return "fsx_lib"
end

function notifications.Notify(src, data)
    local target = tonumber(src)
    if not target then return false, "invalid_source" end
    if type(data) ~= "table" then
        return exports.fsx_lib:toast(target, tostring(data or ""))
    end
    local payload = {
        id = data.id,
        title = data.title,
        text = data.text or data.description or data.message or "",
        kind = normalizeKind(data.kind or data.type),
        icon = data.icon,
        iconColor = data.iconColor,
        iconAnimation = data.iconAnimation,
        duration = data.duration,
        position = data.position,
        sound = data.sound,
    }
    return exports.fsx_lib:toast(target, payload)
end

return notifications
