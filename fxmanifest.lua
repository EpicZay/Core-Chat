fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'cs-chat'
author 'Core Solutions'
description 'Core Solutions Chat — Modern, configurable, zero-idle-overhead custom chat system for FiveM'
version '1.0.0'

-- Enables drop-in compatibility with resources depending on or exporting from "chat"
provide 'chat'

ui_page 'web/index.html'

files {
    'web/index.html',
    'web/styles/tokens.css',
    'web/styles/main.css',
    'web/styles/components.css',
    'web/js/sanitizer.js',
    'web/js/sound.js',
    'web/js/emojis.js',
    'web/js/state.js',
    'web/js/ui.js',
    'web/js/components.js',
    'web/js/app.js'
}

shared_scripts {
    'config.lua',
    'locales/*.lua',
    'shared/constants.lua',
    'shared/utils.lua'
}

server_scripts {
    'bridge/server.lua',
    'server/sanitizer.lua',
    'server/permissions.lua',
    'server/antispam.lua',
    'server/commands.lua',
    'server/main.lua'
}

client_scripts {
    'bridge/client.lua',
    'client/preferences.lua',
    'client/suggestions.lua',
    'client/headtext.lua',
    'client/main.lua'
}
