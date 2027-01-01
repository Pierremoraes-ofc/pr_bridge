-- SPDX-License-Identifier: Apache-2.0
local inventory = {}
if ActiveBridges["inventory"] ~= "fsx" then return end

local rpc = PRCore.load("@pr_bridge/bridge/frameworks/fsx/rpc", _ENV)

function inventory.GetResourceName()
    if PRCore.isResourceStarted("fsx_inventory") then
        return "fsx_inventory"
    end
    return "fsx_core"
end

local function normalizeItem(entry)
    if type(entry) ~= "table" then return nil end
    local name = entry.itemId or entry.name
    if not name then return nil end
    local count = tonumber(entry.quantity or entry.count or entry.amount) or 0
    return {
        slot = tonumber(entry.slot) or 0,
        name = name,
        itemId = name,
        label = entry.label or name,
        count = count,
        amount = count,
        weight = tonumber(entry.massG or entry.weight) or 0,
        metadata = type(entry.metadata) == "table" and entry.metadata or {},
    }
end

local function getBagSnapshot()
    local inv = rpc.call("getField", "inventory")
    if type(inv) ~= "table" then return {} end
    return inv
end

function inventory.GetPlayerItems()
    local bag = getBagSnapshot()
    local out = {}
    for _, entry in ipairs(bag.items or {}) do
        local item = normalizeItem(entry)
        if item then out[#out + 1] = item end
    end
    return out
end

inventory.GetPlayerInventory = inventory.GetPlayerItems

function inventory.GetItemCount(itemName)
    local target = tostring(itemName or "")
    local total = 0
    for _, item in ipairs(inventory.GetPlayerItems()) do
        if item.name == target then
            total = total + item.count
        end
    end
    return total
end

function inventory.HasItem(itemName, count)
    return inventory.GetItemCount(itemName) >= (tonumber(count) or 1)
end

function inventory.GetPlayerWeight()
    local bag = getBagSnapshot()
    return tonumber(bag.massG or bag.weight) or 0
end

function inventory.GetPlayerMaxWeight()
    local bag = getBagSnapshot()
    return tonumber(bag.massLimitG or bag.maxWeight) or 0
end

function inventory.Items(itemName)
    if itemName == nil then return nil end
    for _, item in ipairs(inventory.GetPlayerItems()) do
        if item.name == tostring(itemName) then return item end
    end
    return nil
end

function inventory.displayMetadata()
    if Debug then
        Debug("WARNING", "[fsx_inventory] displayMetadata is not natively exposed by fsx_inventory.")
    end
    return false, "unsupported"
end

function inventory.getInventoryImg(image)
    if type(image) ~= "string" or image == "" then return nil end
    return ("nui://fsx_inventory/web/images/%s"):format(image)
end

return inventory
