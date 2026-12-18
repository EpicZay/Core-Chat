CSChat = CSChat or {}
CSChat.Utils = {}

--- Locale helper with optional string.format arguments
function CSChat.Utils.L(key, ...)
    local dict = Locales and (Locales[Config.Locale] or Locales['en']) or {}
    local text = dict[key] or key
    if select('#', ...) > 0 then
        local ok, formatted = pcall(string.format, text, ...)
        if ok then return formatted end
    end
    return text
end

--- Safe debug printer
function CSChat.Utils.Debug(...)
    if Config.Debug then
        print('^5[cs-chat]^7', ...)
    end
end

--- Trim leading and trailing whitespace
function CSChat.Utils.Trim(str)
    if type(str) ~= 'string' then return '' end
    return (str:gsub('^%s+', ''):gsub('%s+$', ''))
end

--- Case-insensitive prefix check
function CSChat.Utils.StartsWith(str, prefix)
    if type(str) ~= 'string' or type(prefix) ~= 'string' then return false end
    return str:sub(1, #prefix):lower() == prefix:lower()
end

--- Escape Lua pattern special characters
function CSChat.Utils.EscapePattern(str)
    return (str:gsub('([%(%)%.%%%+%-%*%?%[%]%^%$])', '%%%1'))
end

--- Check if a table contains a value
function CSChat.Utils.Contains(tbl, value)
    if type(tbl) ~= 'table' then return false end
    for i = 1, #tbl do
        if tbl[i] == value then
            return true
        end
    end
    return false
end

--- Shallow copy a table
function CSChat.Utils.ShallowCopy(src)
    if type(src) ~= 'table' then return {} end
    local out = {}
    for k, v in pairs(src) do
        out[k] = v
    end
    return out
end

--- Find a channel config entry by id
function CSChat.Utils.GetChannel(id)
    for i = 1, #Config.Channels do
        if Config.Channels[i].id == id then
            return Config.Channels[i]
        end
    end
    return nil
end

--- Detect active framework ('standalone' | 'esx' | 'qbcore' | 'qbox')
function CSChat.Utils.DetectFramework()
    local configured = (Config.Framework or 'auto'):lower()
    if configured ~= 'auto' then
        if configured == 'qbx' or configured == 'qbbox' then
            return 'qbox'
        end
        if configured == 'qb' then
            return 'qbcore'
        end
        return configured
    end
    -- Check qbx_core before qb-core because Qbox can expose a qb-core bridge
    if GetResourceState('qbx_core') == 'started' then
        return 'qbox'
    end
    if GetResourceState('qb-core') == 'started' then
        return 'qbcore'
    end
    if GetResourceState('es_extended') == 'started' then
        return 'esx'
    end
    return 'standalone'
end

--- Round a number to given decimals
function CSChat.Utils.Round(num, decimals)
    local mult = 10 ^ (decimals or 0)
    return math.floor(num * mult + 0.5) / mult
end

--- Convert FiveM color codes (^0-^9, ^r, ^*, ^_, ^~, ^#hex) away for plain text usage
function CSChat.Utils.StripColorCodes(str)
    if type(str) ~= 'string' then return '' end
    local clean = str:gsub('%^#%x%x%x%x%x%x', '')
    clean = clean:gsub('%^[0-9a-zA-Z%*_~]', '')
    return clean
end

--- Split string by whitespace while preserving length
function CSChat.Utils.SplitWords(str)
    local words = {}
    if type(str) ~= 'string' then return words end
    for word in str:gmatch('%S+') do
        words[#words + 1] = word
    end
    return words
end
