CSChat = CSChat or {}
CSChat.Main = {}

local L = CSChat.Utils.L
local lastPM = {}          -- [src] = lastPartnerSrc
local messageHooks = {}    -- Registered via exports.chat:registerMessageHook
local hookCounter = 0
local msgSeq = 0
local registeredModes = {}
local lastPlayerHash = ''

local function nextId()
    msgSeq = msgSeq + 1
    return ('m%d_%d'):format(os.time(), msgSeq)
end

local function timestamp()
    return os.date('%H:%M')
end

--- Optional console / Discord webhook logger
function CSChat.Main.Log(channel, text)
    if Config.Logging.console then
        print(('[cs-chat:%s] %s'):format(channel, text))
    end
    local webhook = Config.Logging.webhook
    if webhook and webhook ~= '' and Config.Logging.logChannels and Config.Logging.logChannels[channel] then
        local payload = json.encode({
            username = 'Core Solutions Chat',
            embeds = {
                {
                    title = ('Chat Log • %s'):format(channel:upper()),
                    description = text:sub(1, 2000),
                    color = 5999599,
                    footer = { text = os.date('%Y-%m-%d %H:%M:%S') }
                }
            }
        })
        PerformHttpRequest(webhook, function() end, 'POST', payload, { ['Content-Type'] = 'application/json' })
    end
end

--- Build a compact player list snapshot for @mentions autocomplete
local function buildPlayersSnapshot()
    local list = {}
    local players = GetPlayers()
    for i = 1, #players do
        local pid = tonumber(players[i])
        if pid then
            local name = CSChat.Bridge.GetDisplayName(pid)
            local role = CSChat.Permissions.GetRoleBadge(pid)
            list[#list + 1] = {
                id = pid,
                name = name,
                role = role and role.label or nil,
                roleColor = role and role.color or nil
            }
        end
    end
    table.sort(list, function(a, b) return a.id < b.id end)
    return list
end

local function computePlayersHash(list)
    local parts = {}
    for i = 1, #list do
        parts[i] = ('%d:%s:%s'):format(list[i].id, list[i].name or '', list[i].role or '')
    end
    return table.concat(parts, '|')
end

local function broadcastPlayersIfChanged(force)
    if not Config.Mentions.enabled then return end
    local list = buildPlayersSnapshot()
    local hash = computePlayersHash(list)
    if force or hash ~= lastPlayerHash then
        lastPlayerHash = hash
        TriggerClientEvent(CSChat.Events.SyncPlayers, -1, list)
    end
end

