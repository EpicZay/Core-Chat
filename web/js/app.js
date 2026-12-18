/* ==========================================================================
   Core Solutions Chat — Main Application & FiveM NUI Bridge
   ========================================================================== */

(() => {
    const S = CSChat.State;
    const UI = CSChat.UI;
    const C = CSChat.Components;
    const isFiveM = typeof window.GetParentResourceName === 'function';
    const resourceName = isFiveM ? window.GetParentResourceName() : 'cs-chat';

    function postNui(endpoint, payload = {}) {
        if (!isFiveM) return Promise.resolve({ ok: true });
        return fetch(`https://${resourceName}/${endpoint}`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify(payload)
        })
            .then((r) => r.json())
            .catch(() => ({ ok: false }));
    }

    let saveDebounce = null;
    function schedulePrefSave(prefs) {
        try {
            localStorage.setItem('cs_chat_prefs_cache', JSON.stringify(prefs));
        } catch (_) { /* ignore */ }
        clearTimeout(saveDebounce);
        saveDebounce = setTimeout(() => {
            postNui('savePreferences', { preferences: prefs }).then(() => {
                UI.flashSaved();
            });
        }, 220);
    }

    function resetPreferences() {
        postNui('resetPreferences').then((res) => {
            if (res && res.preferences) {
                S.data.preferences = { ...S.data.preferences, ...res.preferences };
            } else if (S.data.config.defaults) {
                S.data.preferences = { ...S.data.preferences, ...S.data.config.defaults };
            }
            UI.applyPreferences();
            UI.rerenderMessageList();
            UI.flashSaved();
        });
    }

    function submitCurrentInput() {
        const input = UI.getDom().input;
        const text = input.value.trim();

        C.closeAllPopovers();
        input.value = '';
        UI.updateCharCounter();
        C.updateArgHint('');

        if (!text) {
            closeChat();
            return;
        }

        S.pushHistory(text);
        postNui('saveHistory', { history: S.data.history });

        const activeCh = S.getActiveChannelObj();
        const mode = (activeCh && activeCh.defaultSend) || 'proximity';
        const channelId = (activeCh && activeCh.id) || 'all';

        if (!isFiveM) {
            // Local demo echo when previewing outside FiveM
            UI.appendMessage({
                id: 'demo_' + Date.now(),
                channel: channelId === 'all' ? 'local' : channelId,
                type: mode === 'proximity' ? 'local' : mode,
                tag: (activeCh && activeCh.shortLabel) || 'LOC',
                author: { id: S.data.selfId || 12, name: S.data.selfName || 'Alex Mercer', role: S.data.role },
                message: text,
                timestamp: new Date().toTimeString().slice(0, 5)
            });
            UI.setOpenState(true);
            input.focus();
            return;
        }

        postNui('submit', { message: text, mode, channel: channelId });
        UI.setOpenState(false);
    }

    function closeChat() {
        C.closeAllPopovers();
        UI.setOpenState(false);
        postNui('close');
    }

    function wireEvents() {
        const dom = UI.getDom();
        const input = dom.input;

        input.addEventListener('input', () => {
            UI.updateCharCounter();
            C.updateAutocomplete(input);
        });

        input.addEventListener('click', () => {
            C.updateAutocomplete(input);
        });

        input.addEventListener('keydown', (e) => {
            if (e.key === 'Escape') {
                e.preventDefault();
                if (C.isSettingsOpen()) {
                    C.hideSettings();
                    input.focus();
                } else if (C.isEmojiOpen()) {
                    C.hideAutocomplete();
                    C.closeAllPopovers();
                    input.focus();
                } else if (C.isAutocompleteOpen()) {
                    C.hideAutocomplete();
                } else {
                    closeChat();
                }
                return;
            }

            if (e.key === 'Tab') {
                e.preventDefault();
                if (e.shiftKey) {
                    UI.cycleChannel(1);
                    C.updateAutocomplete(input);
                    return;
                }
                if (C.isAutocompleteOpen()) {
                    C.applyAutocomplete(input);
                } else {
                    UI.cycleChannel(1);
                }
                return;
            }

            if (e.key === 'ArrowDown') {
                if (C.isAutocompleteOpen()) {
                    e.preventDefault();
                    C.moveAutocomplete(1, input);
                    return;
                }
                if (S.data.historyIndex !== -1) {
                    e.preventDefault();
                    S.data.historyIndex += 1;
                    if (S.data.historyIndex >= S.data.history.length) {
                        S.data.historyIndex = -1;
                        input.value = S.data.historyDraft;
                    } else {
                        input.value = S.data.history[S.data.historyIndex];
                    }
                    UI.updateCharCounter();
                    C.updateArgHint(input.value);
                }
                return;
            }

            if (e.key === 'ArrowUp') {
                if (C.isAutocompleteOpen()) {
                    e.preventDefault();
                    C.moveAutocomplete(-1, input);
                    return;
                }
                if (S.data.history.length > 0) {
                    e.preventDefault();
                    if (S.data.historyIndex === -1) {
                        S.data.historyDraft = input.value;
                        S.data.historyIndex = S.data.history.length - 1;
                    } else if (S.data.historyIndex > 0) {
                        S.data.historyIndex -= 1;
                    }
                    input.value = S.data.history[S.data.historyIndex];
                    input.setSelectionRange(input.value.length, input.value.length);
                    UI.updateCharCounter();
                    C.updateArgHint(input.value);
                }
                return;
            }

            if (e.key === 'Enter') {
                e.preventDefault();
                // If user typed partial command and highlighted suggestion, complete first only on Tab; Enter submits cleanly
                submitCurrentInput();
            }
        });

        document.getElementById('btn-send').addEventListener('click', submitCurrentInput);
        document.getElementById('btn-clear').addEventListener('click', () => {
            UI.clearMessagesUI();
            input.focus();
        });
        const btnCursor = document.getElementById('btn-cursor');
        btnCursor.addEventListener('click', () => {
            const next = !btnCursor.classList.contains('is-active');
            btnCursor.classList.toggle('is-active', next);
            postNui('toggleCursor', { unlocked: next });
            input.focus();
        });
        dom.modePill.addEventListener('click', () => {
            UI.cycleChannel(1);
            input.focus();
        });

        // Escape works even when focus is inside Settings/Emoji panels
        document.addEventListener('keydown', (e) => {
            if (!S.data.isOpen) return;
            if (e.key === 'Escape' && document.activeElement !== input) {
                e.preventDefault();
                if (C.isSettingsOpen() || C.isEmojiOpen()) {
                    C.closeAllPopovers();
                    input.focus();
                } else {
                    closeChat();
                }
            }
        });
    }

    function handleNuiMessage(event) {
        const data = event.data;
        if (!data || !data.action) return;

        switch (data.action) {
            case 'init': {
                if (data.config) {
                    S.data.config = { ...S.data.config, ...data.config };
                    if (UI.getDom().input && data.config.maxMessageLength) {
                        UI.getDom().input.maxLength = data.config.maxMessageLength;
                    }
                    const cursorHint = document.getElementById('cursor-hint');
                    const cursorHintKey = document.getElementById('cursor-hint-key');
                    const btnCursor = document.getElementById('btn-cursor');
                    if (data.config.cursorToggleKey && typeof data.config.cursorToggleKey === 'string') {
                        const keyLabel = data.config.cursorToggleKey.toUpperCase();
                        cursorHintKey.textContent = keyLabel;
                        cursorHint.hidden = false;
                        btnCursor.title = `Toggle mouse cursor (${keyLabel})`;
                    } else {
                        cursorHint.hidden = true;
                        btnCursor.hidden = true;
                    }
                }
                if (data.preferences) {
                    S.data.preferences = { ...S.data.preferences, ...data.preferences };
                }
                if (Array.isArray(data.history)) {
                    S.data.history = data.history;
                }
                if (data.selfId) S.data.selfId = data.selfId;
                if (data.selfName) S.data.selfName = data.selfName;

                UI.applyPreferences();
                UI.renderTabs();
                UI.updateModeIndicator();
                break;
            }

            case 'open': {
                const input = UI.getDom().input;
                const btnCursor = document.getElementById('btn-cursor');
                if (typeof data.cursorUnlocked === 'boolean') {
                    btnCursor.classList.toggle('is-active', data.cursorUnlocked);
                }
                UI.setOpenState(true);
                if (typeof data.initialText === 'string' && data.initialText.length > 0) {
                    input.value = data.initialText;
                    input.setSelectionRange(data.initialText.length, data.initialText.length);
                    UI.updateCharCounter();
                    C.updateAutocomplete(input);
                } else {
                    input.value = '';
                    C.updateArgHint('');
                }
                if (data.openSettings) {
                    C.openSettings();
                }
                requestAnimationFrame(() => input.focus());
                break;
            }

            case 'setCursor': {
                const btnCursor = document.getElementById('btn-cursor');
                if (btnCursor) {
                    btnCursor.classList.toggle('is-active', Boolean(data.unlocked));
                }
                break;
            }

            case 'close': {
                C.closeAllPopovers();
                UI.setOpenState(false);
                break;
            }

            case 'addMessage': {
                if (data.message) {
                    UI.appendMessage(data.message);
                }
                break;
            }

            case 'addCompatMessage': {
                if (data.data) {
                    UI.appendMessage({
                        id: 'compat_' + Date.now() + '_' + Math.floor(Math.random() * 1000),
                        channel: data.data.channel || 'all',
                        type: 'compat',
                        _compatTemplate: data.data.template,
                        _compatArgs: data.data.args,
                        color: Array.isArray(data.data.color)
                            ? `rgb(${data.data.color[0] || 255}, ${data.data.color[1] || 255}, ${data.data.color[2] || 255})`
                            : null,
                        message: ''
                    });
                }
                break;
            }

            case 'setPermissions': {
                if (Array.isArray(data.allowedChannels)) {
                    S.data.allowedChannels = data.allowedChannels;
                }
                if (data.role !== undefined) S.data.role = data.role;
                if (data.selfId) S.data.selfId = data.selfId;
                if (data.selfName) S.data.selfName = data.selfName;
                if (!S.data.allowedChannels.includes(S.data.activeChannel)) {
                    UI.setActiveChannel('all');
                } else {
                    UI.renderTabs();
                }
                break;
            }

            case 'setSuggestions': {
                S.data.suggestions = Array.isArray(data.suggestions) ? data.suggestions : [];
                if (S.data.isOpen) {
                    C.updateAutocomplete(UI.getDom().input);
                }
                break;
            }

            case 'setPlayers': {
                S.data.players = Array.isArray(data.players) ? data.players : [];
                break;
            }

            case 'clear': {
                UI.clearMessagesUI();
                break;
            }

            default:
                break;
        }
    }

    function bootBrowserPreview() {
        // Only runs when opened outside FiveM CEF so designers can inspect the UI standalone
        document.body.classList.add('is-browser-preview');

        S.data.config.channels = [
            { id: 'all', label: 'All', shortLabel: 'ALL', color: '#5B8DEF', defaultSend: 'proximity', placeholder: 'Say something nearby, or type / for commands...' },
            { id: 'local', label: 'Local', shortLabel: 'LOC', color: '#A8B3C5', defaultSend: 'proximity', placeholder: 'Speak to nearby players...' },
            { id: 'ooc', label: 'OOC', shortLabel: 'OOC', color: '#63B3ED', defaultSend: 'ooc', placeholder: 'Out-of-character message...' },
            { id: 'rp', label: 'RP', shortLabel: 'RP', color: '#C084FC', defaultSend: 'me', placeholder: 'Describe your character action...' },
            { id: 'pm', label: 'PM', shortLabel: 'PM', color: '#34C78A', defaultSend: 'pm', placeholder: 'Use /pm <id> <msg>...' },
            { id: 'staff', label: 'Staff', shortLabel: 'STF', color: '#F59E0B', defaultSend: 'staff', placeholder: 'Staff-only message...' }
        ];
        S.data.config.accentPresets = [
            { name: 'Slate Blue', value: '#5B8DEF' },
            { name: 'Emerald', value: '#34C78A' },
            { name: 'Teal', value: '#2FB8C6' },
            { name: 'Amber', value: '#E6A23C' },
            { name: 'Crimson', value: '#E05D5D' },
            { name: 'Violet', value: '#8E74F7' }
        ];
        S.data.allowedChannels = ['all', 'local', 'ooc', 'rp', 'pm', 'staff'];
        document.getElementById('btn-cursor').classList.add('is-active');
        document.getElementById('cursor-hint').hidden = false;
        S.data.selfId = 12;
        S.data.selfName = 'Alex Mercer';
        S.data.role = { label: 'ADMIN', color: '#FCD34D', bg: 'rgba(245, 158, 11, 0.15)', border: 'rgba(245, 158, 11, 0.30)' };
        S.data.players = [
            { id: 4, name: 'Elena Vance', role: 'VIP', roleColor: '#D8B4FE' },
            { id: 12, name: 'Alex Mercer', role: 'ADMIN', roleColor: '#FCD34D' },
            { id: 27, name: 'Marcus Cole' }
        ];
        S.data.suggestions = [
            { name: '/me', help: 'Describe an action your character performs', params: [{ name: 'action', help: 'What your character does' }], category: 'rp' },
            { name: '/do', help: 'Describe your character state or environment', params: [{ name: 'description', help: 'Visible scene detail' }], category: 'rp' },
            { name: '/ooc', help: 'Send a global out-of-character message', params: [{ name: 'message', help: 'Text to share' }], category: 'ooc' },
            { name: '/pm', help: 'Send a private message to a player', params: [{ name: 'id', help: 'Target server ID' }, { name: 'message', help: 'Message content' }], category: 'pm' },
            { name: '/sc', help: 'Send a message to staff chat', params: [{ name: 'message', help: 'Staff message' }], category: 'staff' },
            { name: '/announce', help: 'Broadcast a server-wide announcement', params: [{ name: 'message', help: 'Announcement text' }], category: 'staff' }
        ];

        UI.applyPreferences();
        UI.setOpenState(true);

        const now = new Date().toTimeString().slice(0, 5);
        [
            { id: 'd1', channel: 'local', type: 'local', tag: 'LOCAL', distance: 4, author: { id: 4, name: 'Elena Vance', job: { label: 'LSPD', color: '#60A5FA', bg: 'rgba(59,130,246,0.14)' } }, message: 'Dispatch cleared us on Signal 100 near Legion Square.', timestamp: now },
            { id: 'd2', channel: 'rp', type: 'me', tag: 'ME', author: { id: 27, name: 'Marcus Cole' }, message: 'sets the wrench down on the workbench and wipes his hands.', timestamp: now },
            { id: 'd3', channel: 'ooc', type: 'ooc', tag: 'OOC', author: { id: 12, name: 'Alex Mercer', role: S.data.role }, message: 'Welcome everyone! Use `/chat` to customize position, opacity, and accent color.', timestamp: now },
            { id: 'd4', channel: 'pm', type: 'pm', tag: 'PM FROM', mentioned: true, author: { id: 4, name: 'Elena Vance', role: { label: 'VIP', color: '#D8B4FE', bg: 'rgba(168,85,247,0.14)', border: 'rgba(168,85,247,0.28)' } }, message: 'Hey @12, got a second by Mission Row?', timestamp: now },
            { id: 'd5', channel: 'staff', type: 'staff', tag: 'STAFF', author: { id: 1, name: 'Jordan Lee', role: { label: 'OWNER', color: '#FCA5A5', bg: 'rgba(239,68,68,0.16)', border: 'rgba(239,68,68,0.32)' } }, message: 'Restart scheduled in 30 minutes — all systems green.', timestamp: now }
        ].forEach((m) => UI.appendMessage(m));
    }

    function init() {
        UI.cacheDom();
        C.init({
            onPrefChange: schedulePrefSave,
            onPrefReset: resetPreferences
        });
        wireEvents();
        window.addEventListener('message', handleNuiMessage);

        if (isFiveM) {
            postNui('ready');
        } else {
            bootBrowserPreview();
        }
    }

    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', init);
    } else {
        init();
    }
})();
