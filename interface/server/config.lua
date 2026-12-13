local CONFIG_PATH = "interface/data/config.json"

local defaults = {
    branding = { logoUrl = "" },
    palette = {
        primary = "#ff7a1a",
        primaryHover = "#ff8c2a",
        success = "#10b981",
        warning = "#f59e0b",
        error = "#ef4444",
        info = "#3b82f6",
        text = "#ffffff",
        textMuted = "#8e8e9f",
        surface = "#0c0c0f",
        surfaceOpacity = 0.82,
        border = "#2d2d35",
    },
    layout = {
        registerContext = "right",
        metadata = "right",
        alertDialog = "center",
        inputDialog = "center",
        registerMenu = "right",
        notify = "top-right",
        progressBar = "bottom-center",
        skillCheck = "bottom-center",
        showTextUI = "right-center",
    },
    components = {},
    radial = { model = "wheel", position = "center", size = 500, effects = true, labels = true, ring = true },
    progress = { style = "script", width = 720, height = 14, diameter = 132, percent = true, label = true,
        cancelHint = true, decoration = true, continuous = false },
    notifications = { timer = true },
    menus = { context = "cards", list = "compact" },
    target = {
        x = 50.0,
        y = 50.0,
        optionsY = 48.4,
        offsetX = 24.0,
        width = 200.0,
        height = 29.33,
        eyeSize = 36.0,
        eyeScale = 1.0,
        eyeIcon = "fa-solid fa-eye",
        scale = 1.0,
        fontSize = 14.67,
        color = "#cfd2da",
        hoverColor = "#ffffff",
        eyeColor = "#000000",
        background = "#141414",
        hoverBackground = "#1e1e1e",
        backgroundOpacity = 0.70,
        backgroundFade = 0.60,
        markerColor = "#9b9b9b",
        markerHoverColor = "#6287ec",
        markerOpacity = 0.69,
        markerIcon = "bi bi-circle",
        markerTargetIcon = "bi bi-record-circle",
        markerChangeOnTarget = true,
        markerDistance = 5.0,
        markerSize = 30.0,
        markerScale = 1.0,
        markerTargetScale = 1.0,
        markerEffect = "pulse-glow",
        markerEffectSpeed = 1.2,
        markerEffectStrength = 1.25,
        wallDetection = true,
        wallRayFlags = 277,
    },
    interact = {
        style = "obtaizen_ui",
        scale = 1.0, pinSize = 32.0, keySize = 38.0, bulletSize = 17.0,
        optionWidth = 180.0, optionHeight = 30.0, optionGap = 3.0, fontSize = 14.0,
        fontFamily = "inter", fontBold = false, keyBold = true, iconBold = false,
        textOutline = false, textOutlineColor = "#000000", textOutlineWidth = 1.0,
        iconOutline = false, iconOutlineColor = "#000000", iconOutlineWidth = 1.0,
        perspectiveEnabled = false, perspectiveMaxAngle = 25.0, perspectiveSensitivity = 1.0,
        perspectiveDistance = 600.0, perspectiveSmoothing = 120.0,
        cleanKeySize = 18.0, cleanTextColor = "#ffffff", cleanHighlightColor = "#ffb347",
        cleanIconColor = "#ffb347", cleanKeyColor = "#f4f6f8", cleanKeyTextColor = "#161616",
        cleanBackgroundColor = "#10141b", cleanBackgroundOpacity = 0,
        pinOpacity = 1, keyOpacity = 1, selectedOpacity = 1, unselectedOpacity = 1, textOpacity = 1, secondaryOpacity = 1,
        secondaryColor = "#00ffff", pinColor = "#7656ff", keyColor = "#7656ff", selectedColor = "#7656ff",
        unselectedColor = "#777777", textColor = "#ffffff", backgroundOpacity = 0.92,
        wallDetection = true, wallRayFlags = 277,
        showUI = true,
        disableOnDeath = true, disableOnNuiFocus = true, disableInVehicle = true, disableWhenCuffed = true,
    },
    bubble = {
        background = "#ffffff", backgroundOpacity = 0.96,
        border = "#222222", borderOpacity = 0.92, text = "#161616",
        minWidth = 100.0, maxWidth = 300.0, borderWidth = 2.0,
        radius = 18.0, tailSize = 16.0, fontSize = 11.0, titleSize = 12.0,
    },
}

local allowedInteractStyles = {
    clean = true,
    blue_circle = true, circle=true, ["record-circle"]=true, crosshair=true, bullseye=true, ["geo-alt-fill"]=true, ["cursor-fill"]=true, diamond=true, green_square = true, glitch = true,
    obtaizen_ui = true,
}

