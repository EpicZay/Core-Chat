CSChat = CSChat or {}
CSChat.Client = {}

local L = CSChat.Utils.L
local isOpen = false
local hasCursor = false
local nuiReady = false
local templates = {}
local activeChannels = nil
local selfId = GetPlayerServerId(PlayerId())
local selfName = GetPlayerName(PlayerId()) or 'Player'
local registeredModes = {}
local pendingMessages = {}

local function setCursorState(enabled)
    hasCursor = enabled == true
    if isOpen then
        SetNuiFocus(true, hasCursor)
        -- Keep game input disabled while typing so WASD/E/F don't trigger actions
        SetNuiFocusKeepInput(false)
    end
    SendNUIMessage({
        action = 'setCursor',
        unlocked = hasCursor
    })
end

local function sendToNui(payload)
    if not nuiReady then
        pendingMessages[#pendingMessages + 1] = payload
        return
    end
    SendNUIMessage(payload)
end

local function openChat(initialText, openPanel)
    if isOpen or not nuiReady then return end
    if IsPauseMenuActive() then return end

    isOpen = true
    -- Always unlock cursor when opening directly into Settings panel
    local unlock = (openPanel == true) or (Config.UnlockMouse ~= false)
    hasCursor = unlock
    SetNuiFocus(true, hasCursor)
    SetNuiFocusKeepInput(false)

    SendNUIMessage({
        action = 'open',
        initialText = initialText or '',
        openSettings = openPanel == true,
        cursorUnlocked = hasCursor
    })
end

local function closeChat()
    if not isOpen then return end
    isOpen = false
    hasCursor = false
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
    SendNUIMessage({
        action = 'close'
    })
end

-- Keybindings via RegisterKeyMapping (0.00ms idle overhead!)
RegisterCommand('cschat_open', function()
    openChat('')
end, false)

RegisterKeyMapping('cschat_open', L('keybind_open'), 'keyboard', Config.OpenKey or 't')

if Config.CommandKey and Config.CommandKey ~= false then
    RegisterCommand('cschat_command', function()
        openChat('/')
    end, false)
    RegisterKeyMapping('cschat_command', L('keybind_command'), 'keyboard', Config.CommandKey)
end

if Config.CursorToggleKey and Config.CursorToggleKey ~= false then
    RegisterCommand('cschat_cursor', function()
        if not isOpen then return end
        setCursorState(not hasCursor)
    end, false)
    RegisterKeyMapping('cschat_cursor', L('keybind_cursor'), 'keyboard', Config.CursorToggleKey)
end

RegisterCommand('chatcursor', function()
    if not isOpen then return end
    setCursorState(not hasCursor)
end, false)

-- Hide chat cleanly if pause menu opens while chat is active
AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and isOpen then
        SetNuiFocus(false, false)
        SetNuiFocusKeepInput(false)
    end
end)

-- =============================================================================
-- NUI Callbacks
-- =============================================================================

RegisterNUICallback('ready', function(_, cb)
    nuiReady = true
    selfId = GetPlayerServerId(PlayerId())

    local prefs = CSChat.Preferences.Load()
    local history = CSChat.Preferences.LoadHistory()

    SendNUIMessage({
        action = 'init',
        config = {
            channels = Config.Channels,
            accentPresets = Config.AccentPresets,
            defaults = Config.Defaults,
            maxMessageLength = Config.AntiSpam.maxMessageLength or 260,
            enableColorCodes = Config.Compatibility.enableColorCodes,
            enableMarkdown = Config.Compatibility.enableMarkdown,
            mentionsEnabled = Config.Mentions.enabled,
            mentionMax = Config.Mentions.autocompleteMax or 8,
            unlockMouse = Config.UnlockMouse ~= false,
            cursorToggleKey = Config.CursorToggleKey or false,
            framework = CSChat.ClientBridge.GetFramework(),
            version = CSChat.Version
        },
        preferences = prefs,
        history = history,
        selfId = selfId,
        selfName = selfName
    })

    -- Flush anything queued before NUI finished booting
    if #pendingMessages > 0 then
        for i = 1, #pendingMessages do
            SendNUIMessage(pendingMessages[i])
        end
        pendingMessages = {}
    end

    TriggerServerEvent(CSChat.Events.RequestInit)
    cb({ ok = true })
end)

