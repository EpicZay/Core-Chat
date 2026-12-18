CSChat = CSChat or {}
CSChat.Permissions = {}

local playerCache = {}

local function sortRolesDesc()
    local sorted = {}
    for i = 1, #(Config.Roles or {}) do
        sorted[#sorted + 1] = Config.Roles[i]
    end
    table.sort(sorted, function(a, b)
        return (a.priority or 0) > (b.priority or 0)
    end)
    return sorted
end

local sortedRoles = sortRolesDesc()

--- Evaluate player's highest-priority role badge and union of permissions
function CSChat.Permissions.Resolve(src)
    if not src or src <= 0 or not GetPlayerName(src) then
        return { role = nil, permissions = {} }
    end

    local groups = CSChat.Bridge.GetGroups(src)
    local identifiers = CSChat.Bridge.GetIdentifiers(src)
    local primaryRole = nil
    local permissions = {}

    for i = 1, #sortedRoles do
        local r = sortedRoles[i]
        local matched = false

        -- 1. Check ACE permission
        if r.ace and IsPlayerAceAllowed(src, r.ace) then
            matched = true
        end

        -- 2. Check ESX / QBCore group
        if not matched and type(r.groups) == 'table' then
            for g = 1, #r.groups do
                if CSChat.Utils.Contains(groups, r.groups[g]:lower()) then
                    matched = true
                    break
                end
            end
        end

        -- 3. Check exact identifier match (license:, steam:, discord:, etc.)
        if not matched and type(r.licenses) == 'table' then
            for l = 1, #r.licenses do
                if CSChat.Utils.Contains(identifiers, r.licenses[l]:lower()) then
                    matched = true
                    break
                end
            end
        end

        if matched then
            if not primaryRole then
                primaryRole = {
                    id = r.id,
                    label = r.label,
                    color = r.color,
                    bg = r.bg,
                    border = r.border,
                    priority = r.priority or 0
                }
            end
            if type(r.permissions) == 'table' then
                for p = 1, #r.permissions do
                    permissions[r.permissions[p]] = true
                end
            end
        end
    end

    -- Direct ACE fallbacks (cschat.perm.<name>)
    local directPerms = { 'staff', 'announce', 'clearall', 'bypass_spam', 'mute' }
    for i = 1, #directPerms do
        local p = directPerms[i]
        if IsPlayerAceAllowed(src, 'cschat.perm.' .. p) then
            permissions[p] = true
        end
    end

    local result = {
        role = primaryRole,
        permissions = permissions
    }
    playerCache[src] = result
    return result
end

function CSChat.Permissions.Get(src, forceRefresh)
    if forceRefresh or not playerCache[src] then
        return CSChat.Permissions.Resolve(src)
    end
    return playerCache[src]
end

function CSChat.Permissions.Has(src, permission)
    if not permission or permission == '' then return true end
    if src == 0 then return true end -- Server console always allowed
    local data = CSChat.Permissions.Get(src, false)
    if data.permissions[permission] then
        return true
    end
    -- Live ACE fallback check so runtime ACE changes apply immediately
    if IsPlayerAceAllowed(src, 'cschat.perm.' .. permission) then
        data.permissions[permission] = true
        return true
    end
    return false
end

function CSChat.Permissions.GetRoleBadge(src)
    local data = CSChat.Permissions.Get(src, false)
    return data.role
end

function CSChat.Permissions.GetAllowedChannels(src)
    local allowed = {}
    for i = 1, #Config.Channels do
        local ch = Config.Channels[i]
        if not ch.permission or CSChat.Permissions.Has(src, ch.permission) then
            allowed[#allowed + 1] = ch.id
        end
    end
    return allowed
end

function CSChat.Permissions.Clear(src)
    playerCache[src] = nil
end

AddEventHandler('playerDropped', function()
    playerCache[source] = nil
end)
