-- SPDX-License-Identifier: Apache-2.0
local textui = {}
if ActiveBridges["textui"] ~= "fsx_lib" then return end

function textui.GetResourceName()
    return "fsx_lib"
end

function textui.Show(text, options)
    return exports.fsx_lib:showTextUI(tostring(text or ""), options)
end

function textui.Hide()
    return exports.fsx_lib:hideTextUI()
end

function textui.IsOpen()
    return exports.fsx_lib:isTextUIOpen()
end

textui.show = textui.Show
textui.hide = textui.Hide
textui.isOpen = textui.IsOpen

return textui
