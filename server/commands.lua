CSChat = CSChat or {}
CSChat.Commands = {}

local L = CSChat.Utils.L

--- Built-in command suggestions list pushed to clients on init
CSChat.Commands.BuiltInSuggestions = {}

local function registerBuiltIn(cfgKey, suggestion, handler)
    local cfg = Config.Commands and Config.Commands[cfgKey]
    if not cfg or cfg.enabled == false then return end

    local primary = cfg.name
    if not primary or primary == '' then return end

    local names = { primary }
    if type(cfg.aliases) == 'table' then
        for i = 1, #cfg.aliases do
            local alias = cfg.aliases[i]
            if alias and alias ~= '' and alias ~= primary then
                names[#names + 1] = alias
            end
        end
    end

    for i = 1, #names do
        local cmdName = names[i]
        RegisterCommand(cmdName, function(source, args, rawCommand)
            handler(source, args, rawCommand, cfg)
        end, false)

        CSChat.Commands.BuiltInSuggestions[#CSChat.Commands.BuiltInSuggestions + 1] = {
            name = '/' .. cmdName,
            help = suggestion.help or '',
            params = suggestion.params or {},
            permission = cfg.permission or nil,
            category = suggestion.category or 'chat',
            isAlias = (i > 1),
            aliasOf = (i > 1) and ('/' .. primary) or nil
        }
    end
end

local function argsToText(args, startIndex)
    startIndex = startIndex or 1
    if not args or #args < startIndex then return '' end
    return CSChat.Utils.Trim(table.concat(args, ' ', startIndex))
end

local function sendError(src, key, ...)
    if src == 0 then
        print('[cs-chat] ' .. L(key, ...))
        return
    end
    CSChat.Main.SendSystem(src, L(key, ...), 'error', 'all')
end

local function checkPermAndCooldown(src, cmdKey, cfg)
    if cfg.permission and not CSChat.Permissions.Has(src, cfg.permission) then
        sendError(src, 'err_no_permission')
        return false
    end
    local bypass = CSChat.Permissions.Has(src, Config.AntiSpam.bypassPermission)
    if cfg.cooldownMs and not CSChat.AntiSpam.CheckCommandCooldown(src, cmdKey, cfg.cooldownMs, bypass) then
        sendError(src, 'err_spam_rate')
        return false
    end
    return true
end

function CSChat.Commands.RegisterAll()
    CSChat.Commands.BuiltInSuggestions = {}

    -- /ooc
    registerBuiltIn('ooc', {
        help = L('cmd_ooc_desc'),
        params = { { name = L('cmd_ooc_arg'), help = 'Text to share out-of-character' } },
        category = 'ooc'
    }, function(src, args, _, cfg)
        if not checkPermAndCooldown(src, 'ooc', cfg) then return end
        local text = argsToText(args, 1)
        if src == 0 then
            CSChat.Main.SendAnnouncement(text)
            return
        end
        local mode = Config.Proximity.allowGlobalOOC and 'ooc' or 'looc'
        CSChat.Main.HandlePlayerMessage(src, mode, text)
    end)

    -- /looc
    registerBuiltIn('looc', {
        help = L('cmd_looc_desc'),
        params = { { name = L('cmd_looc_arg'), help = 'Local out-of-character text' } },
        category = 'ooc'
    }, function(src, args, _, cfg)
        if src == 0 then return end
        if not checkPermAndCooldown(src, 'looc', cfg) then return end
        CSChat.Main.HandlePlayerMessage(src, 'looc', argsToText(args, 1))
    end)

    -- /me
    registerBuiltIn('me', {
        help = L('cmd_me_desc'),
        params = { { name = L('cmd_me_arg'), help = 'Action performed by your character' } },
        category = 'rp'
    }, function(src, args, _, cfg)
        if src == 0 then return end
        if not checkPermAndCooldown(src, 'me', cfg) then return end
        CSChat.Main.HandlePlayerMessage(src, 'me', argsToText(args, 1))
    end)

    -- /do
    registerBuiltIn('do', {
        help = L('cmd_do_desc'),
        params = { { name = L('cmd_do_arg'), help = 'Scene detail or character state' } },
        category = 'rp'
    }, function(src, args, _, cfg)
        if src == 0 then return end
        if not checkPermAndCooldown(src, 'do', cfg) then return end
        CSChat.Main.HandlePlayerMessage(src, 'do', argsToText(args, 1))
    end)

    -- /pm
    registerBuiltIn('pm', {
        help = L('cmd_pm_desc'),
        params = {
            { name = L('cmd_pm_arg_id'), help = 'Target player server ID' },
            { name = L('cmd_pm_arg_msg'), help = 'Private message content' }
        },
        category = 'pm'
    }, function(src, args, _, cfg)
        if src == 0 then return end
        if not checkPermAndCooldown(src, 'pm', cfg) then return end
        local targetId = tonumber(args[1])
        local text = argsToText(args, 2)
        if not targetId or text == '' then
            sendError(src, 'err_usage_pm')
            return
        end
        CSChat.Main.SendPrivateMessage(src, targetId, text)
    end)

    -- /r (reply to last PM)
    registerBuiltIn('reply', {
        help = L('cmd_reply_desc'),
        params = { { name = L('cmd_reply_arg'), help = 'Reply message content' } },
        category = 'pm'
    }, function(src, args, _, cfg)
        if src == 0 then return end
        if not checkPermAndCooldown(src, 'reply', cfg) then return end
        local targetId = CSChat.Main.GetLastPMTarget(src)
        if not targetId then
            sendError(src, 'err_no_reply')
            return
        end
        local text = argsToText(args, 1)
        if text == '' then
            sendError(src, 'err_empty_message')
            return
        end
        CSChat.Main.SendPrivateMessage(src, targetId, text)
    end)

    -- /sc (staff chat)
    registerBuiltIn('staff', {
        help = L('cmd_sc_desc'),
        params = { { name = L('cmd_sc_arg'), help = 'Message for online staff members' } },
        category = 'staff'
    }, function(src, args, _, cfg)
        if not checkPermAndCooldown(src, 'staff', cfg) then return end
        local text = argsToText(args, 1)
        if src == 0 then
            CSChat.Main.SendConsoleStaffMessage(text)
            return
        end
        CSChat.Main.HandlePlayerMessage(src, 'staff', text)
    end)

    -- /announce
    registerBuiltIn('announce', {
        help = L('cmd_announce_desc'),
        params = { { name = L('cmd_announce_arg'), help = 'Server-wide announcement text' } },
        category = 'staff'
    }, function(src, args, _, cfg)
        if not checkPermAndCooldown(src, 'announce', cfg) then return end
        local text = argsToText(args, 1)
        if text == '' then
            sendError(src, 'err_empty_message')
            return
        end
        CSChat.Main.SendAnnouncement(text, src)
    end)

    -- /clear (personal)
    registerBuiltIn('clear', {
        help = L('cmd_clear_desc'),
        params = {},
        category = 'utility'
    }, function(src)
        if src == 0 then return end
        TriggerClientEvent(CSChat.Events.ClientClear, src)
    end)

    -- /clearall (staff)
    registerBuiltIn('clearall', {
        help = L('cmd_clearall_desc'),
        params = {},
        category = 'staff'
    }, function(src, _, _, cfg)
        if not checkPermAndCooldown(src, 'clearall', cfg) then return end
        local actor = (src == 0) and 'Console' or CSChat.Bridge.GetDisplayName(src)
        TriggerClientEvent(CSChat.Events.ClearAll, -1, actor)
    end)

    -- /chat (open settings panel)
    registerBuiltIn('chatsettings', {
        help = L('cmd_chat_desc'),
        params = {},
        category = 'utility'
    }, function(src)
        if src == 0 then return end
        TriggerClientEvent(CSChat.Events.OpenSettings, src)
    end)
end

--- Collect visible server-registered commands for autocomplete
function CSChat.Commands.GetFilteredSuggestionsForPlayer(src)
    local out = {}
    local seen = {}

    -- Built-in suggestions first (filtered by player permission)
    for i = 1, #CSChat.Commands.BuiltInSuggestions do
        local s = CSChat.Commands.BuiltInSuggestions[i]
        if not s.permission or CSChat.Permissions.Has(src, s.permission) then
            out[#out + 1] = {
                name = s.name,
                help = s.help,
                params = s.params,
                category = s.category,
                isAlias = s.isAlias,
                aliasOf = s.aliasOf
            }
            seen[s.name:lower()] = true
        end
    end

    -- Auto-discover other registered commands (optional)
    if Config.Compatibility.syncServerCommands and GetRegisteredCommands then
        local registered = GetRegisteredCommands() or {}
        local ignorePrefixes = Config.Compatibility.ignoreCommandPrefixes or {}

        for i = 1, #registered do
            local cmd = registered[i]
            local name = cmd and cmd.name
            if type(name) == 'string' and name ~= '' then
                local full = '/' .. name
                local lower = full:lower()
                local skip = seen[lower] == true

                if not skip then
                    for p = 1, #ignorePrefixes do
                        if name:sub(1, #ignorePrefixes[p]) == ignorePrefixes[p] then
                            skip = true
                            break
                        end
                    end
                end

                if not skip and cmd.restricted then
                    if not IsPlayerAceAllowed(src, ('command.%s'):format(name)) then
                        skip = true
                    end
                end

                if not skip then
                    out[#out + 1] = {
                        name = full,
                        help = '',
                        params = {},
                        category = 'server'
                    }
                    seen[lower] = true
                end
            end
        end
    end

    return out
end
