Locales = Locales or {}

Locales['de'] = {
    -- System labels
    system_name = 'SYSTEM',
    announce_name = 'ANKÜNDIGUNG',
    staff_tag = 'TEAM',
    ooc_tag = 'OOC',
    looc_tag = 'LOOC',
    local_tag = 'LOKAL',
    me_tag = 'ME',
    do_tag = 'DO',
    pm_in = 'PN VON',
    pm_out = 'PN AN',

    -- Command descriptions & arg hints
    cmd_ooc_desc = 'Globale Out-of-Character-Nachricht senden',
    cmd_ooc_arg = 'nachricht',
    cmd_looc_desc = 'Lokale Out-of-Character-Nachricht senden',
    cmd_looc_arg = 'nachricht',
    cmd_me_desc = 'Eine Aktion deines Charakters beschreiben',
    cmd_me_arg = 'aktion',
    cmd_do_desc = 'Zustand oder Umgebung beschreiben',
    cmd_do_arg = 'beschreibung',
    cmd_pm_desc = 'Eine private Nachricht an einen Spieler senden',
    cmd_pm_arg_id = 'id',
    cmd_pm_arg_msg = 'nachricht',
    cmd_reply_desc = 'Auf die letzte private Nachricht antworten',
    cmd_reply_arg = 'nachricht',
    cmd_sc_desc = 'Eine Nachricht in den Team-Chat senden',
    cmd_sc_arg = 'nachricht',
    cmd_announce_desc = 'Eine serverweite Ankündigung senden',
    cmd_announce_arg = 'nachricht',
    cmd_clear_desc = 'Eigenen Chatverlauf leeren',
    cmd_clearall_desc = 'Chat für alle Spieler leeren (Team)',
    cmd_chat_desc = 'Chat-Einstellungen öffnen',

    -- Errors & feedback
    err_no_permission = 'Du hast keine Berechtigung für diesen Befehl.',
    err_empty_message = 'Die Nachricht darf nicht leer sein.',
    err_too_long = 'Die Nachricht überschreitet das Limit von %d Zeichen.',
    err_invalid_target = 'Spieler-ID %s wurde nicht gefunden oder ist offline.',
    err_pm_self = 'Du kannst dir selbst keine private Nachricht senden.',
    err_no_reply = 'Keine aktuelle private Nachricht zum Antworten.',
    err_usage_pm = 'Verwendung: /pm <id> <nachricht>',
    err_spam_rate = 'Langsamer — du sendest Nachrichten zu schnell.',
    err_spam_duplicate = 'Bitte wiederhole dieselbe Nachricht nicht.',
    err_spam_muted = 'Du bist wegen Spam noch %d Sekunden stummgeschaltet.',
    err_spam_auto_muted = 'Du wurdest wegen Spam für %d Sekunden stummgeschaltet.',
    err_blocked_word = 'Deine Nachricht wurde vom Chatfilter blockiert.',
    err_blocked_url = 'Links sind im Chat nicht erlaubt.',
    err_channel_denied = 'Du hast keinen Zugriff auf diesen Kanal.',

    -- Info notices
    info_chat_cleared = 'Dein Chatverlauf wurde geleert.',
    info_chat_cleared_all = 'Der Chat wurde von %s geleert.',
    info_pm_sent = 'Private Nachricht gesendet.',

    -- Keybind labels
    keybind_open = 'Chat öffnen',
    keybind_command = 'Chat-Befehl öffnen',
    keybind_cursor = 'Chat-Mauszeiger umschalten'
}
