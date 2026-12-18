CSChat = CSChat or {}
CSChat.Bridge = {}

local framework = 'standalone'
local ESX = nil
local QBCore = nil
local initialized = false

local CHECK_GROUPS = { 'owner', 'superadmin', 'god', 'admin', 'mod', 'moderator', 'helper', 'support', 'vip' }

local function initFramework()
    if initialized then return end
    initialized = true

    framework = CSChat.Utils.DetectFramework()

    if framework == 'qbox' then
        if GetResourceState('qbx_core') == 'started' then
            CSChat.Utils.Debug('Framework bridge initialized: Qbox (qbx_core)')
        else
            CSChat.Utils.Debug('Qbox selected but qbx_core is not started; falling back to standalone.')
            framework = 'standalone'
        end
    elseif framework == 'esx' then
        local ok, obj = pcall(function()
            return exports['es_extended']:getSharedObject()
        end)
        if ok and obj then
            ESX = obj
        else
            pcall(function()
                TriggerEvent('esx:getSharedObject', function(sharedObj)
                    ESX = sharedObj
                end)
            end)
        end
        if not ESX then
            CSChat.Utils.Debug('ESX selected but shared object unavailable; falling back to standalone.')
            framework = 'standalone'
        else
            CSChat.Utils.Debug('Framework bridge initialized: ESX')
        end
    elseif framework == 'qbcore' then
        local ok, obj = pcall(function()
            return exports['qb-core']:GetCoreObject()
        end)
        if ok and obj then
            QBCore = obj
            CSChat.Utils.Debug('Framework bridge initialized: QBCore')
        else
            CSChat.Utils.Debug('QBCore selected but core object unavailable; falling back to standalone.')
            framework = 'standalone'
        end
    else
        CSChat.Utils.Debug('Framework bridge initialized: Standalone')
    end
end

CreateThread(function()
    initFramework()
end)

local function getQboxPlayer(src)
    local ok, player = pcall(function()
        return exports.qbx_core:GetPlayer(src)
    end)
    if ok then return player end
    return nil
end

