-- SPDX-License-Identifier: Apache-2.0
-- Client-side self-hosted FSX SDK bridge inside `pr_bridge`.
-- Loads @fsx_core/client/sdk.lua dynamically ONLY inside `pr_bridge` when `fsx_core`
-- is started/starting, keeping non-FSX deployments unaffected.

if _G.__pr_bridge_fsx_host_client then
    return _G.__pr_bridge_fsx_host_client
end

assert(PRCore.context == "client", "fsx host_client must run on the client")
assert(GetCurrentResourceName() == "pr_bridge", "fsx host_client must only run inside pr_bridge")

local CLIENT_FIELDS = {
    "profile",
    "job",
    "groups",
    "balance",
    "accounts",
    "status",
    "session",
    "inventory",
    "licenses",
}

local function loadFsxClientSdk()
    if type(_G.FSX) == "table" and type(_G.FSX.client) == "table" then
        return _G.FSX
    end

    local state = GetResourceState("fsx_core")
    if state ~= "started" and state ~= "starting" then
        return nil
    end

    local chunk = LoadResourceFile("fsx_core", "client/sdk.lua")
    if not chunk then return nil end

    local fn, err = load(chunk, "@@fsx_core/client/sdk.lua", "t", _ENV)
    if not fn then
        if Debug then
            Debug("ERROR", ("[fsx] failed to compile @fsx_core/client/sdk.lua: %s"):format(tostring(err)))
        end
        return nil
    end

    local ok, runErr = pcall(fn)
    if not ok then
        if Debug then
            Debug("ERROR", ("[fsx] failed to execute @fsx_core/client/sdk.lua: %s"):format(tostring(runErr)))
        end
        return nil
    end

    return _G.FSX or _ENV.FSX
end

local function getSdk()
    local sdk = _G.FSX or _ENV.FSX
    if type(sdk) == "table" and type(sdk.client) == "table" then
        return sdk
    end
    return loadFsxClientSdk()
end

local ops = {}

function ops.isReady()
    local sdk = getSdk()
    return type(sdk) == "table" and type(sdk.client) == "table"
end

function ops.isLoaded()
    local sdk = getSdk()
    if not sdk or not sdk.client then return false end
    return sdk.client.isLoaded() == true
end

function ops.getField(field)
    local sdk = getSdk()
    if not sdk or not sdk.client or type(field) ~= "string" then return nil end
    return sdk.client.get(field)
end

function ops.getSnapshot()
    local sdk = getSdk()
    if not sdk or not sdk.client then return nil end
    local snap = { loaded = sdk.client.isLoaded() == true }
    for i = 1, #CLIENT_FIELDS do
        local name = CLIENT_FIELDS[i]
        snap[name] = sdk.client.get(name)
    end
    return snap
end

local function dispatch(op, ...)
    local handler = ops[op]
    if not handler then
        return nil, ("unknown_fsx_client_op:%s"):format(tostring(op))
    end
    return handler(...)
end

exports("pr_bridge_fsx_client_call", function(op, ...)
    return dispatch(op, ...)
end)

local host = { call = dispatch }
_G.__pr_bridge_fsx_host_client = host
return host
