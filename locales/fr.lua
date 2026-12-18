Locales = Locales or {}

Locales['fr'] = {
    -- System labels
    system_name = 'SYSTÈME',
    announce_name = 'ANNONCE',
    staff_tag = 'STAFF',
    ooc_tag = 'HRP',
    looc_tag = 'LHRP',
    local_tag = 'LOCAL',
    me_tag = 'ME',
    do_tag = 'DO',
    pm_in = 'MP DE',
    pm_out = 'MP À',

    -- Command descriptions & arg hints
    cmd_ooc_desc = 'Envoyer un message hors-RP global',
    cmd_ooc_arg = 'message',
    cmd_looc_desc = 'Envoyer un message hors-RP local',
    cmd_looc_arg = 'message',
    cmd_me_desc = 'Décrire une action de votre personnage',
    cmd_me_arg = 'action',
    cmd_do_desc = 'Décrire votre état ou l\'environnement',
    cmd_do_arg = 'description',
    cmd_pm_desc = 'Envoyer un message privé à un joueur',
    cmd_pm_arg_id = 'id',
    cmd_pm_arg_msg = 'message',
    cmd_reply_desc = 'Répondre au dernier message privé',
    cmd_reply_arg = 'message',
    cmd_sc_desc = 'Envoyer un message au chat staff',
    cmd_sc_arg = 'message',
    cmd_announce_desc = 'Diffuser une annonce serveur',
    cmd_announce_arg = 'message',
    cmd_clear_desc = 'Effacer votre historique de chat',
    cmd_clearall_desc = 'Effacer le chat pour tous les joueurs (staff)',
    cmd_chat_desc = 'Ouvrir les paramètres du chat',

    -- Errors & feedback
    err_no_permission = 'Vous n\'avez pas la permission d\'utiliser cette commande.',
    err_empty_message = 'Le message ne peut pas être vide.',
    err_too_long = 'Le message dépasse la limite de %d caractères.',
    err_invalid_target = 'Le joueur ID %s est introuvable ou hors ligne.',
    err_pm_self = 'Vous ne pouvez pas vous envoyer un message privé.',
    err_no_reply = 'Aucun message privé récent auquel répondre.',
    err_usage_pm = 'Utilisation : /pm <id> <message>',
    err_spam_rate = 'Ralentissez — vous envoyez des messages trop vite.',
    err_spam_duplicate = 'Veuillez éviter de répéter le même message.',
    err_spam_muted = 'Vous êtes temporairement muet pour encore %d secondes.',
    err_spam_auto_muted = 'Vous avez été rendu muet pendant %d secondes pour spam.',
    err_blocked_word = 'Votre message a été bloqué par le filtre.',
    err_blocked_url = 'Les liens ne sont pas autorisés dans le chat.',
    err_channel_denied = 'Vous n\'avez pas accès à ce canal.',

    -- Info notices
    info_chat_cleared = 'Votre historique de chat a été effacé.',
    info_chat_cleared_all = 'Le chat a été effacé par %s.',
    info_pm_sent = 'Message privé envoyé.',

    -- Keybind labels
    keybind_open = 'Ouvrir le chat',
    keybind_command = 'Ouvrir une commande chat',
    keybind_cursor = 'Afficher/masquer le curseur du chat'
}