RegisterNUICallback('submit', function(data, cb)
    closeChat()

    local message = data and data.message
    local mode = (data and data.mode) or 'proximity'
    local channelId = (data and data.channel) or 'all'

    if type(message) ~= 'string' then
        cb({ ok = false })
        return
    end

    message = CSChat.Utils.Trim(message)
    if message == '' then
        cb({ ok = false })
        return
    end

    -- Slash command execution
    if message:sub(1, 1) == '/' then
        local cmd = message:sub(2)
        if cmd ~= '' then
            ExecuteCommand(cmd)
        end
        cb({ ok = true, command = true })
        return
    end

    -- Check custom registered mode callbacks (exports.chat:registerMode)
    if registeredModes[mode] and registeredModes[mode].seObject then
        -- Still route through server safely
    end

    TriggerServerEvent(CSChat.Events.SendMessage, mode, message, channelId)
    cb({ ok = true })
end)

RegisterNUICallback('close', function(_, cb)
    closeChat()
    cb({ ok = true })
end)

RegisterNUICallback('toggleCursor', function(data, cb)
    if isOpen then
        local nextState = (data and type(data.unlocked) == 'boolean') and data.unlocked or (not hasCursor)
        setCursorState(nextState)
    end
    cb({ ok = true, unlocked = hasCursor })
end)

RegisterNUICallback('savePreferences', function(data, cb)
    local saved = CSChat.Preferences.Save(data and data.preferences)
    cb({ ok = true, preferences = saved })
end)

RegisterNUICallback('resetPreferences', function(_, cb)
    local reset = CSChat.Preferences.Reset()
    cb({ ok = true, preferences = reset })
end)

RegisterNUICallback('saveHistory', function(data, cb)
    if data and type(data.history) == 'table' then
        CSChat.Preferences.SaveHistory(data.history)
    end
    cb({ ok = true })
end)

-- =============================================================================
-- Server -> Client Events
-- =============================================================================

RegisterNetEvent(CSChat.Events.ReceiveMessage, function(payload)
    if type(payload) ~= 'table' then return end
    sendToNui({
        action = 'addMessage',
        message = payload
    })
end)

RegisterNetEvent(CSChat.Events.SyncPermissions, function(data)
    if type(data) ~= 'table' then return end
    activeChannels = data.allowedChannels
    selfId = data.selfId or selfId
    selfName = data.selfName or selfName
    sendToNui({
        action = 'setPermissions',
        allowedChannels = data.allowedChannels,
        role = data.role,
        selfId = selfId,
        selfName = selfName
    })
end)

RegisterNetEvent(CSChat.Events.SyncCommands, function(commands)
    CSChat.Suggestions.SetServerList(commands)
end)

RegisterNetEvent(CSChat.Events.SyncPlayers, function(players)
    CSChat.Suggestions.SetPlayers(players)
end)

RegisterNetEvent(CSChat.Events.ClientClear, function()
    sendToNui({ action = 'clear' })
    sendToNui({
        action = 'addMessage',
        message = {
            id = 'sys_clear_' .. tostring(GetGameTimer()),
            channel = 'all',
            type = 'system',
            variant = 'info',
            tag = L('system_name'),
            message = L('info_chat_cleared'),
            timestamp = ''
        }
    })
end)

RegisterNetEvent(CSChat.Events.ClearAll, function(actor)
    sendToNui({ action = 'clear' })
    sendToNui({
        action = 'addMessage',
        message = {
            id = 'sys_clearall_' .. tostring(GetGameTimer()),
            channel = 'all',
            type = 'system',
            variant = 'warning',
            tag = L('system_name'),
            message = L('info_chat_cleared_all', tostring(actor or 'Staff')),
            timestamp = ''
        }
    })
end)

