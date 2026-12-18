CSChat = CSChat or {}
CSChat.AntiSpam = {}

local states = {}
local commandCooldowns = {}

local function getState(src)
    local s = states[src]
    if not s then
        s = {
            timestamps = {},
            lastMs = 0,
            lastMsg = '',
            lastMsgAt = 0,
            violations = 0,
            mutedUntil = 0
        }
        states[src] = s
    end
    return s
end

--- Check whether a player may send a message now.
--- Returns: allowed (bool), errorKey (string|nil), errorArg (any|nil)
function CSChat.AntiSpam.Check(src, message, isBypass)
    if not Config.AntiSpam.enabled or src == 0 then
        return true
    end
    if isBypass then
        return true
    end

    local nowSec = os.time()
    local nowMs = GetGameTimer()
    local s = getState(src)

    -- Active temporary mute?
    if s.mutedUntil > nowSec then
        return false, 'err_spam_muted', (s.mutedUntil - nowSec)
    elseif s.mutedUntil ~= 0 then
        s.mutedUntil = 0
        s.violations = 0
    end

    local function registerViolation(errKey)
        s.violations = s.violations + 1
        local threshold = Config.AntiSpam.violationsBeforeMute or 3
        if s.violations >= threshold then
            local dur = Config.AntiSpam.muteDurationSeconds or 20
            s.mutedUntil = nowSec + dur
            s.violations = 0
            if CSChat.Main and CSChat.Main.Log then
                CSChat.Main.Log('automute', ('Auto-muted %s [%d] for %ds (spam)'):format(GetPlayerName(src) or 'Unknown', src, dur))
            end
            return false, 'err_spam_auto_muted', dur
        end
        return false, errKey
    end

    -- Minimum interval between consecutive messages
    local minInterval = Config.AntiSpam.minIntervalMs or 500
    if s.lastMs > 0 and (nowMs - s.lastMs) < minInterval then
        return registerViolation('err_spam_rate')
    end

    -- Sliding window check
    local window = Config.AntiSpam.windowSeconds or 6
    local maxMsgs = Config.AntiSpam.maxMessages or 5
    local kept = {}
    for i = 1, #s.timestamps do
        if (nowSec - s.timestamps[i]) < window then
            kept[#kept + 1] = s.timestamps[i]
        end
    end
    s.timestamps = kept

    if #s.timestamps >= maxMsgs then
        return registerViolation('err_spam_rate')
    end

    -- Duplicate message check
    local dupCooldown = Config.AntiSpam.duplicateCooldown or 8
    local normalized = (message or ''):lower()
    if normalized ~= '' and s.lastMsg == normalized and (nowSec - s.lastMsgAt) < dupCooldown then
        return registerViolation('err_spam_duplicate')
    end

    -- Accepted: record metrics and decay violations slowly
    s.timestamps[#s.timestamps + 1] = nowSec
    s.lastMs = nowMs
    s.lastMsg = normalized
    s.lastMsgAt = nowSec
    if s.violations > 0 then
        s.violations = s.violations - 1
    end

    return true
end

--- Optional per-command cooldown check
function CSChat.AntiSpam.CheckCommandCooldown(src, cmdName, cooldownMs, isBypass)
    if not cooldownMs or cooldownMs <= 0 or isBypass or src == 0 then
        return true
    end
    local nowMs = GetGameTimer()
    local map = commandCooldowns[src]
    if not map then
        map = {}
        commandCooldowns[src] = map
    end
    local last = map[cmdName] or 0
    if (nowMs - last) < cooldownMs then
        return false
    end
    map[cmdName] = nowMs
    return true
end

--- Manually mute a player for duration seconds
function CSChat.AntiSpam.Mute(src, durationSeconds)
    local s = getState(src)
    s.mutedUntil = os.time() + (durationSeconds or 60)
end

function CSChat.AntiSpam.Unmute(src)
    local s = getState(src)
    s.mutedUntil = 0
    s.violations = 0
end

AddEventHandler('playerDropped', function()
    states[source] = nil
    commandCooldowns[source] = nil
end)
