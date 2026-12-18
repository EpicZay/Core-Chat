CSChat = CSChat or {}
CSChat.Suggestions = {}

local serverSuggestions = {}   -- [lowerName] = suggestion
local customSuggestions = {}   -- [lowerName] = suggestion (from chat:addSuggestion)
local playersList = {}

local function normalizeName(name)
    if type(name) ~= 'string' or name == '' then return nil end
    if name:sub(1, 1) ~= '/' then
        name = '/' .. name
    end
    return name
end

local function normalizeParams(params)
    if type(params) ~= 'table' then return {} end
    local out = {}
    for i = 1, #params do
        local p = params[i]
        if type(p) == 'table' and p.name then
            out[#out + 1] = {
                name = tostring(p.name),
                help = tostring(p.help or '')
            }
        end
    end
    return out
end

function CSChat.Suggestions.GetMerged()
    local merged = {}
    for k, v in pairs(serverSuggestions) do
        merged[k] = v
    end
    -- Third-party explicit suggestions override bare auto-discovered command entries
    for k, v in pairs(customSuggestions) do
        local existing = merged[k]
        if not existing or existing.category == 'server' or (v.help and v.help ~= '') then
            merged[k] = v
        end
    end
    local out = {}
    for _, v in pairs(merged) do
        out[#out + 1] = v
    end
    table.sort(out, function(a, b)
        return a.name:lower() < b.name:lower()
    end)
    return out
end

function CSChat.Suggestions.PushToNui()
    SendNUIMessage({
        action = 'setSuggestions',
        suggestions = CSChat.Suggestions.GetMerged()
    })
end

function CSChat.Suggestions.SetServerList(list)
    serverSuggestions = {}
    if type(list) == 'table' then
        for i = 1, #list do
            local s = list[i]
            local name = normalizeName(s and s.name)
            if name then
                serverSuggestions[name:lower()] = {
                    name = name,
                    help = tostring(s.help or ''),
                    params = normalizeParams(s.params),
                    category = s.category or 'chat',
                    isAlias = s.isAlias == true,
                    aliasOf = s.aliasOf
                }
            end
        end
    end
    CSChat.Suggestions.PushToNui()
end

function CSChat.Suggestions.Add(name, help, params)
    local norm = normalizeName(name)
    if not norm then return end
    customSuggestions[norm:lower()] = {
        name = norm,
        help = tostring(help or ''),
        params = normalizeParams(params),
        category = 'server'
    }
    CSChat.Suggestions.PushToNui()
end

function CSChat.Suggestions.AddMany(list)
    if type(list) ~= 'table' then return end
    local changed = false
    for i = 1, #list do
        local s = list[i]
        local norm = normalizeName(s and s.name)
        if norm then
            customSuggestions[norm:lower()] = {
                name = norm,
                help = tostring(s.help or ''),
                params = normalizeParams(s.params),
                category = 'server'
            }
            changed = true
        end
    end
    if changed then
        CSChat.Suggestions.PushToNui()
    end
end

function CSChat.Suggestions.Remove(name)
    local norm = normalizeName(name)
    if not norm then return end
    if customSuggestions[norm:lower()] then
        customSuggestions[norm:lower()] = nil
        CSChat.Suggestions.PushToNui()
    end
end

function CSChat.Suggestions.SetPlayers(list)
    playersList = type(list) == 'table' and list or {}
    SendNUIMessage({
        action = 'setPlayers',
        players = playersList
    })
end

function CSChat.Suggestions.GetPlayers()
    return playersList
end
