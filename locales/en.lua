Locales = Locales or {}

Locales['en'] = {
    -- System labels
    system_name = 'SYSTEM',
    announce_name = 'ANNOUNCEMENT',
    staff_tag = 'STAFF',
    ooc_tag = 'OOC',
    looc_tag = 'LOOC',
    local_tag = 'LOCAL',
    me_tag = 'ME',
    do_tag = 'DO',
    pm_in = 'PM FROM',
    pm_out = 'PM TO',

    -- Command descriptions & arg hints
    cmd_ooc_desc = 'Send a global out-of-character message',
    cmd_ooc_arg = 'message',
    cmd_looc_desc = 'Send a local out-of-character message',
    cmd_looc_arg = 'message',
    cmd_me_desc = 'Describe an action your character performs',
    cmd_me_arg = 'action',
    cmd_do_desc = 'Describe your character state or environment',
    cmd_do_arg = 'description',
    cmd_pm_desc = 'Send a private message to a player',
    cmd_pm_arg_id = 'id',
    cmd_pm_arg_msg = 'message',
    cmd_reply_desc = 'Reply to your last private message',
    cmd_reply_arg = 'message',
    cmd_sc_desc = 'Send a message to staff chat',
    cmd_sc_arg = 'message',
    cmd_announce_desc = 'Broadcast a server-wide announcement',
    cmd_announce_arg = 'message',
    cmd_clear_desc = 'Clear your personal chat history',
    cmd_clearall_desc = 'Clear chat for all players (staff)',
    cmd_chat_desc = 'Open chat appearance settings',

    -- Errors & feedback
    err_no_permission = 'You do not have permission to use this command.',
    err_empty_message = 'Message cannot be empty.',
    err_too_long = 'Message exceeds the maximum length of %d characters.',
    err_invalid_target = 'Player ID %s was not found or is offline.',
    err_pm_self = 'You cannot send a private message to yourself.',
    err_no_reply = 'No recent private message to reply to.',
    err_usage_pm = 'Usage: /pm <id> <message>',
    err_spam_rate = 'Slow down — you are sending messages too fast.',
    err_spam_duplicate = 'Please avoid repeating the same message.',
    err_spam_muted = 'You are temporarily muted for %d more seconds due to spam.',
    err_spam_auto_muted = 'You have been muted for %d seconds for spamming.',
    err_blocked_word = 'Your message was blocked by the chat filter.',
    err_blocked_url = 'Links are not permitted in chat.',
    err_channel_denied = 'You do not have access to this channel.',

    -- Info notices
    info_chat_cleared = 'Your chat history has been cleared.',
    info_chat_cleared_all = 'Chat has been cleared by %s.',
    info_pm_sent = 'Private message sent.',

    -- Keybind labels
    keybind_open = 'Open Chat',
    keybind_command = 'Open Chat Command',
    keybind_cursor = 'Toggle Chat Mouse Cursor'
}
