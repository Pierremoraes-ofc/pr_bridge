---UI nativa: RegisterContext â†’ Renderer â†’ NUI host â†’ Vue

local BRIDGE = "pr_bridge"
local resourceName = GetCurrentResourceName()
local Renderer = PRCore.load("@pr_bridge/interface/client/renderer", _ENV)
local Context = PRCore.load("@pr_bridge/interface/client/modules/context", _ENV)(Renderer)
local Alert = PRCore.load("@pr_bridge/interface/client/modules/alert", _ENV)(Renderer)
local Input = PRCore.load("@pr_bridge/interface/client/modules/input", _ENV)(Renderer)
local Notify = PRCore.load("@pr_bridge/interface/client/modules/notify", _ENV)(Renderer)
local Bubble = PRCore.load("@pr_bridge/interface/client/modules/bubble", _ENV)()
local TextUI = PRCore.load("@pr_bridge/interface/client/modules/textui", _ENV)(Renderer)
local Radial = PRCore.load("@pr_bridge/interface/client/modules/radial", _ENV)(Renderer)
local Menu = PRCore.load("@pr_bridge/interface/client/modules/menu", _ENV)(Renderer)

local UI = {
    renderer = Renderer,
    modules = {
        context = Context,
        alert = Alert,
        input = Input,
        notify = Notify,
        bubble = Bubble,
        textui = TextUI,
        radial = Radial,
        menu = Menu,
    },

    RegisterContext = Context.RegisterContext,
    registerContext = Context.registerContext,
    ShowContext = Context.ShowContext,
    showContext = Context.showContext,
    HideContext = Context.HideContext,
    hideContext = Context.hideContext,
    GetOpenContextMenu = Context.GetOpenContextMenu,
    getOpenContextMenu = Context.getOpenContextMenu,

    AlertDialog = Alert.AlertDialog,
    alertDialog = Alert.AlertDialog,
    InputDialog = Input.InputDialog,
    inputDialog = Input.InputDialog,
    closeInputDialog = Input.CloseInputDialog,
    closeAlertDialog = Alert.CloseAlertDialog,
    Notify = Notify.Notify,
    notify = Notify.Notify,
    defaultNotify = function(data)
        data.type = data.status == "inform" and "info" or data.status
        return Notify.Notify(data)
    end,
    NotifyBubble = Bubble.NotifyBubble,
    notifyBubble = Bubble.NotifyBubble,
    HideNotifyBubble = Bubble.HideNotifyBubble,
    hideNotifyBubble = Bubble.HideNotifyBubble,
    ShowTextUI = TextUI.ShowTextUI,
    showTextUI = TextUI.ShowTextUI,
    HideTextUI = TextUI.HideTextUI,
    hideTextUI = TextUI.HideTextUI,
    IsTextUIOpen = TextUI.IsTextUIOpen,
    isTextUIOpen = TextUI.IsTextUIOpen,
    AddRadialItem = Radial.AddRadialItem, addRadialItem = Radial.AddRadialItem,
    RemoveRadialItem = Radial.RemoveRadialItem, removeRadialItem = Radial.RemoveRadialItem,
    ClearRadialItems = Radial.ClearRadialItems, clearRadialItems = Radial.ClearRadialItems,
    RegisterRadial = Radial.RegisterRadial, registerRadial = Radial.RegisterRadial,
    HideRadial = Radial.HideRadial, hideRadial = Radial.HideRadial,
    DisableRadial = Radial.DisableRadial, disableRadial = Radial.DisableRadial,
    GetCurrentRadialId = Radial.GetCurrentRadialId, getCurrentRadialId = Radial.GetCurrentRadialId,
}