local function appendUnique(list, value)
    if type(value) ~= 'string' or value == '' then return end
    local lower = value:lower()
    if not CSChat.Utils.Contains(list, lower) then
        list[#list + 1] = lower
    end
end

function CSChat.Bridge.GetFramework()
    if not initialized then initFramework() end
    return framework
end

--- Retrieve player license identifier (lowercase)
function CSChat.Bridge.GetLicense(src)
    for i = 0, GetNumPlayerIdentifiers(src) - 1 do
        local id = GetPlayerIdentifier(src, i)
        if id and id:sub(1, 8) == 'license:' then
            return id:lower()
        end
    end
    return nil
end

--- Get all identifiers for a player
function CSChat.Bridge.GetIdentifiers(src)
    local out = {}
    for i = 0, GetNumPlayerIdentifiers(src) - 1 do
        local id = GetPlayerIdentifier(src, i)
        if id then
            out[#out + 1] = id:lower()
        end
    end
    return out
end

--- Get display name (character name if configured and available)
function CSChat.Bridge.GetDisplayName(src)
    if not initialized then initFramework() end

    local fivemName = GetPlayerName(src) or ('Player ' .. tostring(src))
    if Config.NameSource ~= 'character' then
        return fivemName
    end

    if framework == 'qbox' then
        local Player = getQboxPlayer(src)
        if Player and Player.PlayerData and Player.PlayerData.charinfo then
            local info = Player.PlayerData.charinfo
            local combined = CSChat.Utils.Trim((info.firstname or '') .. ' ' .. (info.lastname or ''))
            if combined ~= '' then return combined end
        end
    elseif framework == 'esx' and ESX then
        local xPlayer = ESX.GetPlayerFromId(src)
        if xPlayer then
            if xPlayer.getName then
                local n = xPlayer.getName()
                if type(n) == 'string' and n ~= '' then
                    return n
                end
            end
            if xPlayer.get then
                local fn = xPlayer.get('firstName') or ''
                local ln = xPlayer.get('lastName') or ''
                local combined = CSChat.Utils.Trim(fn .. ' ' .. ln)
                if combined ~= '' then return combined end
            end
        end
    elseif framework == 'qbcore' and QBCore then
        local Player = QBCore.Functions.GetPlayer(src)
        if Player and Player.PlayerData and Player.PlayerData.charinfo then
            local info = Player.PlayerData.charinfo
            local combined = CSChat.Utils.Trim((info.firstname or '') .. ' ' .. (info.lastname or ''))
            if combined ~= '' then return combined end
        end
    end

    return fivemName
end

--- Get job badge table { name, label, color, bg } or nil
function CSChat.Bridge.GetJobBadge(src)
    if not initialized then initFramework() end

    local jobName, jobLabel, onDuty = nil, nil, true

    if framework == 'qbox' then
        local Player = getQboxPlayer(src)
        if Player and Player.PlayerData and Player.PlayerData.job then
            local job = Player.PlayerData.job
            jobName = job.name and job.name:lower() or nil
            jobLabel = job.label or job.name
            if job.onduty ~= nil then onDuty = job.onduty == true end
        end
    elseif framework == 'esx' and ESX then
        local xPlayer = ESX.GetPlayerFromId(src)
        if xPlayer and xPlayer.getJob then
            local job = xPlayer.getJob()
            if job then
                jobName = job.name and job.name:lower() or nil
                jobLabel = job.label or job.name
            end
        end
    elseif framework == 'qbcore' and QBCore then
        local Player = QBCore.Functions.GetPlayer(src)
        if Player and Player.PlayerData and Player.PlayerData.job then
            local job = Player.PlayerData.job
            jobName = job.name and job.name:lower() or nil
            jobLabel = job.label or job.name
            if job.onduty ~= nil then onDuty = job.onduty == true end
        end
    end

    if not jobName or jobName == '' then return nil end

    if Config.Jobs.showOnlyOnDuty and not onDuty then
        return nil
    end

    if Config.Jobs.hideUnemployed and Config.Jobs.hideList and Config.Jobs.hideList[jobName] then
        return nil
    end

    local style = Config.Jobs.styles and Config.Jobs.styles[jobName]
    if style then
        return {
            name = jobName,
            label = style.label or jobLabel:upper(),
            color = style.color,
            bg = style.bg
        }
    end

    local def = Config.Jobs.defaultStyle or { color = '#CBD5E1', bg = 'rgba(148, 163, 184, 0.12)' }
    return {
        name = jobName,
        label = (jobLabel or jobName):upper(),
        color = def.color,
        bg = def.bg
    }
end

--- Get framework group names assigned to player
function CSChat.Bridge.GetGroups(src)
    if not initialized then initFramework() end
    local groups = {}

    if framework == 'qbox' then
        -- Qbox uses ACE groups natively, plus optional HasPermission/HasGroup exports
        for i = 1, #CHECK_GROUPS do
            local g = CHECK_GROUPS[i]
            if IsPlayerAceAllowed(src, 'group.' .. g) or IsPlayerAceAllowed(src, g) then
                appendUnique(groups, g)
            else
                local okPerm, hasPerm = pcall(function()
                    return exports.qbx_core:HasPermission(src, g)
                end)
                if okPerm and hasPerm then
                    appendUnique(groups, g)
                else
                    local okGrp, hasGrp = pcall(function()
                        return exports.qbx_core:HasGroup(src, g)
                    end)
                    if okGrp and hasGrp then
                        appendUnique(groups, g)
                    end
                end
            end
        end
    elseif framework == 'esx' and ESX then
        local xPlayer = ESX.GetPlayerFromId(src)
        if xPlayer and xPlayer.getGroup then
            appendUnique(groups, xPlayer.getGroup())
        end
    elseif framework == 'qbcore' and QBCore then
        if QBCore.Functions and QBCore.Functions.GetPermission then
            local perms = QBCore.Functions.GetPermission(src)
            if type(perms) == 'table' then
                for k, v in pairs(perms) do
                    if v == true and type(k) == 'string' then
                        appendUnique(groups, k)
                    end
                end
            elseif type(perms) == 'string' then
                appendUnique(groups, perms)
            end
        end
        if QBCore.Functions and QBCore.Functions.HasPermission then
            for i = 1, #CHECK_GROUPS do
                local g = CHECK_GROUPS[i]
                local ok, has = pcall(QBCore.Functions.HasPermission, src, g)
                if ok and has then
                    appendUnique(groups, g)
                end
            end
        end
    end

    return groups
end

--- Safe delayed refresh helper
local function scheduleRefresh(playerId, delayMs)
    if not playerId or playerId <= 0 then return end
    SetTimeout(delayMs or 0, function()
        if GetPlayerName(playerId) then
            TriggerEvent('cs-chat:server:refreshPlayer', playerId)
        end
    end)
end

-- ESX lifecycle events
AddEventHandler('esx:playerLoaded', function(playerId)
    scheduleRefresh(playerId, 1200)
end)

AddEventHandler('esx:setJob', function(playerId)
    scheduleRefresh(playerId, 0)
end)

AddEventHandler('esx:setGroup', function(playerId)
    scheduleRefresh(playerId, 0)
end)

AddEventHandler('esx:playerLogout', function(playerId)
    if CSChat.Permissions then CSChat.Permissions.Clear(playerId) end
    scheduleRefresh(playerId, 200)
end)

-- QBCore & Qbox lifecycle events
AddEventHandler('QBCore:Server:OnPlayerLoaded', function()
    scheduleRefresh(source, 1200)
end)

AddEventHandler('QBCore:Server:OnJobUpdate', function(src)
    scheduleRefresh(src or source, 0)
end)

AddEventHandler('QBCore:Server:OnPlayerUnload', function(src)
    local playerId = src or source
    if CSChat.Permissions then CSChat.Permissions.Clear(playerId) end
    scheduleRefresh(playerId, 200)
end)

-- Native Qbox events
AddEventHandler('qbx_core:server:onJobUpdate', function(src)
    scheduleRefresh(src or source, 0)
end)

AddEventHandler('qbx_core:server:onSetDuty', function(src)
    scheduleRefresh(src or source, 0)
end)

AddEventHandler('qbx_core:server:onGroupUpdate', function(src)
    scheduleRefresh(src or source, 0)
end)
