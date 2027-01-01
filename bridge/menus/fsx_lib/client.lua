-- SPDX-License-Identifier: Apache-2.0
local menus = {}
if ActiveBridges["menus"] ~= "fsx_lib" then return end

if Debug then
    Debug("SUCCESS", Lang:t("Debug.MenuDetected", { menu = "FSX Lib" }))
end

function menus.GetResourceName()
    return "fsx_lib"
end

function menus.RegisterContext(context)
    return exports.fsx_lib:registerContext(context)
end

function menus.ShowContext(id)
    return exports.fsx_lib:showContext(id)
end

function menus.HideContext(onExit)
    return exports.fsx_lib:hideContext(onExit)
end

function menus.GetOpenContextMenu()
    return exports.fsx_lib:getOpenContextMenu()
end

function menus.RegisterMenu(data, cb)
    return exports.fsx_lib:registerMenu(data, cb)
end

function menus.ShowMenu(id, startIndex)
    return exports.fsx_lib:showMenu(id, startIndex)
end

function menus.HideMenu(onExit)
    return exports.fsx_lib:hideMenu(onExit)
end

function menus.InputDialog(heading, rows, options)
    return exports.fsx_lib:inputDialog(heading, rows, options)
end

function menus.AlertDialog(data, timeout)
    if type(data) == "table" and timeout ~= nil and data.timeout == nil then
        data.timeout = timeout
    end
    return exports.fsx_lib:alertDialog(data)
end

return menus
