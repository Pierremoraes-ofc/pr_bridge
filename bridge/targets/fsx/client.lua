-- SPDX-License-Identifier: Apache-2.0
local target = {}
if ActiveBridges["target"] ~= "fsx" then return end

local fsx_target = exports.fsx_target

function target.GetResourceName()
    return "fsx_target"
end

function target.FixOptions(options)
    if type(options) ~= "table" then return options end
    local list = options[1] ~= nil and options or { options }
    local out = {}
    for i = 1, #list do
        local src = list[i]
        if type(src) == "table" then
            local opt = {}
            for k, v in pairs(src) do
                opt[k] = v
            end
            if opt.onSelect == nil and type(opt.action) == "function" then
                opt.onSelect = opt.action
            end
            if opt.groups == nil and (opt.job ~= nil or opt.gang ~= nil) then
                opt.groups = opt.job or opt.gang
            end
            if opt.items == nil and opt.item ~= nil then
                opt.items = opt.item
            end
            out[#out + 1] = opt
        end
    end
    return out
end

function target.disableTargeting(state)
    fsx_target:disableTargeting(state == true)
end

function target.isActive()
    return fsx_target:isActive() == true
end

function target.zoneExists(idOrName)
    return fsx_target:zoneExists(idOrName) == true
end

function target.getTargetOptions(entity)
    return fsx_target:getTargetOptions(entity)
end

function target.addGlobalOption(options)
    return fsx_target:addGlobalOption(target.FixOptions(options))
end

function target.removeGlobalOption(optionNames)
    return fsx_target:removeGlobalOption(optionNames)
end

function target.addGlobalObject(options)
    return fsx_target:addGlobalObject(target.FixOptions(options))
end

function target.removeGlobalObject(optionNames)
    return fsx_target:removeGlobalObject(optionNames)
end

function target.addGlobalPed(options)
    return fsx_target:addGlobalPed(target.FixOptions(options))
end

function target.removeGlobalPed(optionNames)
    return fsx_target:removeGlobalPed(optionNames)
end

function target.addGlobalPlayer(options)
    return fsx_target:addGlobalPlayer(target.FixOptions(options))
end

function target.removeGlobalPlayer(optionNames)
    return fsx_target:removeGlobalPlayer(optionNames)
end

function target.addGlobalVehicle(options)
    return fsx_target:addGlobalVehicle(target.FixOptions(options))
end

function target.removeGlobalVehicle(optionNames)
    return fsx_target:removeGlobalVehicle(optionNames)
end

function target.addModel(models, options)
    return fsx_target:addModel(models, target.FixOptions(options))
end

function target.removeModel(models, optionNames)
    return fsx_target:removeModel(models, optionNames)
end

function target.addEntity(netIds, options)
    return fsx_target:addEntity(netIds, target.FixOptions(options))
end

function target.removeEntity(netIds, optionNames)
    return fsx_target:removeEntity(netIds, optionNames)
end

function target.addLocalEntity(entities, options)
    return fsx_target:addLocalEntity(entities, target.FixOptions(options))
end

function target.removeLocalEntity(entities, optionNames)
    return fsx_target:removeLocalEntity(entities, optionNames)
end

function target.addSphereZone(parameters)
    if type(parameters) == "table" and parameters.options then
        parameters.options = target.FixOptions(parameters.options)
    end
    return fsx_target:addSphereZone(parameters)
end

function target.addBoxZone(parameters)
    if type(parameters) == "table" and parameters.options then
        parameters.options = target.FixOptions(parameters.options)
    end
    return fsx_target:addBoxZone(parameters)
end

function target.addPolyZone(parameters)
    if type(parameters) == "table" and parameters.options then
        parameters.options = target.FixOptions(parameters.options)
    end
    return fsx_target:addPolyZone(parameters)
end

function target.removeZone(id)
    return fsx_target:removeZone(id)
end

return target