local function clone(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, entry in pairs(value) do copy[key] = clone(entry) end
    return copy
end

local function getGlobalConfig()
    return clone(Bridge.settings.get("interface", {}))
end

function UI.GetVisualConfig()
    return getGlobalConfig()
end

UI.getVisualConfig = UI.GetVisualConfig

-- The native list renderer preserves the full list-menu contract.
UI.RegisterMenu = Menu.registerMenu
UI.registerMenu = Menu.registerMenu
UI.ShowMenu = function(...)
    if Context.GetOpenContextMenu() then Context.HideContext(false) end
    return Menu.showMenu(...)
end
UI.showMenu = UI.ShowMenu
UI.ShowContext = function(...)
    Menu.hideMenu(false)
    return Context.ShowContext(...)
end
UI.showContext = UI.ShowContext
UI.HideMenu = Menu.hideMenu
UI.hideMenu = Menu.hideMenu
UI.GetOpenMenu = Menu.getOpenMenu
UI.getOpenMenu = Menu.getOpenMenu
UI.SetMenuOptions = Menu.setMenuOptions
UI.setMenuOptions = Menu.setMenuOptions

function UI.OpenVisualAdminMenu(parentMenu)
    TriggerEvent("pr_bridge:ui:studioOpen", resourceName, parentMenu)
end

AddEventHandler("pr_bridge:ui:studioHandoff", function(owner)
    if owner == resourceName and Context.GetOpenContextMenu() then Context.HideContext(false) end
end)

UI.openVisualAdminMenu = UI.OpenVisualAdminMenu

AddEventHandler("pr_bridge:ui:context:select", function(owner, id, index)
    if owner ~= resourceName then return end
    Context.HandleSelect(id, index)
end)

AddEventHandler("pr_bridge:ui:context:hover", function(owner, id, index, entered)
    if owner ~= resourceName then return end
    Context.HandleHover(id, index, entered)
end)

AddEventHandler("pr_bridge:ui:context:close", function(owner)
    if owner ~= resourceName then return end
    Context.HandleClose()
end)

AddEventHandler("pr_bridge:ui:context:back", function(owner)
    if owner ~= resourceName then return end
    Context.HandleBack()
end)

-- Context registries live in each consumer resource. This event lets a child
-- context return to a parent registered by another resource without sharing
-- callbacks or mutable registry tables between resources.
AddEventHandler("pr_bridge:ui:context:openExternal", function(owner, id)
    if owner ~= resourceName or type(id) ~= "string" or id == "" then return end
    Context.ShowContext(id)
end)

AddEventHandler("pr_bridge:ui:alert:result", function(owner, result)
    if owner ~= resourceName then return end
    Alert.HandleResult(result)
end)

AddEventHandler("pr_bridge:ui:alert:close", function(owner)
    if owner ~= resourceName then return end
    Alert.HandleClose()
end)

AddEventHandler("pr_bridge:ui:input:submit", function(owner, values)
    if owner ~= resourceName then return end
    Input.HandleSubmit(values)
end)

AddEventHandler("pr_bridge:ui:input:close", function(owner)
    if owner ~= resourceName then return end
    Input.HandleClose()
end)

AddEventHandler("pr_bridge:ui:menu:event", function(owner, action, data)
    if owner == resourceName then Menu.Handle(action, data) end
end)

if resourceName == BRIDGE then
    RegisterNetEvent("pr_bridge:ui:openAdmin", function()
        if source == 65535 then UI.OpenVisualAdminMenu() end
    end)

    Bridge.addCommand("pr_context_test", {
        help = "Abre o menu de teste da interface nativa do pr_bridge",
    }, function()
        Bridge.debug.info("[pr_interface] Comando /pr_context_test executado via Bridge.addCommand.")

        UI.RegisterContext({
            {
                id = "pr_context_test_main",
                title = "pr_bridge Interface",
                options = {
                    {
                        title = "Interface global",
                        description = "Paleta, opacidade e posicoes dos componentes.",
                        icon = "palette-fill",
                        onSelect = function()
                            UI.OpenVisualAdminMenu("pr_context_test_main")
                        end,
                    },
                    {
                        title = "NotificaÃ§Ã£o",
                        description = "Dispara Notify nativo",
                        icon = "bell",
                        onSelect = function()
                            UI.Notify({
                                title = "pr_bridge",
                                description = "Notify da interface nativa",
                                type = "success",
                            })
                        end,
                    },
                    {
                        title = "Alert Dialog",
                        description = "Abre um alerta",
                        icon = "circle-info",
                        onSelect = function()
                            CreateThread(function()
                                local result = UI.AlertDialog({
                                    header = "Confirmar",
                                    content = "Interface nativa funcionando?",
                                    centered = true,
                                    cancel = true,
                                })
                                UI.Notify({
                                    title = "Alert",
                                    description = "Resultado: " .. tostring(result),
                                    type = "info",
                                })
                            end)
                        end,
                    },
                    {
                        title = "Input Dialog",
                        description = "Abre um formulÃ¡rio",
                        icon = "keyboard",
                        onSelect = function()
                            CreateThread(function()
                                local values = UI.InputDialog("Todos os tipos de campo", {
                                    {
                                        type = "input",
                                        label = "Texto",
                                        description = "Input simples com limite de caracteres.",
                                        placeholder = "Digite um texto...",
                                        icon = "type",
                                        required = true,
                                        minLength = 3,
                                        maxLength = 40,
                                    },
                                    {
                                        type = "input",
                                        label = "Senha",
                                        placeholder = "Digite uma senha...",
                                        password = true,
                                        icon = "key-fill",
                                    },
                                    {
                                        type = "number",
                                        label = "Numero decimal",
                                        description = "Aceita valores fracionados como 0.8 e 0.9.",
                                        default = 0.9,
                                        min = 0.0,
                                        max = 10.0,
                                        precision = 2,
                                        step = 0.1,
                                    },
                                    {
                                        type = "checkbox",
                                        label = "Checkbox",
                                        checked = true,
                                    },
                                    {
                                        type = "select",
                                        label = "Dropdown",
                                        description = "Selecao simples com opcao de limpar.",
                                        placeholder = "Selecione uma opcao",
                                        default = "option_2",
                                        clearable = true,
                                        searchable = true,
                                        options = {
                                            { value = "option_1", label = "Opcao 1" },
                                            { value = "option_2", label = "Opcao 2" },
                                            { value = "option_3", label = "Opcao 3" },
                                        },
                                    },
                                    {
                                        type = "multi-select",
                                        label = "Selecao multipla",
                                        description = "Permite selecionar no maximo duas opcoes.",
                                        default = { "alpha" },
                                        maxSelectedValues = 2,
                                        options = {
                                            { value = "alpha", label = "Alpha" },
                                            { value = "bravo", label = "Bravo" },
                                            { value = "charlie", label = "Charlie" },
                                        },
                                    },
                                    {
                                        type = "slider",
                                        label = "Slider",
                                        default = 35,
                                        min = 0,
                                        max = 100,
                                        step = 5,
                                    },
                                    {
                                        type = "color",
                                        label = "Seletor de cor",
                                        description = "Cor no formato hexadecimal.",
                                        default = "#ff7a1a",
                                        format = "hex",
                                    },
                                    {
                                        type = "date",
                                        label = "Data",
                                        default = true,
                                        format = "DD/MM/YYYY",
                                        returnString = true,
                                        clearable = true,
                                    },
                                    {
                                        type = "date-range",
                                        label = "Intervalo de datas",
                                        default = { "2026-07-19", "2026-07-26" },
                                        format = "DD/MM/YYYY",
                                        returnString = true,
                                    },
                                    {
                                        type = "time",
                                        label = "Horario",
                                        default = "14:30",
                                        format = "24",
                                        clearable = true,
                                    },
                                    {
                                        type = "textarea",
                                        label = "Texto longo",
                                        description = "Textarea com limite e redimensionamento.",
                                        placeholder = "Escreva uma observacao...",
                                        autosize = true,
                                        minLength = 5,
                                        maxLength = 240,
                                    },
                                    {
                                        type = "input",
                                        label = "Campo desativado",
                                        default = "Somente leitura visual",
                                        disabled = true,
                                    },
                                }, {
                                    allowCancel = true,
                                    size = "md",
                                })
                                UI.Notify({
                                    title = "Input",
                                    description = values and ("Campos retornados: " .. tostring(#values)) or "Cancelado",
                                    type = values and "success" or "error",
                                })
                            end)
                        end,
                    },
                    {
                        title = "Submenu",
                        description = "Stack de contexts",
                        icon = "folder",
                        menu = "pr_context_test_sub",
                    },
                    {
                        title = "TextUI",
                        description = "Mostra TextUI por 3s",
                        icon = "hand",
                        onSelect = function()
                            UI.ShowTextUI("[E] Interagir", { position = "right-center", icon = "hand" })
                            SetTimeout(3000, function()
                                UI.HideTextUI()
                            end)
                        end,
                    },
                },
            },
            {
                id = "pr_context_test_sub",
                title = "Submenu",
                menu = "pr_context_test_main",
                options = {
                    {
                        title = "Item do submenu",
                        description = "Fecha ao selecionar",
                        icon = "check",
                        onSelect = function()
                            UI.Notify({ title = "Submenu", description = "Item selecionado", type = "info" })
                        end,
                    },
                },
            },
        })
        UI.ShowContext("pr_context_test_main")
    end)
end

return UI
