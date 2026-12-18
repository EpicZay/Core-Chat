Config = {}

-- Framework Integration: 'auto' | 'standalone' | 'esx' | 'qbcore' | 'qbox' (also accepts 'qbbox' / 'qbx' / 'qb')
-- 'auto' detects qbx_core (Qbox), qb-core (QBCore), or es_extended (ESX), otherwise uses standalone.
Config.Framework = 'auto'

-- Active locale file in locales/
Config.Locale = 'en'

-- Enable verbose server/client debug prints
Config.Debug = false

-- Keybindings (registered via RegisterKeyMapping so players can rebind in GTA settings)
Config.OpenKey = 't'
Config.CommandKey = 'slash' -- Opens chat directly with "/" prefilled; set to false to disable

-- Mouse Cursor Behavior
-- true  -> Mouse unlocks automatically when chat opens (great for clicking tabs, emojis, settings)
-- false -> Keyboard-only when chat opens; press CursorToggleKey (or run /chatcursor) to toggle mouse
Config.UnlockMouse = true
Config.CursorToggleKey = 'f2' -- Keybind to toggle cursor while chat is open; set to false to disable

-- Default user preferences (players can override these individually in the Settings panel)
Config.Defaults = {
    position = 'top-left',        -- 'top-left' | 'top-right' | 'bottom-left' | 'bottom-right'
    accentColor = '#5B8DEF',      -- Hex accent color
    opacity = 0.86,               -- Panel background opacity (0.35 - 1.0)
    fontSize = 13,                -- Base font size in px (11 - 17)
    chatWidth = 440,              -- Panel width in px (320 - 620)
    chatHeight = 310,             -- Expanded message area max height in px (200 - 520)
    messageDuration = 8,          -- Seconds before idle messages fade out (3 - 30, or 0 to never fade)
    maxMessages = 100,            -- Max DOM messages kept per view (30 - 250)
    compactMode = false,          -- Tighter vertical padding for dense feeds
    showTimestamps = true,        -- Show HH:MM timestamps
    showIds = true,               -- Show [ID] tags on player messages
    showJobs = true,              -- Show job labels (ESX/QBCore or custom)
    showRoles = true,             -- Show staff/VIP role badges
    showDistanceTag = false,      -- Show proximity distance tag (e.g. "8m") on local messages
    soundEnabled = true,          -- Subtle chime on mentions / PMs / staff chat
    soundVolume = 0.35,           -- Chime volume (0.0 - 1.0)
    soundOnMessage = false,       -- Subtle tick on every incoming message in active channel
    animateMessages = true,       -- Smooth entrance/exit animations
    mentionHighlight = true,      -- Highlight messages that @mention you
    fadeOutWhenIdle = true,       -- Automatically fade messages after messageDuration
    offsetX = 20,                 -- Horizontal margin from screen edge (px)
    offsetY = 20                  -- Vertical margin from screen edge (px)
}

-- Refined accent color presets shown in the Settings panel
Config.AccentPresets = {
    { name = 'Slate Blue', value = '#5B8DEF' },
    { name = 'Emerald',    value = '#34C78A' },
    { name = 'Teal',       value = '#2FB8C6' },
    { name = 'Amber',      value = '#E6A23C' },
    { name = 'Crimson',    value = '#E05D5D' },
    { name = 'Violet',     value = '#8E74F7' },
    { name = 'Silver',     value = '#9EA7B3' }
}

-- Chat Channels (order determines tab order)
-- sendMode: 'proximity' | 'ooc' | 'looc' | 'me' | 'do' | 'staff' | 'pm' | 'global'
-- permission: nil (everyone) or permission key checked by server/permissions.lua (e.g. 'staff')
Config.Channels = {
    {
        id = 'all',
        label = 'All',
        shortLabel = 'ALL',
        color = '#5B8DEF',
        defaultSend = 'proximity', -- Plain text typed in "All" uses proximity chat
        placeholder = 'Say something nearby, or type / for commands...',
        description = 'Combined feed of messages you can see',
        canClose = false,
        readOnly = false
    },
    {
        id = 'local',
        label = 'Local',
        shortLabel = 'LOC',
        color = '#A8B3C5',
        defaultSend = 'proximity',
        placeholder = 'Speak to nearby players...',
        description = 'In-character proximity chat',
        canClose = false,
        readOnly = false
    },
    {
        id = 'ooc',
        label = 'OOC',
        shortLabel = 'OOC',
        color = '#63B3ED',
        defaultSend = 'ooc',
        placeholder = 'Out-of-character message...',
        description = 'Global out-of-character chat',
        canClose = false,
        readOnly = false
    },
    {
        id = 'rp',
        label = 'RP',
        shortLabel = 'RP',
        color = '#C084FC',
        defaultSend = 'me',
        placeholder = 'Describe your character action (/me)...',
        description = 'Roleplay actions (/me and /do)',
        canClose = false,
        readOnly = false
    },
    {
        id = 'pm',
        label = 'PM',
        shortLabel = 'PM',
        color = '#34C78A',
        defaultSend = 'pm',
        placeholder = 'Use /pm <id> <msg> or /r <msg> to reply...',
        description = 'Private direct messages',
        canClose = false,
        readOnly = false
    },
    {
        id = 'staff',
        label = 'Staff',
        shortLabel = 'STF',
        color = '#F59E0B',
        defaultSend = 'staff',
        placeholder = 'Staff-only message...',
        description = 'Private staff coordination channel',
        permission = 'staff',
        canClose = false,
        readOnly = false
    }
}