--- Find mentioned player server IDs in a message (@id or @name)
local function extractMentions(message, senderSrc)
    if not Config.Mentions.enabled then return {} end

    local players = GetPlayers()
    local byId = {}
    local byName = {}

    for i = 1, #players do
        local pid = tonumber(players[i])
        if pid then
            byId[pid] = true
            local name = CSChat.Bridge.GetDisplayName(pid)
            if name and name ~= '' then
                local lower = name:lower()
                local first = lower:match('^(%S+)')
                byName[lower:gsub('%s+', '')] = pid
                if first and #first >= 2 and not byName[first] then
                    byName[first] = pid
                end
            end
        end
    end

    local found = {}
    local added = {}
    local maxCount = Config.Mentions.maxPerMessage or 3

    for token in message:gmatch('@([%w_%-]+)') do
        if #found >= maxCount then break end
        local num = tonumber(token)
        local target = nil
        if num and byId[num] then
            target = num
        else
            target = byName[token:lower()]
        end
        if target and not added[target] and target ~= senderSrc then
            added[target] = true
            found[#found + 1] = target
        end
    end

    return found
end

--- Build standardized author metadata payload
local function buildAuthorMeta(src)
    return {
        id = src,
        name = CSChat.Bridge.GetDisplayName(src),
        role = CSChat.Permissions.GetRoleBadge(src),
        job = CSChat.Bridge.GetJobBadge(src)
    }
end

--- Send a system notice to one player (-1 for all)
function CSChat.Main.SendSystem(target, text, variant, channel)
    local payload = {
        id = nextId(),
        channel = channel or 'all',
        type = 'system',
        variant = variant or 'info', -- 'info' | 'success' | 'warning' | 'error'
        tag = L('system_name'),
        message = text,
        timestamp = timestamp()
    }
    TriggerClientEvent(CSChat.Events.ReceiveMessage, target, payload)
end

--- Server-wide announcement
function CSChat.Main.SendAnnouncement(text, actorSrc)
    local clean, errKey, errArg = CSChat.Sanitizer.Clean(text)
    if not clean then
        if actorSrc and actorSrc > 0 then
            CSChat.Main.SendSystem(actorSrc, L(errKey, errArg), 'error', 'all')
        end
        return
    end

    local author = (actorSrc and actorSrc > 0) and CSChat.Bridge.GetDisplayName(actorSrc) or 'Server'
    local payload = {
        id = nextId(),
        channel = 'all',
        type = 'announce',
        tag = L('announce_name'),
        author = { name = author, id = actorSrc or 0 },
        message = clean,
        timestamp = timestamp(),
        sound = 'announce'
    }
    TriggerClientEvent(CSChat.Events.ReceiveMessage, -1, payload)
    CSChat.Main.Log('announce', ('[%s] %s'):format(author, clean))
end

--- Staff message triggered from server console
function CSChat.Main.SendConsoleStaffMessage(text)
    local clean = CSChat.Sanitizer.Clean(text)
    if not clean then return end
    local payload = {
        id = nextId(),
        channel = 'staff',
        type = 'staff',
        tag = L('staff_tag'),
        author = { name = 'CONSOLE', id = 0 },
        message = clean,
        timestamp = timestamp(),
        sound = 'staff'
    }
    local players = GetPlayers()
    for i = 1, #players do
        local pid = tonumber(players[i])
        if pid and CSChat.Permissions.Has(pid, 'staff') then
            TriggerClientEvent(CSChat.Events.ReceiveMessage, pid, payload)
        end
    end
end

function CSChat.Main.GetLastPMTarget(src)
    local partner = lastPM[src]
    if partner and GetPlayerName(partner) then
        return partner
    end
    return nil
end

--- Send a private message between two players
function CSChat.Main.SendPrivateMessage(src, targetId, rawText)
    if not GetPlayerName(targetId) then
        CSChat.Main.SendSystem(src, L('err_invalid_target', tostring(targetId)), 'error', 'pm')
        return
    end
    if src == targetId then
        CSChat.Main.SendSystem(src, L('err_pm_self'), 'error', 'pm')
        return
    end

    local bypass = CSChat.Permissions.Has(src, Config.AntiSpam.bypassPermission)
    local allowed, errKey, errArg = CSChat.AntiSpam.Check(src, rawText, bypass)
    if not allowed then
        CSChat.Main.SendSystem(src, L(errKey, errArg), 'warning', 'pm')
        return
    end

    local clean, sErr, sArg = CSChat.Sanitizer.Clean(rawText)
    if not clean then
        CSChat.Main.SendSystem(src, L(sErr, sArg), 'error', 'pm')
        return
    end

    lastPM[src] = targetId
    lastPM[targetId] = src

    local senderMeta = buildAuthorMeta(src)
    local targetMeta = buildAuthorMeta(targetId)
    local time = timestamp()
    local baseId = nextId()

    -- To sender
    TriggerClientEvent(CSChat.Events.ReceiveMessage, src, {
        id = baseId .. '_out',
        channel = 'pm',
        type = 'pm',
        direction = 'out',
        tag = L('pm_out'),
        author = targetMeta,
        message = clean,
        timestamp = time
    })

    -- To recipient
    TriggerClientEvent(CSChat.Events.ReceiveMessage, targetId, {
        id = baseId .. '_in',
        channel = 'pm',
        type = 'pm',
        direction = 'in',
        tag = L('pm_in'),
        author = senderMeta,
        message = clean,
        timestamp = time,
        sound = 'pm',
        mentioned = true
    })

    CSChat.Main.Log('pm', ('%s [%d] -> %s [%d]: %s'):format(senderMeta.name, src, targetMeta.name, targetId, clean))
end

--- Broadcast message to nearby players (routing-bucket aware)
local function broadcastProximity(src, maxDistance, payload, headTextType)
    local srcPed = GetPlayerPed(src)
    if not srcPed or srcPed == 0 then
        TriggerClientEvent(CSChat.Events.ReceiveMessage, src, payload)
        return
    end

    local srcCoords = GetEntityCoords(srcPed)
    local srcBucket = GetPlayerRoutingBucket(src)
    local players = GetPlayers()

    for i = 1, #players do
        local pid = tonumber(players[i])
        if pid then
            local sameBucket = (not Config.Proximity.bucketIsolated) or (GetPlayerRoutingBucket(pid) == srcBucket)
            if sameBucket then
                local ped = GetPlayerPed(pid)
                if ped and ped ~= 0 then
                    local dist = #(srcCoords - GetEntityCoords(ped))
                    if dist <= maxDistance then
                        local copy = CSChat.Utils.ShallowCopy(payload)
                        if Config.Proximity.showDistanceTag and pid ~= src then
                            copy.distance = CSChat.Utils.Round(dist, 0)
                        end
                        -- Check if this recipient was mentioned
                        if copy.mentions and CSChat.Utils.Contains(copy.mentions, pid) then
                            copy.mentioned = true
                            copy.sound = 'mention'
                        end
                        TriggerClientEvent(CSChat.Events.ReceiveMessage, pid, copy)

                        if headTextType and Config.HeadText.enabled and dist <= (Config.HeadText.maxDistance or 16.0) then
                            TriggerClientEvent(CSChat.Events.ShowHeadText, pid, src, headTextType, payload.message)
                        end
                    end
                end
            end
        end
    end
end

--- Run compatibility message hooks (exports.chat:registerMessageHook)
local function runMessageHooks(src, rawMessage, mode)
    local out = {
        args = { CSChat.Bridge.GetDisplayName(src), rawMessage },
        mode = mode
    }
    local cancelled = false
    local routing = nil

    for _, hook in pairs(messageHooks) do
        local ok = pcall(hook, src, out, {
            updateMessage = function(tbl)
                if type(tbl) == 'table' then
                    for k, v in pairs(tbl) do out[k] = v end
                end
            end,
            cancel = function() cancelled = true end,
            setSeObject = function() end,
            setRouting = function(r) routing = r end
        })
        if not ok then
            CSChat.Utils.Debug('Message hook threw an error and was safely caught.')
        end
        if cancelled then break end
    end

    local finalText = rawMessage
    if type(out.args) == 'table' and #out.args >= 2 then
        finalText = tostring(out.args[2])
    end

    return cancelled, finalText, routing
end

--- Central message handler called by channels, commands, and chat events
function CSChat.Main.HandlePlayerMessage(src, mode, rawText)
    if not src or src <= 0 or not GetPlayerName(src) then return end

    mode = (mode or 'proximity'):lower()

    -- Verify channel permissions for restricted send modes
    if mode == 'staff' and not CSChat.Permissions.Has(src, 'staff') then
        CSChat.Main.SendSystem(src, L('err_channel_denied'), 'error', 'all')
        return
    end

    -- Anti-spam check
    local bypass = CSChat.Permissions.Has(src, Config.AntiSpam.bypassPermission)
    local allowed, errKey, errArg = CSChat.AntiSpam.Check(src, rawText, bypass)
    if not allowed then
        CSChat.Main.SendSystem(src, L(errKey, errArg), 'warning', 'all')
        return
    end

    -- Sanitize input
    local clean, sErr, sArg = CSChat.Sanitizer.Clean(rawText)
    if not clean then
        CSChat.Main.SendSystem(src, L(sErr, sArg), 'error', 'all')
        return
    end

    -- Run compatibility message hooks
    local cancelled, hookedText, routing = runMessageHooks(src, clean, mode)
    if cancelled then return end
    if hookedText ~= clean then
        clean = CSChat.Sanitizer.Clean(hookedText) or clean
    end

    -- Legacy `chatMessage` server event compatibility
    if Config.Compatibility.legacyChatMessageEvent then
        local authorName = CSChat.Bridge.GetDisplayName(src)
        TriggerEvent(CSChat.Events.LegacyChatMessage, src, authorName, clean)
    end

    local authorMeta = buildAuthorMeta(src)
    local mentions = extractMentions(clean, src)
    local base = {
        id = nextId(),
        author = authorMeta,
        message = clean,
        timestamp = timestamp(),
        mentions = mentions
    }

    -- If a hook explicitly specified target routing list
    if type(routing) == 'table' then
        base.channel = mode == 'ooc' and 'ooc' or (mode == 'staff' and 'staff' or 'local')
        base.type = mode
        for i = 1, #routing do
            local tid = tonumber(routing[i])
            if tid and GetPlayerName(tid) then
                local copy = CSChat.Utils.ShallowCopy(base)
                if CSChat.Utils.Contains(mentions, tid) then
                    copy.mentioned = true
                    copy.sound = 'mention'
                end
                TriggerClientEvent(CSChat.Events.ReceiveMessage, tid, copy)
            end
        end
        return
    end

    if mode == 'proximity' or mode == 'local' then
        base.channel = 'local'
        base.type = 'local'
        base.tag = L('local_tag')
        broadcastProximity(src, Config.Proximity.defaultDistance or 20.0, base)
        CSChat.Main.Log('proximity', ('%s [%d]: %s'):format(authorMeta.name, src, clean))

    elseif mode == 'ooc' then
        if not Config.Proximity.allowGlobalOOC then
            base.channel = 'ooc'
            base.type = 'looc'
            base.tag = L('looc_tag')
            broadcastProximity(src, Config.Proximity.loocDistance or 20.0, base)
        else
            base.channel = 'ooc'
            base.type = 'ooc'
            base.tag = L('ooc_tag')
            local players = GetPlayers()
            for i = 1, #players do
                local pid = tonumber(players[i])
                if pid then
                    local copy = CSChat.Utils.ShallowCopy(base)
                    if CSChat.Utils.Contains(mentions, pid) then
                        copy.mentioned = true
                        copy.sound = 'mention'
                    end
                    TriggerClientEvent(CSChat.Events.ReceiveMessage, pid, copy)
                end
            end
        end
        CSChat.Main.Log('ooc', ('%s [%d]: %s'):format(authorMeta.name, src, clean))

    elseif mode == 'looc' then
        base.channel = 'ooc'
        base.type = 'looc'
        base.tag = L('looc_tag')
        broadcastProximity(src, Config.Proximity.loocDistance or 20.0, base)
        CSChat.Main.Log('ooc', ('[LOOC] %s [%d]: %s'):format(authorMeta.name, src, clean))

    elseif mode == 'me' then
        base.channel = 'rp'
        base.type = 'me'
        base.tag = L('me_tag')
        base.mentions = {}
        broadcastProximity(src, Config.Proximity.meDistance or 18.0, base, 'me')
        CSChat.Main.Log('proximity', ('[ME] %s [%d]: %s'):format(authorMeta.name, src, clean))

    elseif mode == 'do' then
        base.channel = 'rp'
        base.type = 'do'
        base.tag = L('do_tag')
        base.mentions = {}
        broadcastProximity(src, Config.Proximity.doDistance or 18.0, base, 'do')
        CSChat.Main.Log('proximity', ('[DO] %s [%d]: %s'):format(authorMeta.name, src, clean))

    elseif mode == 'staff' then
        base.channel = 'staff'
        base.type = 'staff'
        base.tag = L('staff_tag')
        local players = GetPlayers()
        for i = 1, #players do
            local pid = tonumber(players[i])
            if pid and CSChat.Permissions.Has(pid, 'staff') then
                local copy = CSChat.Utils.ShallowCopy(base)
                if CSChat.Utils.Contains(mentions, pid) then
                    copy.mentioned = true
                    copy.sound = 'mention'
                elseif pid ~= src then
                    copy.sound = 'staff'
                end
                TriggerClientEvent(CSChat.Events.ReceiveMessage, pid, copy)
            end
        end
        CSChat.Main.Log('staff', ('%s [%d]: %s'):format(authorMeta.name, src, clean))

    else
        -- Global fallback for custom modes
        base.channel = 'all'
        base.type = 'global'
        local players = GetPlayers()
        for i = 1, #players do
            local pid = tonumber(players[i])
            if pid then
                local copy = CSChat.Utils.ShallowCopy(base)
                if CSChat.Utils.Contains(mentions, pid) then
                    copy.mentioned = true
                    copy.sound = 'mention'
                end
                TriggerClientEvent(CSChat.Events.ReceiveMessage, pid, copy)
            end
        end
    end
end

-- Client -> Server chat entry
RegisterNetEvent(CSChat.Events.SendMessage, function(mode, text)
    local src = source
    if type(text) ~= 'string' then return end
    CSChat.Main.HandlePlayerMessage(src, tostring(mode or 'proximity'), text)
end)

-- Legacy _chat:messageEntered event support
RegisterNetEvent(CSChat.Events.LegacyEntered, function(author, color, message, mode)
    local src = source
    if type(message) ~= 'string' or message == '' then return end
    CSChat.Main.HandlePlayerMessage(src, mode or 'proximity', message)
end)

-- Initial sync requested by client once NUI is ready
RegisterNetEvent(CSChat.Events.RequestInit, function()
    local src = source
    CSChat.Permissions.Resolve(src)

    local allowedChannels = CSChat.Permissions.GetAllowedChannels(src)
    local commands = CSChat.Commands.GetFilteredSuggestionsForPlayer(src)
    local players = buildPlayersSnapshot()

    TriggerClientEvent(CSChat.Events.SyncPermissions, src, {
        allowedChannels = allowedChannels,
        role = CSChat.Permissions.GetRoleBadge(src),
        selfId = src,
        selfName = CSChat.Bridge.GetDisplayName(src)
    })
    TriggerClientEvent(CSChat.Events.SyncCommands, src, commands)
    if Config.Mentions.enabled then
        TriggerClientEvent(CSChat.Events.SyncPlayers, src, players)
    end
end)

-- Refresh player metadata when job/group changes in ESX/QBCore
AddEventHandler('cs-chat:server:refreshPlayer', function(src)
    if not src or src <= 0 or not GetPlayerName(src) then return end
    CSChat.Permissions.Resolve(src)
    TriggerClientEvent(CSChat.Events.SyncPermissions, src, {
        allowedChannels = CSChat.Permissions.GetAllowedChannels(src),
        role = CSChat.Permissions.GetRoleBadge(src),
        selfId = src,
        selfName = CSChat.Bridge.GetDisplayName(src)
    })
    TriggerClientEvent(CSChat.Events.SyncCommands, src, CSChat.Commands.GetFilteredSuggestionsForPlayer(src))
    broadcastPlayersIfChanged(true)
end)

-- Keep mention list updated with zero idle overhead on players
AddEventHandler('playerJoining', function()
    SetTimeout(1500, function()
        broadcastPlayersIfChanged(false)
    end)
end)

AddEventHandler('playerDropped', function()
    local src = source
    lastPM[src] = nil
    SetTimeout(250, function()
        broadcastPlayersIfChanged(false)
    end)
end)

-- Lightweight periodic check ONLY when mentions enabled to catch name/char switches
CreateThread(function()
    if not Config.Mentions.enabled then return end
    local interval = math.max(5, Config.Mentions.syncIntervalSeconds or 10) * 1000
    while true do
        Wait(interval)
        if #GetPlayers() > 0 then
            broadcastPlayersIfChanged(false)
        end
    end
end)

-- Register built-in commands on resource start
AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    CSChat.Commands.RegisterAll()
    print(('^2[cs-chat]^7 Core Solutions Chat v%s initialized (Framework: %s)'):format(CSChat.Version, CSChat.Bridge.GetFramework()))
end)

