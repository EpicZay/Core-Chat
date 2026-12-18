CSChat = CSChat or {}
CSChat.Sanitizer = {}

-- Zero-width / bidi override / invisible spam byte sequences (UTF-8)
local INVISIBLE_PATTERNS = {
    '\226\128\139', -- U+200B zero-width space
    '\226\128\140', -- U+200C ZWNJ
    '\226\128\141', -- U+200D ZWJ
    '\226\128\142', -- U+200E LRM
    '\226\128\143', -- U+200F RLM
    '\226\128\170', -- U+202A LRE
    '\226\128\171', -- U+202B RLE
    '\226\128\172', -- U+202C PDF
    '\226\128\173', -- U+202D LRO
    '\226\128\174', -- U+202E RLO
    '\226\129\160', -- U+2060 word joiner
    '\239\187\191'  -- U+FEFF BOM
}

local function isUrlAllowed(url)
    local whitelist = Config.Sanitizer.urlWhitelist or {}
    local lower = url:lower()
    for i = 1, #whitelist do
        local domain = whitelist[i]:lower()
        if lower:find(CSChat.Utils.EscapePattern(domain)) then
            return true
        end
    end
    return false
end

--- Sanitize raw user chat message.
--- Returns: sanitizedString | nil, errorKey | nil, errorArg | nil
function CSChat.Sanitizer.Clean(raw)
    if type(raw) ~= 'string' then
        return nil, 'err_empty_message'
    end

    local msg = raw

    -- Strip ASCII control characters (except spaces) and invisible unicode tricks
    if Config.Sanitizer.stripControlChars then
        msg = msg:gsub('[%c]', ' ')
        for i = 1, #INVISIBLE_PATTERNS do
            msg = msg:gsub(INVISIBLE_PATTERNS[i], '')
        end
    end

    -- Normalize whitespace
    if Config.Sanitizer.collapseWhitespace then
        msg = msg:gsub('%s+', ' ')
    end

    msg = CSChat.Utils.Trim(msg)

    if msg == '' then
        return nil, 'err_empty_message'
    end

    -- Enforce max character length (UTF-8 aware when available)
    local maxLen = Config.AntiSpam.maxMessageLength or 260
    local len = (utf8 and utf8.len(msg)) or #msg
    if len and len > maxLen then
        return nil, 'err_too_long', maxLen
    end

    -- Neutralize angle brackets so raw HTML tags cannot exist in payloads
    if Config.Sanitizer.stripHtml then
        msg = msg:gsub('<', '&lt;'):gsub('>', '&gt;')
    end

    -- Optional URL blocking
    if Config.Sanitizer.blockUrls then
        local blocked = false
        msg = msg:gsub('(https?://[%w%-%._~:/%?#@!$&\'%(%)%*%+,;=%%]+)', function(url)
            if isUrlAllowed(url) then
                return url
            end
            blocked = true
            return '[link removed]'
        end)
        if blocked then
            -- If the entire message was only a blocked link, reject it
            local stripped = CSChat.Utils.Trim(msg:gsub('%[link removed%]', ''))
            if stripped == '' then
                return nil, 'err_blocked_url'
            end
        end
    end

    -- Optional bad words filter
    if Config.Sanitizer.badWordsFilter and type(Config.Sanitizer.badWords) == 'table' and #Config.Sanitizer.badWords > 0 then
        local lower = msg:lower()
        local action = Config.Sanitizer.badWordsAction or 'censor'
        for i = 1, #Config.Sanitizer.badWords do
            local word = Config.Sanitizer.badWords[i]
            if type(word) == 'string' and word ~= '' then
                local pattern = '%f[%w]' .. CSChat.Utils.EscapePattern(word:lower()) .. '%f[%W]'
                if lower:find(pattern) then
                    if action == 'block' then
                        return nil, 'err_blocked_word'
                    end
                    local stars = string.rep('*', #word)
                    -- Case-insensitive replacement
                    msg = msg:gsub('(%f[%w])([%w]+)(%f[%W])', function(a, b, c)
                        if b:lower() == word:lower() then
                            return a .. stars .. c
                        end
                        return a .. b .. c
                    end)
                end
            end
        end
    end

    msg = CSChat.Utils.Trim(msg)
    if msg == '' then
        return nil, 'err_empty_message'
    end

    return msg, nil
end

--- Lightweight sanitizer for system/third-party titles or template labels
function CSChat.Sanitizer.CleanText(raw, maxLen)
    if type(raw) ~= 'string' then return '' end
    local text = raw:gsub('[%c]', ' '):gsub('%s+', ' ')
    text = CSChat.Utils.Trim(text)
    if maxLen and #text > maxLen then
        text = text:sub(1, maxLen)
    end
    return text
end
