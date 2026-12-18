CSChat = CSChat or {}
CSChat.HeadText = {}

local activeTexts = {}  -- [serverId] = { { text, type, expiresAt } }
local threadRunning = false

local function draw3DText(coords, text, color, scale, font)
    local onScreen, sx, sy = World3dToScreen2d(coords.x, coords.y, coords.z)
    if not onScreen then return end

    SetTextScale(scale, scale)
    SetTextFont(font)
    SetTextProportional(true)
    SetTextColour(color.r, color.g, color.b, color.a)
    SetTextCentre(true)
    SetTextOutline()

    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(sx, sy)
end

local function ensureLoop()
    if threadRunning then return end
    threadRunning = true

    CreateThread(function()
        while threadRunning do
            local now = GetGameTimer()
            local hasAny = false
            local myPed = PlayerPedId()
            local myCoords = GetEntityCoords(myPed)
            local cfg = Config.HeadText
            local maxDist = cfg.maxDistance or 16.0
            local zBase = cfg.zOffset or 1.05

            for serverId, entries in pairs(activeTexts) do
                -- Prune expired entries
                local kept = {}
                for i = 1, #entries do
                    if entries[i].expiresAt > now then
                        kept[#kept + 1] = entries[i]
                    end
                end

                if #kept == 0 then
                    activeTexts[serverId] = nil
                else
                    activeTexts[serverId] = kept
                    hasAny = true

                    local playerIdx = GetPlayerFromServerId(serverId)
                    if playerIdx and playerIdx ~= -1 then
                        local ped = GetPlayerPed(playerIdx)
                        if ped and ped ~= 0 and DoesEntityExist(ped) then
                            local pedCoords = GetEntityCoords(ped)
                            if #(myCoords - pedCoords) <= maxDist then
                                for i = 1, #kept do
                                    local item = kept[i]
                                    local offset = (i - 1) * 0.14
                                    local remaining = item.expiresAt - now
                                    local alphaFactor = remaining < 700 and (remaining / 700) or 1.0
                                    local baseColor = (item.type == 'do') and cfg.doColor or cfg.meColor
                                    local color = {
                                        r = baseColor.r,
                                        g = baseColor.g,
                                        b = baseColor.b,
                                        a = math.floor(baseColor.a * alphaFactor)
                                    }
                                    local prefix = (item.type == 'do') and (cfg.doPrefix or '') or (cfg.mePrefix or '* ')
                                    draw3DText(
                                        vector3(pedCoords.x, pedCoords.y, pedCoords.z + zBase + offset),
                                        prefix .. item.text,
                                        color,
                                        cfg.scale or 0.34,
                                        cfg.font or 4
                                    )
                                end
                            end
                        end
                    end
                end
            end

            if not hasAny then
                threadRunning = false
                break
            end
            Wait(0)
        end
    end)
end

RegisterNetEvent(CSChat.Events.ShowHeadText, function(serverId, kind, text)
    if not Config.HeadText.enabled then return end
    if type(text) ~= 'string' or text == '' then return end

    local clean = CSChat.Utils.StripColorCodes(text)
    local maxChars = Config.HeadText.maxChars or 110
    if #clean > maxChars then
        clean = clean:sub(1, maxChars - 3) .. '...'
    end

    local list = activeTexts[serverId]
    if not list then
        list = {}
        activeTexts[serverId] = list
    end

    -- Stack at most 3 recent entries above the player's head
    table.insert(list, 1, {
        text = clean,
        type = kind == 'do' and 'do' or 'me',
        expiresAt = GetGameTimer() + (Config.HeadText.duration or 6500)
    })
    while #list > 3 do
        table.remove(list)
    end

    ensureLoop()
end)
