-- SPDX-License-Identifier: Apache-2.0
-- Native FSX Core storage adapter backed by FSX.data.* (embedded WAL SQLite world.sqlite3).
--
-- FSX Core holds an exclusive lock on world.sqlite3 with strict invariants and durable
-- operation receipts; it intentionally does not accept arbitrary raw SQL from scripts.
-- Use the structured key/value methods below (`get`, `set`, `getShared`, `listShared`,
-- `setShared`, `getAccount`, `setAccount`) for native FSX persistence.
-- If a server runs legacy SQL scripts alongside FSX, start `oxmysql` so ConfigBridge
-- selects the SQL adapter automatically.

if ActiveBridges["database"] ~= "fsx" then return end

local rpc = PRCore.load("@pr_bridge/bridge/frameworks/fsx/rpc", _ENV)

local database = {
    driver = "fsx",
    resource = "fsx_core",
    context = "server",
}

local warnedSql = {}

local function warnRawSql(method, cb)
    if Debug and not warnedSql[method] then
        warnedSql[method] = true
        Debug("WARNING", ("[database:fsx] '%s' was called, but FSX Core uses structured durable FSX.data storage instead of arbitrary raw SQL. Use database.get/set/getShared/setShared or start oxmysql for legacy SQL resources."):format(method))
    end
    if type(cb) == "function" then
        cb(nil)
    end
    return nil
end

local function deliver(cb, value, err)
    if type(cb) == "function" then
        cb(value, err)
    end
    return value, err
end

function database.isReady()
    return rpc.call("isReady") == true
end

function database.GetResourceName()
    return "fsx_core"
end

function database.ready(cb)
    if type(cb) ~= "function" then
        return database.isReady()
    end
    CreateThread(function()
        while not database.isReady() do
            Wait(50)
        end
        cb(true)
    end)
end

-- ============================================================================
-- Native FSX Durable Storage (FSX.data.*)
-- ============================================================================

--- Read a character-scoped durable key from FSX.data.
function database.get(sourceOrCharId, key, cb)
    local value, versionOrErr = rpc.call("dataGet", sourceOrCharId, key)
    return deliver(cb, value, versionOrErr)
end

--- Write (or delete with value = nil) a character-scoped durable key via FSX.data.set.
function database.set(sourceOrCharId, key, value, expectedVersion, cb)
    if type(expectedVersion) == "function" then
        cb = expectedVersion
        expectedVersion = nil
    end
    local ok, resultOrErr = rpc.call("dataSet", sourceOrCharId, key, value, expectedVersion)
    return deliver(cb, ok == true, resultOrErr)
end

--- Read a shared world-scoped durable key from FSX.data.getShared.
function database.getShared(key, namespace, cb)
    if type(namespace) == "function" then
        cb = namespace
        namespace = nil
    end
    local value, versionOrErr = rpc.call("dataGetShared", key, namespace)
    return deliver(cb, value, versionOrErr)
end

--- List keys in the shared world namespace via FSX.data.listShared.
function database.listShared(prefix, cursor, namespace, cb)
    if type(prefix) == "function" then
        cb, prefix = prefix, nil
    elseif type(cursor) == "function" then
        cb, cursor = cursor, nil
    elseif type(namespace) == "function" then
        cb, namespace = namespace, nil
    end
    local page, err = rpc.call("dataListShared", prefix, cursor, namespace)
    return deliver(cb, page, err)
end

--- Write (or delete with value = nil) a shared world-scoped durable key via FSX.data.setShared.
function database.setShared(key, value, expectedVersion, cb)
    if type(expectedVersion) == "function" then
        cb = expectedVersion
        expectedVersion = nil
    end
    local ok, resultOrErr = rpc.call("dataSetShared", key, value, expectedVersion)
    return deliver(cb, ok == true, resultOrErr)
end

--- Read an account-scoped durable key via FSX.data.getAccount.
function database.getAccount(source, key, cb)
    local value, versionOrErr = rpc.call("dataGetAccount", source, key)
    return deliver(cb, value, versionOrErr)
end

--- Write (or delete with value = nil) an account-scoped durable key via FSX.data.setAccount.
function database.setAccount(source, key, value, expectedVersion, cb)
    if type(expectedVersion) == "function" then
        cb = expectedVersion
        expectedVersion = nil
    end
    local ok, resultOrErr = rpc.call("dataSetAccount", source, key, value, expectedVersion)
    return deliver(cb, ok == true, resultOrErr)
end

-- ============================================================================
-- Legacy raw SQL surface (explicitly unsupported on native FSX storage)
-- ============================================================================

function database.query(_, _, cb) return warnRawSql("query", cb) end
function database.execute(_, _, cb) return warnRawSql("execute", cb) end
function database.insert(_, _, cb) return warnRawSql("insert", cb) end
function database.scalar(_, _, cb) return warnRawSql("scalar", cb) end
function database.single(_, _, cb) return warnRawSql("single", cb) end
function database.prepare(_, _, cb) return warnRawSql("prepare", cb) end
function database.rawExecute(_, _, cb) return warnRawSql("rawExecute", cb) end
function database.transaction(_, _, cb) return warnRawSql("transaction", cb) end
function database.update(_, _, cb) return warnRawSql("update", cb) end
function database.run(_, _, cb) return warnRawSql("run", cb) end

database.read = database.query
database.fetch = database.query
database.fetchAll = database.query
database.write = database.execute
database.auto = database.run

return database
