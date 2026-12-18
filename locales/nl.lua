Locales = Locales or {}

Locales['nl'] = {
    -- System labels
    system_name = 'SYSTEEM',
    announce_name = 'AANKONDIGING',
    staff_tag = 'STAFF',
    ooc_tag = 'OOC',
    looc_tag = 'LOOC',
    local_tag = 'LOKAAL',
    me_tag = 'ME',
    do_tag = 'DO',
    pm_in = 'PM VAN',
    pm_out = 'PM AAN',

    -- Command descriptions & arg hints
    cmd_ooc_desc = 'Stuur een globaal out-of-character bericht',
    cmd_ooc_arg = 'bericht',
    cmd_looc_desc = 'Stuur een lokaal out-of-character bericht',
    cmd_looc_arg = 'bericht',
    cmd_me_desc = 'Beschrijf een actie van je personage',
    cmd_me_arg = 'actie',
    cmd_do_desc = 'Beschrijf je status of omgeving',
    cmd_do_arg = 'beschrijving',
    cmd_pm_desc = 'Stuur een privébericht naar een speler',
    cmd_pm_arg_id = 'id',
    cmd_pm_arg_msg = 'bericht',
    cmd_reply_desc = 'Beantwoord je laatste privébericht',
    cmd_reply_arg = 'bericht',
    cmd_sc_desc = 'Stuur een bericht naar de staffchat',
    cmd_sc_arg = 'bericht',
    cmd_announce_desc = 'Stuur een aankondiging naar heel de server',
    cmd_announce_arg = 'bericht',
    cmd_clear_desc = 'Wis je persoonlijke chatgeschiedenis',
    cmd_clearall_desc = 'Wis de chat voor alle spelers (staff)',
    cmd_chat_desc = 'Open chatinstellingen',

    -- Errors & feedback
    err_no_permission = 'Je hebt geen toestemming voor dit commando.',
    err_empty_message = 'Het bericht mag niet leeg zijn.',
    err_too_long = 'Het bericht overschrijdt de limiet van %d tekens.',
    err_invalid_target = 'Speler ID %s is niet gevonden of offline.',
    err_pm_self = 'Je kunt geen privébericht naar jezelf sturen.',
    err_no_reply = 'Geen recent privébericht om te beantwoorden.',
    err_usage_pm = 'Gebruik: /pm <id> <bericht>',
    err_spam_rate = 'Rustig aan — je stuurt berichten te snel.',
    err_spam_duplicate = 'Herhaal hetzelfde bericht niet.',
    err_spam_muted = 'Je bent tijdelijk gedempt voor nog %d seconden.',
    err_spam_auto_muted = 'Je bent %d seconden gedempt wegens spam.',
    err_blocked_word = 'Je bericht is geblokkeerd door het filter.',
    err_blocked_url = 'Links zijn niet toegestaan in de chat.',
    err_channel_denied = 'Je hebt geen toegang tot dit kanaal.',

    -- Info notices
    info_chat_cleared = 'Je chatgeschiedenis is gewist.',
    info_chat_cleared_all = 'De chat is gewist door %s.',
    info_pm_sent = 'Privébericht verzonden.',

    -- Keybind labels
    keybind_open = 'Chat openen',
    keybind_command = 'Chatcommando openen',
    keybind_cursor = 'Chatmuiscursor wisselen'
}
