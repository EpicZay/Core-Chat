CSChat = CSChat or {}

CSChat.Events = {
    -- Internal client <-> server events
    SendMessage       = 'cs-chat:server:sendMessage',
    ReceiveMessage    = 'cs-chat:client:receiveMessage',
    ClearAll          = 'cs-chat:client:clearAll',
    SyncPlayers       = 'cs-chat:client:syncPlayers',
    SyncPermissions   = 'cs-chat:client:syncPermissions',
    SyncCommands      = 'cs-chat:client:syncCommands',
    RequestInit       = 'cs-chat:server:requestInit',
    ShowHeadText      = 'cs-chat:client:showHeadText',
    OpenSettings      = 'cs-chat:client:openSettings',
    ClientClear       = 'cs-chat:client:clearLocal',

    -- Standard FiveM chat compatibility events
    AddMessage        = 'chat:addMessage',
    AddTemplate       = 'chat:addTemplate',
    AddSuggestion     = 'chat:addSuggestion',
    AddSuggestions    = 'chat:addSuggestions',
    RemoveSuggestion  = 'chat:removeSuggestion',
    Clear             = 'chat:clear',
    AddMode           = 'chat:addMode',
    RemoveMode        = 'chat:removeMode',
    ChatInit          = 'chat:init',
    LegacyChatMessage = 'chatMessage',
    LegacyEntered     = '_chat:messageEntered'
}

CSChat.KvpPrefix = 'cs_chat_'
CSChat.Version = '1.0.0'
