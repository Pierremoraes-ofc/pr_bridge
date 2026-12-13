local context = PRCore.context
local settings = {}
function settings.getKey()
    local stored = context == 'client' and GetResourceKvpString('pr_bridge:locale')
    if stored and stored ~= '' then return stored end

    local configured = GetConvar('pr_bridge:locale', '')
    if configured ~= '' then return configured end

    local legacy = context == 'client' and GetResourceKvpString('ox_compat:locale')
    return legacy or GetConvar('ox:locale', 'en')
end
function settings.setKey(key)
    assert(type(key) == 'string' and key:match('^[%w_-]+$'), 'Invalid locale key')
    if context == 'client' then SetResourceKvp('pr_bridge:locale', key) end
    TriggerEvent('pr_bridge:setLocale', key)
end
return settings
