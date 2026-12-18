CSChat = CSChat or {}
CSChat.Preferences = {}

local KVP_KEY = CSChat.KvpPrefix .. 'preferences_v1'
local HISTORY_KEY = CSChat.KvpPrefix .. 'history_v1'

local function clampNumber(val, minVal, maxVal, fallback)
    local n = tonumber(val)
    if not n then return fallback end
    if n < minVal then return minVal end
    if n > maxVal then return maxVal end
    return n
end

local function sanitizePrefs(raw)
    local def = Config.Defaults
    local out = CSChat.Utils.ShallowCopy(def)
    if type(raw) ~= 'table' then return out end

    local validPositions = {
        ['top-left'] = true,
        ['top-right'] = true,
        ['bottom-left'] = true,
        ['bottom-right'] = true
    }

    if type(raw.position) == 'string' and validPositions[raw.position] then
        out.position = raw.position
    end
    if type(raw.accentColor) == 'string' and raw.accentColor:match('^#%x%x%x%x%x%x$') then
        out.accentColor = raw.accentColor
    end

    out.opacity = clampNumber(raw.opacity, 0.35, 1.0, def.opacity)
    out.fontSize = clampNumber(raw.fontSize, 11, 17, def.fontSize)
    out.chatWidth = clampNumber(raw.chatWidth, 320, 620, def.chatWidth)
    out.chatHeight = clampNumber(raw.chatHeight, 200, 520, def.chatHeight)
    out.messageDuration = clampNumber(raw.messageDuration, 0, 30, def.messageDuration)
    out.maxMessages = math.floor(clampNumber(raw.maxMessages, 30, 250, def.maxMessages))
    out.soundVolume = clampNumber(raw.soundVolume, 0.0, 1.0, def.soundVolume)
    out.offsetX = clampNumber(raw.offsetX, 0, 120, def.offsetX)
    out.offsetY = clampNumber(raw.offsetY, 0, 120, def.offsetY)

    local boolKeys = {
        'compactMode', 'showTimestamps', 'showIds', 'showJobs',
        'showRoles', 'showDistanceTag', 'soundEnabled', 'soundOnMessage',
        'animateMessages', 'mentionHighlight', 'fadeOutWhenIdle'
    }
    for i = 1, #boolKeys do
        local k = boolKeys[i]
        if type(raw[k]) == 'boolean' then
            out[k] = raw[k]
        end
    end

    return out
end

function CSChat.Preferences.Load()
    local raw = GetResourceKvpString(KVP_KEY)
    if raw and raw ~= '' then
        local ok, decoded = pcall(json.decode, raw)
        if ok and type(decoded) == 'table' then
            return sanitizePrefs(decoded)
        end
    end
    return sanitizePrefs(nil)
end

function CSChat.Preferences.Save(prefs)
    local clean = sanitizePrefs(prefs)
    local ok, encoded = pcall(json.encode, clean)
    if ok and encoded then
        SetResourceKvp(KVP_KEY, encoded)
    end
    return clean
end

function CSChat.Preferences.Reset()
    DeleteResourceKvp(KVP_KEY)
    return sanitizePrefs(nil)
end

function CSChat.Preferences.LoadHistory()
    local raw = GetResourceKvpString(HISTORY_KEY)
    if raw and raw ~= '' then
        local ok, decoded = pcall(json.decode, raw)
        if ok and type(decoded) == 'table' then
            return decoded
        end
    end
    return {}
end

function CSChat.Preferences.SaveHistory(history)
    if type(history) ~= 'table' then return end
    local trimmed = {}
    local startIdx = math.max(1, #history - 49)
    for i = startIdx, #history do
        if type(history[i]) == 'string' and history[i] ~= '' then
            trimmed[#trimmed + 1] = history[i]:sub(1, 260)
        end
    end
    local ok, encoded = pcall(json.encode, trimmed)
    if ok and encoded then
        SetResourceKvp(HISTORY_KEY, encoded)
    end
end