-- Proximity & Routing Bucket configuration
Config.Proximity = {
    enabled = true,
    defaultDistance = 20.0,     -- Standard local chat radius
    loocDistance = 20.0,        -- Local OOC (/looc) radius
    meDistance = 18.0,          -- /me radius
    doDistance = 18.0,          -- /do radius
    bucketIsolated = true,      -- Only players in the same Routing Bucket hear proximity chat
    allowGlobalOOC = true,      -- If false, /ooc behaves like /looc
    showDistanceTag = true      -- Server includes rounded distance (in meters) for client preference
}

-- Optional floating 3D /me & /do text above players (zero idle CPU — runs ONLY while text is active)
Config.HeadText = {
    enabled = true,
    duration = 6500,            -- Milliseconds displayed
    maxDistance = 16.0,         -- Distance at which text is visible
    mePrefix = '* ',
    doPrefix = '',
    meColor = { r = 192, g = 132, b = 252, a = 240 },
    doColor = { r = 94,  g = 234, b = 212, a = 240 },
    maxChars = 110,
    font = 4,
    scale = 0.34,
    zOffset = 1.05
}

-- Role Badges (checked in descending priority; first match becomes primary badge)
-- Matches can use:
--   ace       = 'cschat.owner'        (IsPlayerAceAllowed)
--   groups    = { 'superadmin' }      (ESX group / QBCore permission)
--   licenses  = { 'license:...' }     (Exact identifier match)
--   permissions = { 'staff', ... }    (Capability flags used by commands & channels)
Config.Roles = {
    {
        id = 'owner',
        label = 'OWNER',
        priority = 100,
        color = '#FCA5A5',
        bg = 'rgba(239, 68, 68, 0.16)',
        border = 'rgba(239, 68, 68, 0.32)',
        ace = 'cschat.owner',
        groups = { 'owner', 'superadmin', 'god' },
        licenses = {},
        permissions = { 'staff', 'announce', 'clearall', 'bypass_spam', 'mute' }
    },
    {
        id = 'admin',
        label = 'ADMIN',
        priority = 80,
        color = '#FCD34D',
        bg = 'rgba(245, 158, 11, 0.15)',
        border = 'rgba(245, 158, 11, 0.30)',
        ace = 'cschat.admin',
        groups = { 'admin' },
        licenses = {},
        permissions = { 'staff', 'announce', 'clearall', 'bypass_spam', 'mute' }
    },
    {
        id = 'mod',
        label = 'MOD',
        priority = 60,
        color = '#93C5FD',
        bg = 'rgba(59, 130, 246, 0.15)',
        border = 'rgba(59, 130, 246, 0.30)',
        ace = 'cschat.mod',
        groups = { 'mod', 'moderator' },
        licenses = {},
        permissions = { 'staff', 'clearall', 'bypass_spam' }
    },
    {
        id = 'support',
        label = 'SUPPORT',
        priority = 40,
        color = '#6EE7B7',
        bg = 'rgba(16, 185, 129, 0.14)',
        border = 'rgba(16, 185, 129, 0.28)',
        ace = 'cschat.support',
        groups = { 'helper', 'support' },
        licenses = {},
        permissions = { 'staff' }
    },
    {
        id = 'vip',
        label = 'VIP',
        priority = 20,
        color = '#D8B4FE',
        bg = 'rgba(168, 85, 247, 0.14)',
        border = 'rgba(168, 85, 247, 0.28)',
        ace = 'cschat.vip',
        groups = { 'vip' },
        licenses = {},
        permissions = {}
    }
}

-- Job Labels & Styling (used when ESX/QBCore/Qbox provides player job; hides 'unemployed' by default)
Config.Jobs = {
    hideUnemployed = true,
    showOnlyOnDuty = false, -- QBCore/Qbox: set true to only show job badge when player is on duty
    hideList = { unemployed = true, none = true, civ = true },
    styles = {
        police    = { label = 'LSPD',     color = '#60A5FA', bg = 'rgba(59, 130, 246, 0.14)' },
        bcso      = { label = 'BCSO',     color = '#FBBF24', bg = 'rgba(245, 158, 11, 0.14)' },
        sheriff   = { label = 'SHERIFF',  color = '#FBBF24', bg = 'rgba(245, 158, 11, 0.14)' },
        ambulance = { label = 'EMS',      color = '#F87171', bg = 'rgba(239, 68, 68, 0.14)' },
        ems       = { label = 'EMS',      color = '#F87171', bg = 'rgba(239, 68, 68, 0.14)' },
        mechanic  = { label = 'MECH',     color = '#FB923C', bg = 'rgba(249, 115, 22, 0.14)' },
        taxi      = { label = 'TAXI',     color = '#FACC15', bg = 'rgba(234, 179, 8, 0.14)' },
        doj       = { label = 'DOJ',      color = '#C4B5FD', bg = 'rgba(139, 92, 246, 0.14)' },
        realestate = { label = 'REALTY',  color = '#5EEAD4', bg = 'rgba(20, 184, 166, 0.14)' },
        cardealer = { label = 'DEALER',   color = '#A7F3D0', bg = 'rgba(16, 185, 129, 0.14)' }
    },
    defaultStyle = {
        color = '#CBD5E1',
        bg = 'rgba(148, 163, 184, 0.12)'
    }
}