local allowedInteractFonts = {
    inter = true, nunito = true, ["space-grotesk"] = true,
    ["jetbrains-mono"] = true, arial = true, system = true,
}


local allowedLayout = {
    registerContext = { left = true, right = true },
    metadata = { left = true, right = true },
    alertDialog = { left = true, center = true, right = true },
    inputDialog = { left = true, center = true, right = true },
    registerMenu = { left = true, right = true },
    notify = {
        ["top-left"] = true, ["top-center"] = true, ["top-right"] = true,
        ["center-left"] = true, ["center-right"] = true,
        ["bottom-left"] = true, ["bottom-center"] = true, ["bottom-right"] = true,
    },
    progressBar = { ["top-center"] = true, ["bottom-center"] = true, center = true },
    skillCheck = { ["top-center"] = true, ["bottom-center"] = true },
    showTextUI = {
        ["left-center"] = true, ["right-center"] = true,
        ["top-center"] = true, ["bottom-center"] = true,
    },
}

local allowedTargetIcons = {
    ["fa-solid fa-eye"] = true,
    ["fa-solid fa-crosshairs"] = true,
    ["fa-solid fa-bullseye"] = true,
    ["fa-solid fa-location-crosshairs"] = true,
    ["fa-solid fa-hand-pointer"] = true,
    ["fa-solid fa-circle-dot"] = true,
}

local allowedMarkerIcons = {
    ["bi bi-circle"] = true, ["bi bi-record-circle"] = true,
    ["bi bi-crosshair"] = true, ["bi bi-bullseye"] = true,
    ["bi bi-geo-alt-fill"] = true, ["bi bi-cursor-fill"] = true,
    ["bi bi-diamond"] = true,
}

local allowedMarkerEffects = {
    none = true, pulse = true, ["pulse-glow"] = true, spin = true, breathe = true,
}

local studioRanges = {
    target = {
        x = { 0, 100 }, y = { 0, 100 }, optionsY = { 0, 100 }, offsetX = { -500, 500 },
        width = { 80, 800 }, height = { 18, 100 }, eyeSize = { 12, 120 }, eyeScale = { 0.25, 3 },
        scale = { 0.25, 3 }, fontSize = { 8, 40 }, backgroundOpacity = { 0, 1 },
        backgroundFade = { 0, 1 }, markerOpacity = { 0, 1 }, markerDistance = { 1, 25 },
        markerSize = { 12, 96 }, markerScale = { 0.25, 3 }, markerTargetScale = { 0.25, 3 },
        markerEffectSpeed = { 0.25, 5 }, markerEffectStrength = { 1, 2 }, wallRayFlags = { 1, 511 },
    },
    interact = {
        pinOpacity = {0,1}, keyOpacity = {0,1}, selectedOpacity = {0,1}, unselectedOpacity = {0,1}, textOpacity = {0,1}, secondaryOpacity = {0,1},
        scale = { 0.25, 3 }, pinSize = { 10, 120 }, keySize = { 10, 120 }, bulletSize = { 8, 60 },
        optionWidth = { 80, 600 }, optionHeight = { 18, 80 }, optionGap = { 0, 30 }, fontSize = { 8, 36 },
        backgroundOpacity = { 0, 1 }, wallRayFlags = { 1, 511 },
        cleanKeySize = { 10, 48 }, cleanBackgroundOpacity = { 0, 1 },
        textOutlineWidth = { 0, 3 }, iconOutlineWidth = { 0, 3 },
        perspectiveMaxAngle = { 0, 35 }, perspectiveSensitivity = { 0.1, 3 },
        perspectiveDistance = { 250, 2000 }, perspectiveSmoothing = { 0, 400 },
    },
    bubble = {
        backgroundOpacity = { 0, 1 }, borderOpacity = { 0, 1 }, minWidth = { 80, 400 },
        maxWidth = { 140, 800 }, borderWidth = { 0, 8 }, radius = { 0, 60 },
        tailSize = { 8, 40 }, fontSize = { 8, 28 }, titleSize = { 8, 32 },
    },
}

