-- SPDX-License-Identifier: Apache-2.0
if ActiveBridges["database"] ~= "fsx" then return end

local database = {
    driver = "fsx",
    resource = "fsx_core",
    context = "client",
}

local function serverOnly(method, cb)
    if Debug then
        Debug("WARNING", ("[database:fsx] '%s' is server-only."):format(method))
    end
    if type(cb) == "function" then
        cb(nil)
    end
    return nil
end

function database.isReady() return false end
function database.GetResourceName() return "fsx_core" end
function database.ready(cb)
    if type(cb) == "function" then cb(false) end
    return false
end

function database.get(_, _, cb) return serverOnly("get", cb) end
function database.set(_, _, _, _, cb) return serverOnly("set", cb) end
function database.getShared(_, _, cb) return serverOnly("getShared", cb) end
function database.listShared(_, _, _, cb) return serverOnly("listShared", cb) end
function database.setShared(_, _, _, cb) return serverOnly("setShared", cb) end
function database.getAccount(_, _, cb) return serverOnly("getAccount", cb) end
function database.setAccount(_, _, _, cb) return serverOnly("setAccount", cb) end

function database.query(_, _, cb) return serverOnly("query", cb) end
function database.execute(_, _, cb) return serverOnly("execute", cb) end
function database.insert(_, _, cb) return serverOnly("insert", cb) end
function database.scalar(_, _, cb) return serverOnly("scalar", cb) end
function database.single(_, _, cb) return serverOnly("single", cb) end
function database.prepare(_, _, cb) return serverOnly("prepare", cb) end
function database.rawExecute(_, _, cb) return serverOnly("rawExecute", cb) end
function database.transaction(_, _, cb) return serverOnly("transaction", cb) end
function database.update(_, _, cb) return serverOnly("update", cb) end
function database.run(_, _, cb) return serverOnly("run", cb) end

database.read = database.query
database.fetch = database.query
database.fetchAll = database.query
database.write = database.execute
database.auto = database.run

return database
