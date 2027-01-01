-- SPDX-License-Identifier: Apache-2.0
local progress = {}
if ActiveBridges["progressbar"] ~= "fsx_lib" then return end

local function buildSpec(duration, label, anim, position)
    local spec = {
        duration = tonumber(duration) or 1000,
        label = tostring(label or ""),
        useWhileDead = false,
        canCancel = true,
        disable = {
            move = true,
        },
        position = position,
    }
    if type(anim) == "table" then
        if anim.dict and anim.clip then
            spec.anim = {
                dict = anim.dict,
                clip = anim.clip,
                flag = anim.flag,
            }
        elseif anim.scenario then
            spec.anim = {
                scenario = anim.scenario,
            }
        elseif anim[1] and anim[2] then
            spec.anim = {
                dict = anim[1],
                clip = anim[2],
            }
        end
    end
    return spec
end

function progress.GetResourceName()
    return "fsx_lib"
end

function progress.doProgressbar(duration, label, anim)
    return exports.fsx_lib:progressBar(buildSpec(duration, label, anim)) == true
end

function progress.doProgressCircle(duration, label, anim)
    return exports.fsx_lib:progressCircle(buildSpec(duration, label, anim, Config and Config.OxCirclePosition or "bottom")) == true
end

function progress.cancelProgress()
    return exports.fsx_lib:cancelProgress() == true
end

function progress.isProgressActive()
    return exports.fsx_lib:isProgressActive() == true
end

return progress