local function choices(set)
    local values = {}
    for value in pairs(set) do values[#values + 1] = value end
    table.sort(values)
    return values
end

local studioCatalog = {
    ranges = studioRanges,
    eyeIcons = choices(allowedTargetIcons),
    markerIcons = choices(allowedMarkerIcons),
    markerEffects = choices(allowedMarkerEffects),
    interactStyles = choices(allowedInteractStyles),
    interactFonts = choices(allowedInteractFonts),
}

local function normalizeTargetIcon(value)
    if type(value) ~= "string" or #value > 96 or value:find("%c") then return end
    value = value:lower():match("^%s*(.-)%s*$"):gsub("%s+", " ")
    if value:match("^bi bi%-[a-z0-9][a-z0-9%-]*$")
        or value:match("^fa%-solid fa%-[a-z0-9][a-z0-9%-]*$")
        or value:match("^fa%-regular fa%-[a-z0-9][a-z0-9%-]*$")
        or value:match("^fa%-brands fa%-[a-z0-9][a-z0-9%-]*$") then
        return value
    end
end

local function clone(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, entry in pairs(value) do copy[key] = clone(entry) end
    return copy
end

local function normalizeColor(value)
    if type(value) ~= "string" then return nil end
    value = value:match("^%s*(.-)%s*$"):gsub("^#", "")
    if value:match("^%x%x%x$") then value = value:gsub(".", "%0%0") end
    if value:match("^%x%x%x%x%x%x$") then return "#" .. value:lower() end
end

local function validColor(value)
    return type(value) == "string" and value:match("^#%x%x%x%x%x%x$") ~= nil
end

local function normalizeLogoUrl(value)
    if type(value) ~= "string" then return nil end
    value = value:match("^%s*(.-)%s*$")
    if value == "" then return "" end
    if #value > 2048 or value:find('[%s%c<>"\\]') then return nil end
    local scheme, authority = value:match("^(https?)://([^/?#]+)")
    if not scheme or not authority or authority:find("@", 1, true) then return nil end
    return value
end

local function sanitize(input)
    input = type(input) == "table" and input or {}
    local output = clone(defaults)
    local branding = type(input.branding) == "table" and input.branding or {}
    output.branding.logoUrl = normalizeLogoUrl(branding.logoUrl) or ""
    local palette = type(input.palette) == "table" and input.palette or {}

    for key, fallback in pairs(defaults.palette) do
        if key == "surfaceOpacity" then
            output.palette[key] = math.max(0.15, math.min(1.0, tonumber(palette[key]) or fallback))
        elseif validColor(palette[key]) then
            output.palette[key] = palette[key]:lower()
        end
    end

    local layout = type(input.layout) == "table" and input.layout or {}
    for key, fallback in pairs(defaults.layout) do
        local value = tostring(layout[key] or fallback)
        output.layout[key] = allowedLayout[key][value] and value or fallback
    end

    local components = type(input.components) == "table" and input.components or {}
    local widgetColors = {
        input = { "fieldColor" },
        textui = { "keyBackground", "keyText", "iconColor" },
        skill = { "needleColor" },
    }
    for _, name in ipairs({ "context", "menu", "radial", "progress", "notify", "input", "alert", "metadata", "textui", "skill" }) do
        local source = type(components[name]) == "table" and components[name] or {}
        local result = {}
        for _, key in ipairs({ "primary", "primaryHover", "surface", "text", "textMuted", "border" }) do
            result[key] = normalizeColor(source[key])
        end
        for _, key in ipairs(widgetColors[name] or {}) do
            result[key] = normalizeColor(source[key])
        end
        local opacity = tonumber(source.surfaceOpacity)
        if opacity and opacity == opacity then result.surfaceOpacity = math.max(0.15, math.min(1, opacity)) end
        if next(result) then output.components[name] = result end
    end
    local function applyOptions(name, enums, sizes)
        local source = type(input[name]) == "table" and input[name] or {}
        local result = output[name]
        for key, choices in pairs(enums) do if choices[source[key]] then result[key] = source[key] end end
        for key, range in pairs(sizes) do
            local value = tonumber(source[key])
            if value and value == value then result[key] = math.floor(math.max(range[1], math.min(range[2], value))) end
        end
        for key, value in pairs(result) do
            if type(value) == "boolean" and type(source[key]) == "boolean" then result[key] = source[key] end
        end
    end
    applyOptions("radial", {
        model = { wheel = true, arc = true, orbit = true, classic = true },
        position = { center = true, top = true, bottom = true, left = true, right = true },
    }, { size = { 300, 720 } })
    -- Existing configurations retain the previous radial until an administrator selects a layout.
    if input.radial == nil then output.radial.model = "classic" end
    applyOptions("progress", { style = { script = true, bar = true, circle = true } },
        { width = { 240, 960 }, height = { 4, 40 }, diameter = { 70, 260 } })
    applyOptions("notifications", {}, {})
    applyOptions("menus", { context = { cards = true, compact = true }, list = { cards = true, compact = true } }, {})

    local target = type(input.target) == "table" and input.target or {}
    for key, range in pairs(studioRanges.target) do
        local value = tonumber(target[key]) or defaults.target[key]
        output.target[key] = math.max(range[1], math.min(range[2], value))
    end
    for _, key in ipairs({ "eyeIcon", "markerIcon", "markerTargetIcon" }) do
        output.target[key] = normalizeTargetIcon(target[key]) or defaults.target[key]
    end
    local markerEffect = tostring(target.markerEffect or defaults.target.markerEffect)
    output.target.markerEffect = allowedMarkerEffects[markerEffect] and markerEffect or defaults.target.markerEffect
    output.target.markerChangeOnTarget = target.markerChangeOnTarget ~= false
    output.target.wallDetection = target.wallDetection ~= false
    local colors = {
        "color", "hoverColor", "eyeColor", "background", "hoverBackground",
        "markerColor", "markerHoverColor",
    }
    for i = 1, #colors do
        local key = colors[i]
        output.target[key] = validColor(target[key]) and target[key]:lower() or defaults.target[key]
    end

    local interact = type(input.interact) == "table" and input.interact or {}
    for key, range in pairs(studioRanges.interact) do
        local value = tonumber(interact[key]) or defaults.interact[key]
        output.interact[key] = math.max(range[1], math.min(range[2], value))
    end
    local style = tostring(interact.style or defaults.interact.style)
    if style == "gold_circle" then style = "blue_circle" end
    if style == "green_obtaizen" then style = "obtaizen_ui" end
    output.interact.style = allowedInteractStyles[style] and style or defaults.interact.style
    local fontFamily = tostring(interact.fontFamily or defaults.interact.fontFamily)
    output.interact.fontFamily = allowedInteractFonts[fontFamily] and fontFamily or defaults.interact.fontFamily
    output.interact.fontBold = interact.fontBold == true
    output.interact.keyBold = interact.keyBold ~= false
    output.interact.iconBold = interact.iconBold == true
    output.interact.textOutline = interact.textOutline == true
    output.interact.iconOutline = interact.iconOutline == true
    output.interact.perspectiveEnabled = interact.perspectiveEnabled == true
    for _, key in ipairs({ "secondaryColor", "pinColor", "keyColor", "selectedColor", "unselectedColor", "textColor" }) do
        output.interact[key] = normalizeColor(interact[key]) or defaults.interact[key]
    end
    for _, part in ipairs({"key","selected","unselected"}) do
        output.interact[part.."SecondaryColor"] = normalizeColor(interact[part.."SecondaryColor"]) or output.interact.secondaryColor
        output.interact[part.."SecondaryOpacity"] = math.max(0,math.min(1,tonumber(interact[part.."SecondaryOpacity"]) or output.interact.secondaryOpacity))
    end
    for _, key in ipairs({ "cleanTextColor", "cleanHighlightColor", "cleanIconColor", "cleanKeyColor", "cleanKeyTextColor", "cleanBackgroundColor", "textOutlineColor", "iconOutlineColor" }) do
        output.interact[key] = normalizeColor(interact[key]) or defaults.interact[key]
    end
    for _, key in ipairs({ "wallDetection", "showUI", "disableOnDeath", "disableOnNuiFocus", "disableInVehicle", "disableWhenCuffed" }) do
        output.interact[key] = interact[key] ~= false
    end

    local bubble = type(input.bubble) == "table" and input.bubble or {}
    for key, range in pairs(studioRanges.bubble) do
        local value = tonumber(bubble[key]) or defaults.bubble[key]
        output.bubble[key] = math.max(range[1], math.min(range[2], value))
    end
    output.bubble.maxWidth = math.max(output.bubble.minWidth, output.bubble.maxWidth)
    for _, key in ipairs({ "background", "border", "text" }) do
        output.bubble[key] = validColor(bubble[key]) and bubble[key]:lower() or defaults.bubble[key]
    end

    return output
end

local function loadConfig()
    local decoded = PRCore.loadJsonRecovery("@pr_bridge/" .. CONFIG_PATH)
    return sanitize(decoded)
end

local function saveConfig(config)
    return PRCore.saveJsonRecovery("@pr_bridge/" .. CONFIG_PATH, config)
end

local aceApi = PRCore.load("@pr_bridge/bridge/ace/server", _ENV)
local function isAceAllowed(source, aceName)
    return aceApi.isPlayerAceAllowed(source, aceName)
end

local function isAdmin(source)
    local sourceId = tonumber(source)
    if sourceId == 0 then return true end
    if not sourceId or sourceId < 1 then return false end
    return isAceAllowed(sourceId, "forge-core.admin")
        or isAceAllowed(sourceId, "command.pr_ui_admin")
        or isAceAllowed(source, "pr_bridge.ui.admin")
        or isAceAllowed(source, "group.admin")
end

exports('CanOpenForgeBossPanel', function(source)
    return GetInvokingResource() == 'forge-boss' and type(source) == 'number' and source > 0 and isAdmin(source)
end)

local studioDefaults = sanitize(defaults)
local current = loadConfig()
local studioRevision = 0
local function publishVisualConfig()
    local record = Bridge.settings.publish("interface", current)
    -- The owning configuration service announces a committed change. The cache
    -- itself remains passive; Forge Core owns delivery to connected clients.
    TriggerEvent("pr_bridge:ui:configCommitted", record)
end
publishVisualConfig()

Bridge.callback.register("pr_bridge:ui:isAdmin", function(source)
    return isAdmin(source)
end)

local function saveFor(source, input)
    if not isAdmin(source) then return false, "no_permission" end

    if type(input) ~= "table" then return false, "invalid_config" end
    if input.branding ~= nil and (type(input.branding) ~= "table"
        or normalizeLogoUrl(input.branding.logoUrl) == nil) then return false, "invalid_logo_url" end

    if type(input) == "table" and type(input.interact) == "table" then
        for _, key in ipairs({"secondaryColor", "pinColor", "keyColor", "selectedColor", "unselectedColor", "textColor",
            "cleanTextColor", "cleanHighlightColor", "cleanIconColor", "cleanKeyColor", "cleanKeyTextColor", "cleanBackgroundColor", "textOutlineColor", "iconOutlineColor"}) do
            if input.interact[key] ~= nil and not normalizeColor(input.interact[key]) then
                return false, "Cor invalida: use um codigo como #ff7a1a."
            end
        end
    end
    if type(input.target) == "table" then
        for _, key in ipairs({ "eyeIcon", "markerIcon", "markerTargetIcon" }) do
            if input.target[key] ~= nil and not normalizeTargetIcon(input.target[key]) then return false, "invalid_target_icon" end
        end
    end
    local nextConfig = sanitize(input)
    if not saveConfig(nextConfig) then return false, "save_failed" end

    current = nextConfig
    studioRevision = studioRevision + 1
    publishVisualConfig()
    return true, current
end
Bridge.callback.register("pr_bridge:ui:saveConfig", saveFor)

Bridge.callback.register("pr_bridge:ui:resetConfig", function(source)
    if not isAdmin(source) then return false, "no_permission" end

    local nextConfig = clone(studioDefaults)
    if not saveConfig(nextConfig) then return false, "save_failed" end

    current = nextConfig
    studioRevision = studioRevision + 1
    publishVisualConfig()
    return true, current
end)

-- Keep studio requests with the resource that owns the NUI and its configuration.
local lastStudioRequest = {}
RegisterNetEvent("pr_bridge:ui:studioRequest", function(id, action, input, revision)
    local src = tonumber(source)
    if not src or src < 1 or type(id) ~= "number" or (action ~= "open" and action ~= "save") then return end
    local now = GetGameTimer()
    if (lastStudioRequest[src] or -1000) + 250 > now then
        TriggerClientEvent("pr_bridge:ui:studioResponse", src, id, { ok = false, error = "rate_limited" })
        return
    end
    lastStudioRequest[src] = now
    local result
    if not isAdmin(src) then
        result = { ok = false, error = "no_permission" }
    elseif action == "open" then
        result = { ok = true, config = current, defaults = studioDefaults, catalog = studioCatalog, revision = studioRevision }
    elseif revision ~= studioRevision then
        result = { ok = false, error = "stale_config" }
    else
        local ok, value = saveFor(src, input)
        result = ok and { ok = true, config = value, revision = studioRevision }
            or { ok = false, error = value }
    end
    TriggerClientEvent("pr_bridge:ui:studioResponse", src, id, result)
end)
AddEventHandler("playerDropped", function() lastStudioRequest[tonumber(source) or 0] = nil end)

local commandApi = PRCore.load("@pr_bridge/bridge/addCommand/server", _ENV)
commandApi.add("pr_ui_admin", {
    help = "Abre as configuracoes visuais globais do pr_bridge",
    access = "admin", ace = "command.pr_ui_admin",
    canAccess = isAdmin, suggestionAccess = isAdmin,
}, function(source)
    if not isAdmin(source) or tonumber(source) == 0 then return end
    TriggerClientEvent("pr_bridge:ui:openAdmin", source)
end)
