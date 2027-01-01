-- SPDX-License-Identifier: Apache-2.0
local inventory = {}
if ActiveBridges["inventory"] ~= "fsx" then return end

local rpc = PRCore.load("@pr_bridge/bridge/frameworks/fsx/rpc", _ENV)
local localUsableHandlers = {}

if Debug then
    Debug("SUCCESS", Lang:t("Debug.InventoryDetected", { inventory = "FSX Inventory" }))
end

function inventory.GetResourceName()
    if PRCore.isResourceStarted("fsx_inventory") then
        return "fsx_inventory"
    end
    return "fsx_core"
end

function inventory.AddItem(source, item, count, metadata)
    local ok, err = rpc.call("invAddItem", tonumber(source), tostring(item), count or 1, metadata)
    return ok == true, err
end

function inventory.RemoveItem(source, item, count, metadata)
    local ok, err = rpc.call("invRemoveItem", tonumber(source), tostring(item), count or 1, metadata)
    return ok == true, err
end

function inventory.GetItem(source, item, _, returnsCount)
    return rpc.call("invGetItem", tonumber(source), tostring(item), returnsCount == true)
end

inventory.GetItemByName = inventory.GetItem

function inventory.GetItemCount(source, item)
    return tonumber(rpc.call("invGetItemCount", tonumber(source), tostring(item))) or 0
end

function inventory.HasItem(source, item, count)
    return inventory.GetItemCount(source, item) >= (tonumber(count) or 1)
end

function inventory.CanCarryItem(source, item, count)
    return rpc.call("invCanCarry", tonumber(source), tostring(item), count or 1) == true
end

function inventory.GetInventory(source)
    return rpc.call("invGetInventory", tonumber(source)) or {}
end

inventory.GetInventoryItems = inventory.GetInventory

function inventory.ClearInventory(source)
    local ok, err = rpc.call("invClearInventory", tonumber(source))
    return ok == true, err
end

function inventory.SetMetadata(source, slot, metadata)
    local ok, err = rpc.call("invSetMetadata", tonumber(source), slot, metadata)
    return ok == true, err
end

function inventory.Items(itemName)
    return rpc.call("invItems", itemName)
end

function inventory.GetItemLabel(itemName)
    local def = inventory.Items(itemName)
    if type(def) == "table" and def.label then
        return def.label
    end
    return tostring(itemName or "")
end

function inventory.RegisterStash(id, label, slots, maxWeight, owner)
    local ok, result = rpc.call("invRegisterStash", tostring(id), label, slots, maxWeight, owner)
    return ok == true, result
end

function inventory.ClearStash(id)
    local ok, err = rpc.call("invClearStash", tostring(id))
    return ok == true, err
end

function inventory.OpenStash(source, id)
    local ok, err = rpc.call("invOpenStash", tonumber(source), tostring(id))
    return ok == true, err
end

function inventory.forceOpenInventory(source, invType, data)
    if invType == "stash" and data then
        local stashId = type(data) == "table" and (data.id or data.name) or data
        return inventory.OpenStash(source, stashId)
    elseif invType == "player" and data then
        return inventory.InspectInventory(data, source)
    end
    local ok, err = rpc.call("invOpenInventory", tonumber(source))
    return ok == true, err
end

function inventory.CloseInventory(source)
    local ok, err = rpc.call("invCloseInventory", tonumber(source))
    return ok == true, err
end

function inventory.InspectInventory(target, source)
    local ok, err = rpc.call("invSearchPlayer", tonumber(source), tonumber(target))
    return ok == true, err
end

function inventory.RegisterUsableItem(item, cb)
    if type(item) ~= "string" or item == "" or type(cb) ~= "function" then
        return false
    end

    local owner = GetCurrentResourceName()
    local eventName = ("pr_bridge:fsx:useItem:%s:%s"):format(owner, item)
    if not localUsableHandlers[eventName] then
        localUsableHandlers[eventName] = true
        AddEventHandler(eventName, function(src, itemData)
            local ok, err = pcall(cb, src, itemData)
            if not ok and Debug then
                Debug("ERROR", ("[fsx] usable item '%s' failed: %s"):format(item, tostring(err)))
            end
        end)
    end

    local ok = rpc.call("registerUsableItem", item, eventName)
    return ok == true
end

return inventory
