-- SPDX-License-Identifier: Apache-2.0
-- Pure Lua helpers for FSX Core durable operations, minor-unit currency conversion,
-- canonical metadata sanitization, and identifier normalization.

local Ops = {}

local function clampMinorDigits(minorDigits)
    local d = tonumber(minorDigits)
    if d == nil and Config and Config.FSX then
        d = tonumber(Config.FSX.MinorDigits)
    end
    d = math.floor(d or 0)
    if d < 0 then d = 0 end
    if d > 4 then d = 4 end
    return d
end

local function minorScale(minorDigits)
    return math.floor(10 ^ clampMinorDigits(minorDigits))
end

--- Converts whole currency units (e.g. 125) to an FSX canonical minor-unit string (e.g. "12500").
---@param wholeAmount number|string
---@param minorDigits? integer
---@return string?
function Ops.ToMinorUnits(wholeAmount, minorDigits)
    local n = tonumber(wholeAmount)
    if not n or n ~= n or n == math.huge or n == -math.huge then return nil end
    local scaled = math.floor(n * minorScale(minorDigits) + 0.5)
    if scaled < 0 then return nil end
    return tostring(scaled)
end

--- Converts an FSX minor-unit string (e.g. "12550") to whole integer units (e.g. 125).
---@param minorStr number|string
---@param minorDigits? integer
---@return integer?
function Ops.FromMinorUnits(minorStr, minorDigits)
    local n = tonumber(minorStr)
    if not n or n ~= n or n == math.huge or n == -math.huge then return nil end
    return math.floor(n / minorScale(minorDigits))
end

--- Sanitizes a free-text reason into a valid FSX identifier ([a-z0-9._-], <= 48 chars).
---@param reason any
---@param fallback? string
---@return string
function Ops.SanitizeReason(reason, fallback)
    local r = tostring(reason or fallback or "pr_bridge"):lower()
    r = r:gsub("[^a-z0-9._-]", "_"):gsub("^_+", ""):sub(1, 48)
    if r == "" then return fallback or "pr_bridge" end
    return r
end

--- Normalizes an arbitrary identifier into a valid FSX ID (^[a-z][a-z0-9._-]{0,47}$).
---@param raw any
---@param prefix? string
---@return string
function Ops.ToFsxId(raw, prefix)
    local s = tostring(raw or ""):lower():gsub("[^a-z0-9._-]", "_")
    local p = prefix and tostring(prefix):lower():gsub("[^a-z0-9._-]", "_") or ""
    if p ~= "" and s:sub(1, #p) ~= p then
        s = p .. s
    end
    if not s:match("^[a-z]") then
        s = "i_" .. s
    end
    return s:sub(1, 48)
end

local function isValidInteger(n)
    return n == n and n ~= math.huge and n ~= -math.huge and n >= 0 and math.floor(n) == n
end

local function sanitizeMetaValue(value, depth)
    local t = type(value)
    if t == "string" then
        return value:sub(1, 256)
    elseif t == "boolean" then
        return value
    elseif t == "number" then
        if isValidInteger(value) then
            return math.floor(value)
        end
        return nil
    elseif t == "table" then
        if depth >= 2 then return nil end
        local out = {}
        local count = 0
        for k, v in pairs(value) do
            if type(k) == "string" then
                local cleanKey = k:lower():gsub("[^a-z0-9_]", "_"):sub(1, 32)
                if cleanKey ~= "" then
                    local cleanVal = sanitizeMetaValue(v, depth + 1)
                    if cleanVal ~= nil then
                        out[cleanKey] = cleanVal
                        count = count + 1
                    end
                end
            elseif type(k) == "number" and isValidInteger(k) and k >= 1 then
                local cleanVal = sanitizeMetaValue(v, depth + 1)
                if cleanVal ~= nil then
                    out[k] = cleanVal
                    count = count + 1
                end
            end
        end
        if count == 0 then return nil end
        return out
    end
    return nil
end

--- Enforces FSX canonical item metadata constraints:
--- lowercase [a-z0-9_] keys, depth <= 2, no floats/negatives/functions/nil, encoded JSON <= 1024 bytes.
---@param meta any
---@return table?
function Ops.SanitizeMetadata(meta)
    if type(meta) ~= "table" then return nil end
    local clean = sanitizeMetaValue(meta, 0)
    if type(clean) ~= "table" then return nil end
    if json and type(json.encode) == "function" then
        local ok, encoded = pcall(json.encode, clean)
        if not ok or type(encoded) ~= "string" or #encoded > 1024 then
            return nil
        end
    end
    return clean
end

--- Returns true if an FSX durable receipt committed cleanly.
---@param receipt any
---@return boolean
function Ops.IsCommitted(receipt)
    return type(receipt) == "table" and receipt.status == "committed"
end

--- Executes a durable player-scoped FSX operation with backoff retry and OUTCOME_UNKNOWN resolution.
---@param fsx table
---@param actor table
---@param callFn fun(opId: string): table?, table?
---@param maxRetries? integer
---@return table? receipt
---@return table? err
function Ops.RunDurable(fsx, actor, callFn, maxRetries)
    if not fsx or not actor then
        return nil, { code = "NOT_READY", message = "FSX actor handle unavailable" }
    end

    local opId, idErr = fsx.operation.new(actor)
    if not opId then return nil, idErr end

    local attempts = math.max(1, maxRetries or 2)
    for attempt = 1, attempts do
        local receipt, err = callFn(opId)
        if receipt then return receipt, nil end
        if not err then return nil, { code = "UNAVAILABLE", message = "Unknown FSX error" } end

        if err.code == "OUTCOME_UNKNOWN" then
            local resolved, rErr = fsx.operation.resolve(actor, opId)
            if resolved then return resolved, nil end
            return nil, rErr or err
        end

        if err.retry == "backoff" and attempt < attempts then
            Wait(math.min(1000, (err.retryAfterMs or 100) * attempt))
        else
            return nil, err
        end
    end

    return nil, { code = "UNAVAILABLE", message = "Exceeded durable retries" }
end

--- Executes a durable resource-scoped FSX operation (*Any, stash, shared data) using FSX.operation.new(nil).
---@param fsx table
---@param callFn fun(opId: string): table?, table?
---@param maxRetries? integer
---@return table? receipt
---@return table? err
function Ops.RunDurableAny(fsx, callFn, maxRetries)
    if not fsx then
        return nil, { code = "NOT_READY", message = "FSX SDK unavailable" }
    end

    local opId, idErr = fsx.operation.new(nil)
    if not opId then return nil, idErr end

    local attempts = math.max(1, maxRetries or 2)
    for attempt = 1, attempts do
        local receipt, err = callFn(opId)
        if receipt then return receipt, nil end
        if not err then return nil, { code = "UNAVAILABLE", message = "Unknown FSX error" } end

        if err.code == "OUTCOME_UNKNOWN" then
            local resolved, rErr = fsx.operation.resolve(nil, opId)
            if resolved then return resolved, nil end
            return nil, rErr or err
        end

        if err.retry == "backoff" and attempt < attempts then
            Wait(math.min(1000, (err.retryAfterMs or 100) * attempt))
        else
            return nil, err
        end
    end

    return nil, { code = "UNAVAILABLE", message = "Exceeded durable retries" }
end

return Ops