-- =============================================================================
-- Exports (Compatible with default FiveM `chat` resource)
-- =============================================================================

local function exportAddMessage(target, message)
    if not target then return end
    if type(target) == 'table' and message == nil then
        message = target
        target = -1
    end
    TriggerClientEvent(CSChat.Events.AddMessage, target, message)
end

local function exportAddSuggestion(target, name, help, params)
    TriggerClientEvent(CSChat.Events.AddSuggestion, target, name, help, params)
end

local function exportRegisterMessageHook(hook)
    if type(hook) ~= 'function' then return end
    hookCounter = hookCounter + 1
    messageHooks[hookCounter] = hook
    return hookCounter
end

local function exportRegisterMode(modeData)
    if type(modeData) ~= 'table' or not modeData.name then return false end
    registeredModes[modeData.name] = modeData
    TriggerClientEvent(CSChat.Events.AddMode, -1, modeData)
    return true
end

local function exportSendCustomMessage(target, payload)
    if type(payload) ~= 'table' then return end
    payload.id = payload.id or nextId()
    payload.timestamp = payload.timestamp or timestamp()
    TriggerClientEvent(CSChat.Events.ReceiveMessage, target or -1, payload)
end

exports('addMessage', exportAddMessage)
exports('addSuggestion', exportAddSuggestion)
exports('registerMessageHook', exportRegisterMessageHook)
exports('registerMode', exportRegisterMode)
exports('sendCustomMessage', exportSendCustomMessage)
exports('hasPermission', CSChat.Permissions.Has)
exports('getRoleBadge', CSChat.Permissions.GetRoleBadge)
exports('mutePlayer', CSChat.AntiSpam.Mute)
exports('unmutePlayer', CSChat.AntiSpam.Unmute)
