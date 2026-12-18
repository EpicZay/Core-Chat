CSChat = CSChat or {}
CSChat.ClientBridge = {}

local framework = 'standalone'

CreateThread(function()
    framework = CSChat.Utils.DetectFramework()
    CSChat.Utils.Debug('Client framework detected:', framework)
end)

function CSChat.ClientBridge.GetFramework()
    return framework
end
