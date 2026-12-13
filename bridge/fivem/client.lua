local fivem = {}

local net = PRCore.load("@pr_bridge/bridge/fivem/net/client", _ENV) or {}
local vehicleState = PRCore.load("@pr_bridge/bridge/fivem/vehicleState/shared", _ENV) or {}
local vehicleCache = PRCore.load("@pr_bridge/bridge/fivem/vehicleCache/shared", _ENV) or {}
local blips = PRCore.load("@pr_bridge/bridge/fivem/blips/shared", _ENV) or {}
local streaming = PRCore.load("@pr_bridge/bridge/fivem/streaming/client", _ENV) or {}
local addKeybind = PRCore.load("@pr_bridge/bridge/addKeybind/client", _ENV)
local addCommand = PRCore.load("@pr_bridge/bridge/addCommand/client", _ENV)
local objects = PRCore.load("@pr_bridge/bridge/fivem/objects/client", _ENV) or {}
local raycast = PRCore.load("@pr_bridge/bridge/fivem/raycast/client", _ENV) or {}
local ui = PRCore.load("@pr_bridge/bridge/fivem/ui/client", _ENV) or {}
local nui = PRCore.load("@pr_bridge/bridge/fivem/nui/client", _ENV) or {}
local instructionalButtons = PRCore.load("@pr_bridge/bridge/fivem/instructionalButtons/client", _ENV) or {}
local drawtext = PRCore.load("@pr_bridge/bridge/fivem/drawtext/client", _ENV) or {}
local dui = PRCore.load("@pr_bridge/bridge/fivem/dui/client", _ENV) or {}
local editorCamera = PRCore.load("@pr_bridge/bridge/fivem/editorCamera/client", _ENV) or {}
local moduleEnv = setmetatable({
    PRFivemNet = net,
    PRVehicleCache = vehicleCache,
}, {
    __index = _ENV,
})
local vehicleProperties = PRCore.load("@pr_bridge/bridge/fivem/vehicleProperties/client", moduleEnv) or {}
moduleEnv.PRVehicleProperties = vehicleProperties
local tuning = PRCore.load("@pr_bridge/bridge/fivem/tuning/client", moduleEnv) or {}
local gizmo = PRCore.load("@pr_bridge/bridge/fivem/gizmo/client", setmetatable({
    PRInstructionalButtons = instructionalButtons,
    PRDrawText = drawtext,
    PRStreaming = streaming,
    PREditorCamera = editorCamera,
    PRAddKeybind = addKeybind,
    PRGizmoSendNui = function(action, data)
        TriggerEvent("pr_bridge:ui:send", action, data)
    end,
}, {
    __index = _ENV,
})) or {}
local devlaser = PRCore.load("@pr_bridge/bridge/fivem/devlaser/client", setmetatable({
    PRInstructionalButtons = instructionalButtons,
    PRDrawText = drawtext,
    PRGizmo = gizmo,
    PRRaycast = raycast,
}, {
    __index = _ENV,
})) or {}
local devtools = PRCore.load("@pr_bridge/bridge/fivem/devtools/client", setmetatable({
    PRInstructionalButtons = instructionalButtons,
    PRDrawText = drawtext,
    PRStreaming = streaming,
    PREditorCamera = editorCamera,
    PRAddKeybind = addKeybind,
}, {
    __index = _ENV,
})) or {}

fivem.net = net
fivem.vehicleCache = vehicleCache
fivem.vehicleState = vehicleState
fivem.entityState = vehicleState.props
fivem.blips = blips
fivem.streaming = streaming
fivem.addKeybind = addKeybind
fivem.keybind = addKeybind
fivem.keybinds = addKeybind
fivem.addCommand = addCommand
fivem.command = addCommand
fivem.commands = addCommand
fivem.objects = objects
fivem.proximity = PRCore.load('@pr_bridge/bridge/fivem/proximity/shared', _ENV)(objects, 'client', setmetatable({}, {
    __index = function(_, key) return (Bridge or pr_lib or {}).cache and (Bridge or pr_lib).cache[key] end,
}))
fivem.raycast = raycast
fivem.ui = ui
fivem.nui = nui
fivem.instructionalButtons = instructionalButtons
fivem.buttons = instructionalButtons
fivem.drawtext = drawtext
fivem.drawText = drawtext
fivem.textui = drawtext
fivem.textUI = drawtext
fivem.dui = dui
fivem.duis = dui
fivem.editorCamera = editorCamera
fivem.editor_camera = editorCamera
fivem.gizmo = gizmo
fivem.devlaser = devlaser
fivem.devLaser = devlaser
fivem.devtools = devtools
fivem.devTools = devtools
fivem.developerTools = devtools
fivem.vehicleProperties = vehicleProperties
fivem.tuning = tuning
fivem.getVehicleProperties = vehicleProperties.get
fivem.setVehicleProperties = vehicleProperties.set

fivem.vehicle = {
    cache = vehicleCache,
    state = vehicleState,
    net = net,
    getProperties = vehicleProperties.get,
    setProperties = vehicleProperties.set,
    getNetId = net.getNetId,
    getEntity = net.getEntity,
    getVehicle = net.getVehicle,
    resolve = net.resolveVehicle,
    getOwner = net.getOwner,
    findInRadius = objects.getVehiclesInRadius,
    findClosest = objects.getClosestVehicle,
    tuning = tuning,
}

fivem.vehicles = {
    findInRadius = objects.getVehiclesInRadius,
    findByModelInRadius = objects.getVehiclesByModelInRadius,
    findClosest = objects.getClosestVehicle,
    findClosestByModel = objects.getClosestVehicleByModel,
    tuning = tuning,
}

fivem.props = {
    state = vehicleState.props,
}

fivem.editor = {
    camera = editorCamera,
    gizmo = gizmo,
    devlaser = devlaser,
    devLaser = devlaser,
    devtools = devtools,
    devTools = devtools,
    drawtext = drawtext,
    drawText = drawtext,
    dui = dui,
}

return fivem