RegisterNetEvent(CSChat.Events.OpenSettings, function()
    openChat('', true)
end)

-- =============================================================================
-- Default FiveM `chat` Resource Compatibility Layer
-- =============================================================================

local function handleCompatMessage(msg)
    if type(msg) == 'string' then
        msg = { args = { msg } }
    end
    if type(msg) ~= 'table' then return end

    local args = type(msg.args) == 'table' and msg.args or {}
    local authorName = nil
    local body = ''

    if msg.templateId and templates[msg.templateId] then
        -- Pass template string safely to NUI for escaped {0}/{1} interpolation
        sendToNui({
            action = 'addCompatMessage',
            data = {
                template = templates[msg.templateId],
                args = args,
                color = msg.color,
                multiline = msg.multiline,
                channel = msg.channel or 'all'
            }
        })
        return
    elseif msg.template then
        sendToNui({
            action = 'addCompatMessage',
            data = {
                template = tostring(msg.template),
                args = args,
                color = msg.color,
                multiline = msg.multiline,
                channel = msg.channel or 'all'
            }
        })
        return
    end

    if #args >= 2 then
        authorName = tostring(args[1])
        body = tostring(args[2])
    elseif #args == 1 then
        body = tostring(args[1])
    elseif type(msg.message) == 'string' then
        body = msg.message
    end

    if body == '' and not authorName then return end

    local accent = nil
    if type(msg.color) == 'table' and #msg.color >= 3 then
        accent = ('rgb(%d, %d, %d)'):format(
            math.max(0, math.min(255, math.floor(tonumber(msg.color[1]) or 255))),
            math.max(0, math.min(255, math.floor(tonumber(msg.color[2]) or 255))),
            math.max(0, math.min(255, math.floor(tonumber(msg.color[3]) or 255)))
        )
    end

    sendToNui({
        action = 'addMessage',
        message = {
            id = 'compat_' .. tostring(GetGameTimer()) .. '_' .. tostring(math.random(100, 999)),
            channel = msg.channel or 'all',
            type = authorName and 'compat' or 'system',
            variant = 'info',
            author = authorName and { name = authorName, color = accent } or nil,
            color = accent,
            message = body,
            multiline = msg.multiline == true
        }
    })
end

RegisterNetEvent(CSChat.Events.AddMessage, handleCompatMessage)

RegisterNetEvent(CSChat.Events.AddTemplate, function(id, html)
    if type(id) == 'string' and type(html) == 'string' then
        templates[id] = html
    end
end)

RegisterNetEvent(CSChat.Events.AddSuggestion, function(name, help, params)
    CSChat.Suggestions.Add(name, help, params)
end)

RegisterNetEvent(CSChat.Events.AddSuggestions, function(suggestions)
    CSChat.Suggestions.AddMany(suggestions)
end)

RegisterNetEvent(CSChat.Events.RemoveSuggestion, function(name)
    CSChat.Suggestions.Remove(name)
end)

RegisterNetEvent(CSChat.Events.Clear, function()
    sendToNui({ action = 'clear' })
end)

RegisterNetEvent(CSChat.Events.AddMode, function(mode)
    if type(mode) == 'table' and mode.name then
        registeredModes[mode.name] = mode
        sendToNui({ action = 'addMode', mode = mode })
    end
end)

RegisterNetEvent(CSChat.Events.RemoveMode, function(name)
    if type(name) == 'string' then
        registeredModes[name] = nil
        sendToNui({ action = 'removeMode', name = name })
    end
end)

-- Client Exports
exports('addMessage', handleCompatMessage)
exports('addSuggestion', function(name, help, params)
    CSChat.Suggestions.Add(name, help, params)
end)
exports('removeSuggestion', function(name)
    CSChat.Suggestions.Remove(name)
end)
exports('open', function(initialText) openChat(initialText) end)
exports('close', closeChat)
exports('isOpen', function() return isOpen end)
exports('clear', function() sendToNui({ action = 'clear' }) end)
