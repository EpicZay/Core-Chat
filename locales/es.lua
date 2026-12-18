Locales = Locales or {}

Locales['es'] = {
    -- System labels
    system_name = 'SISTEMA',
    announce_name = 'ANUNCIO',
    staff_tag = 'STAFF',
    ooc_tag = 'OOC',
    looc_tag = 'LOOC',
    local_tag = 'LOCAL',
    me_tag = 'ME',
    do_tag = 'DO',
    pm_in = 'MP DE',
    pm_out = 'MP A',

    -- Command descriptions & arg hints
    cmd_ooc_desc = 'Enviar un mensaje fuera de rol global',
    cmd_ooc_arg = 'mensaje',
    cmd_looc_desc = 'Enviar un mensaje fuera de rol local',
    cmd_looc_arg = 'mensaje',
    cmd_me_desc = 'Describir una acción de tu personaje',
    cmd_me_arg = 'acción',
    cmd_do_desc = 'Describir el estado o el entorno',
    cmd_do_arg = 'descripción',
    cmd_pm_desc = 'Enviar un mensaje privado a un jugador',
    cmd_pm_arg_id = 'id',
    cmd_pm_arg_msg = 'mensaje',
    cmd_reply_desc = 'Responder al último mensaje privado',
    cmd_reply_arg = 'mensaje',
    cmd_sc_desc = 'Enviar un mensaje al chat del staff',
    cmd_sc_arg = 'mensaje',
    cmd_announce_desc = 'Enviar un anuncio a todo el servidor',
    cmd_announce_arg = 'mensaje',
    cmd_clear_desc = 'Limpiar tu historial de chat',
    cmd_clearall_desc = 'Limpiar el chat para todos los jugadores (staff)',
    cmd_chat_desc = 'Abrir configuración del chat',

    -- Errors & feedback
    err_no_permission = 'No tienes permiso para usar este comando.',
    err_empty_message = 'El mensaje no puede estar vacío.',
    err_too_long = 'El mensaje supera el máximo de %d caracteres.',
    err_invalid_target = 'No se encontró al jugador ID %s o está desconectado.',
    err_pm_self = 'No puedes enviarte un mensaje privado a ti mismo.',
    err_no_reply = 'No hay ningún mensaje privado reciente para responder.',
    err_usage_pm = 'Uso: /pm <id> <mensaje>',
    err_spam_rate = 'Más despacio — estás enviando mensajes demasiado rápido.',
    err_spam_duplicate = 'Evita repetir el mismo mensaje.',
    err_spam_muted = 'Estás silenciado temporalmente por %d segundos más.',
    err_spam_auto_muted = 'Has sido silenciado durante %d segundos por spam.',
    err_blocked_word = 'Tu mensaje fue bloqueado por el filtro.',
    err_blocked_url = 'No se permiten enlaces en el chat.',
    err_channel_denied = 'No tienes acceso a este canal.',

    -- Info notices
    info_chat_cleared = 'Tu historial de chat ha sido limpiado.',
    info_chat_cleared_all = 'El chat fue limpiado por %s.',
    info_pm_sent = 'Mensaje privado enviado.',

    -- Keybind labels
    keybind_open = 'Abrir chat',
    keybind_command = 'Abrir comando en chat',
    keybind_cursor = 'Alternar cursor del chat'
}
