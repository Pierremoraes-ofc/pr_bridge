-- Server-side helpers for public profiles. Providers receive only the validated platform ID.
if not IsDuplicityVersion() then return end

local profiles, nextRequest = {}, {}
local discordURL = 'https://discord-lookup.lookupbotdc.workers.dev/search/'
local steamURL = 'https://steamgpt.net/profile/'

local function request(provider, url)
    local now = GetGameTimer()
    if now < (nextRequest[provider] or 0) then return end
    nextRequest[provider] = now + 1000

    local response = promise.new()
    local settled = false
    local function finish(value)
        if settled then return end
        settled = true
        response:resolve(value)
    end
    local started = pcall(PerformHttpRequest, url, function(status, body, headers)
        if settled then return end
        if status == 429 then
            local seconds
            for key, value in pairs(headers or {}) do
                if key:lower() == 'retry-after' then seconds = tonumber(value) end
            end
            nextRequest[provider] = GetGameTimer() + math.max(60, seconds or 60) * 1000
        end
        if status == 200 and type(body) == 'string' and #body <= 65536 then
            local ok, payload = pcall(json.decode, body)
            if ok and type(payload) == 'table' then return finish(payload) end
        end
        finish(false)
    end, 'GET', '', { Accept = 'application/json' }, { followLocation = false })
    if not started then return end
    SetTimeout(5000, function() finish(false) end)
    return Citizen.Await(response) or nil
end

local function fields(source, keys)
    local result = {}
    for _, key in ipairs(keys) do
        local value = source[key]
        local kind = type(value)
        if kind == 'boolean' or kind == 'number' or (kind == 'string' and #value <= 512) then
            result[key] = value
        end
    end
    return result
end

function profiles.discordId(value)
    local id = type(value) == 'string' and value:match('^discord:(%d+)$')
    if id and #id >= 17 and #id <= 20 then return id end
end

function profiles.steamId(value)
    local hex = type(value) == 'string' and value:match('^steam:(%x+)$')
    local id = hex and #hex <= 16 and tonumber(hex, 16)
    if id and id > 0 then return tostring(id) end
end

function profiles.discord(id)
    if not profiles.discordId('discord:' .. (type(id) == 'string' and id or '')) then return end
    local payload = request('discord', discordURL .. id)
    local user = payload and payload.user
    if type(user) ~= 'table' or user.id ~= id or type(user.username) ~= 'string' or user.username == '' then return end
    local profile = fields(user, { 'id', 'username', 'global_name', 'discriminator', 'avatar', 'banner',
        'accent_color', 'banner_color', 'public_flags', 'bot' })
    local urls = fields(payload, { 'avatar_url', 'banner_url' })
    profile.avatar_url, profile.banner_url = urls.avatar_url, urls.banner_url
    return profile
end

function profiles.steam(id)
    if type(id) ~= 'string' or #id ~= 17 or not id:match('^%d+$') then return end
    local payload = request('steam', steamURL .. id .. '.json')
    local data = payload and payload.result == 'success' and payload.data
    local user = type(data) == 'table' and data.steam
    if type(user) ~= 'table' or data.steamid64 ~= id or user.steamid ~= id or
        type(user.personaname) ~= 'string' or user.personaname == '' then return end
    local profile = fields(user, { 'personaname', 'profileurl', 'avatar', 'avatarmedium', 'avatarfull',
        'avatarhash', 'communityvisibilitystate', 'profilestate', 'timecreated', 'loccountrycode' })
    profile.id = id
    if type(data.ids) == 'table' then profile.ids = fields(data.ids, { 'steamid64', 'steamid', 'steamid3' }) end
    return profile
end

return profiles
