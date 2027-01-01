-- SPDX-License-Identifier: Apache-2.0
-- Shared RPC proxy that routes FSX adapter calls to the single self-hosted
-- FSX SDK instance inside `pr_bridge`. Consumer resources using @pr_bridge/init.lua
-- never load @fsx_core/.../sdk.lua directly and therefore do not need per-resource
-- fsx_grants.

local rpc = {}
local cachedHost

local function getLocalHost()
    if cachedHost ~= nil then return cachedHost end
    if PRCore.context == "server" then
        cachedHost = PRCore.load("@pr_bridge/bridge/frameworks/fsx/host_server", _ENV)
    else
        cachedHost = PRCore.load("@pr_bridge/bridge/frameworks/fsx/host_client", _ENV)
    end
    return cachedHost
end

--- Calls an FSX host operation either directly (inside `pr_bridge`) or via export (consumer VM).
---@param op string
---@return any ...
function rpc.call(op, ...)
    if GetCurrentResourceName() == "pr_bridge" then
        local host = getLocalHost()
        if host and type(host.call) == "function" then
            return host.call(op, ...)
        end
        return nil, "fsx_host_unavailable"
    end

    local exportName = PRCore.context == "server" and "pr_bridge_fsx_call" or "pr_bridge_fsx_client_call"
    local args = table.pack(...)
    local ok, a, b, c = pcall(function()
        return exports.pr_bridge[exportName](exports.pr_bridge, op, table.unpack(args, 1, args.n))
    end)
    if not ok then
        return nil, tostring(a)
    end
    return a, b, c
end

return rpc