-- Name Display Source
-- 'character' -> Uses ESX/QBCore/Qbox character firstname lastname when available, else Steam/FiveM name
-- 'fivem'     -> Always uses GetPlayerName(source)
Config.NameSource = 'character'

-- Built-in Commands (set enabled = false to disable any command)
Config.Commands = {
    ooc = {
        enabled = true,
        name = 'ooc',
        aliases = { 'g' },
        cooldownMs = 1500
    },
    looc = {
        enabled = true,
        name = 'looc',
        aliases = { 'b' },
        cooldownMs = 1000
    },
    me = {
        enabled = true,
        name = 'me',
        aliases = {},
        cooldownMs = 1000
    },
    ['do'] = {
        enabled = true,
        name = 'do',
        aliases = {},
        cooldownMs = 1000
    },
    pm = {
        enabled = true,
        name = 'pm',
        aliases = { 'w', 'msg', 'whisper' },
        cooldownMs = 750
    },
    reply = {
        enabled = true,
        name = 'r',
        aliases = { 'reply' },
        cooldownMs = 750
    },
    staff = {
        enabled = true,
        name = 'sc',
        aliases = { 'staff', 'a' },
        permission = 'staff',
        cooldownMs = 500
    },
    announce = {
        enabled = true,
        name = 'announce',
        aliases = { 'ann' },
        permission = 'announce',
        cooldownMs = 2000
    },
    clear = {
        enabled = true,
        name = 'clear',
        aliases = { 'cls' }
    },
    clearall = {
        enabled = true,
        name = 'clearall',
        aliases = {},
        permission = 'clearall'
    },
    chatsettings = {
        enabled = true,
        name = 'chat',
        aliases = { 'chatsettings' }
    }
}

-- Server-side Anti-Spam & Rate Limiting
Config.AntiSpam = {
    enabled = true,
    maxMessages = 5,            -- Max messages allowed within windowSeconds
    windowSeconds = 6,          -- Sliding window length
    minIntervalMs = 550,        -- Minimum ms between two messages
    duplicateCooldown = 8,      -- Seconds before identical message is allowed again
    maxMessageLength = 260,     -- Hard cap (characters) enforced server-side
    violationsBeforeMute = 3,   -- Consecutive spam hits before temporary mute
    muteDurationSeconds = 20,   -- Temporary auto-mute length
    bypassPermission = 'bypass_spam'
}

-- Server-side Input Sanitization
Config.Sanitizer = {
    stripHtml = true,           -- Escapes/strips HTML tags to prevent injection
    stripControlChars = true,   -- Removes control characters, zero-width spam, bidi overrides
    collapseWhitespace = true,  -- Normalizes excessive spaces/newlines
    blockUrls = false,          -- Set true to replace or block external URLs
    urlWhitelist = {            -- Domains allowed when blockUrls = true
        'discord.gg',
        'youtube.com'
    },
    badWordsFilter = false,     -- Enable profanity filter
    badWordsAction = 'censor',  -- 'censor' (replace with ***) | 'block' (reject message)
    badWords = {
        -- Add lowercase terms here
    }
}

-- Player Mentions (@id or @firstname)
Config.Mentions = {
    enabled = true,
    maxPerMessage = 3,
    syncIntervalSeconds = 10,   -- How often server pushes compact player list updates (only when changed!)
    autocompleteMax = 8
}

-- Backwards Compatibility & Command Discovery
Config.Compatibility = {
    legacyChatMessageEvent = true,  -- Emit standard `chatMessage` server event for legacy scripts
    enableColorCodes = true,        -- Parse FiveM ^0-^9, ^*, ^_, ^~, ^r, ^#rrggbb codes
    enableMarkdown = true,          -- Parse **bold**, *italic*, `code` safely
    syncServerCommands = true,      -- Auto-register existing server commands for autocomplete
    ignoreCommandPrefixes = {       -- Hide internal/admin-only noise prefixes from general autocomplete
        '_',
        '+' ,
        '-',
        'cschat_'
    },
    blockDefaultChatJoinQuit = false
}

-- Optional Discord Webhook logging (leave empty '' to disable)
Config.Logging = {
    console = false,
    webhook = '',               -- Discord webhook URL
    logChannels = {
        staff = true,
        announce = true,
        pm = false,
        ooc = false,
        proximity = false,
        automute = true
    }
}
