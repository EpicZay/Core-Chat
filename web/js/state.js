/* ==========================================================================
   Core Solutions Chat — Centralized State Store
   ========================================================================== */

window.CSChat = window.CSChat || {};

CSChat.State = (() => {
    const RECENT_EMOJI_KEY = 'cs_chat_recent_emojis';

    const state = {
        isOpen: false,
        config: {
            channels: [],
            accentPresets: [],
            defaults: {},
            maxMessageLength: 260,
            enableColorCodes: true,
            enableMarkdown: true,
            mentionsEnabled: true,
            mentionMax: 8,
            framework: 'standalone',
            version: '1.0.0'
        },
        preferences: {
            position: 'top-left',
            accentColor: '#5B8DEF',
            opacity: 0.86,
            fontSize: 13,
            chatWidth: 440,
            chatHeight: 310,
            messageDuration: 8,
            maxMessages: 100,
            compactMode: false,
            showTimestamps: true,
            showIds: true,
            showJobs: true,
            showRoles: true,
            showDistanceTag: false,
            soundEnabled: true,
            soundVolume: 0.35,
            soundOnMessage: false,
            animateMessages: true,
            mentionHighlight: true,
            fadeOutWhenIdle: true,
            offsetX: 20,
            offsetY: 20
        },
        selfId: 0,
        selfName: 'Player',
        role: null,
        allowedChannels: ['all', 'local', 'ooc', 'rp', 'pm'],
        activeChannel: 'all',
        messages: [],            // All received message objects (capped globally)
        unread: {},              // { [channelId]: { count, mention } }
        suggestions: [],
        players: [],
        history: [],             // Sent messages history (oldest -> newest)
        historyIndex: -1,
        historyDraft: '',
        recentEmojis: []
    };

    try {
        const stored = JSON.parse(localStorage.getItem(RECENT_EMOJI_KEY) || '[]');
        if (Array.isArray(stored)) state.recentEmojis = stored.slice(0, 16);
    } catch (_) { /* ignore */ }

    function getVisibleChannels() {
        const allowed = new Set(state.allowedChannels);
        return (state.config.channels || []).filter((ch) => allowed.has(ch.id));
    }

    function getChannel(id) {
        return (state.config.channels || []).find((ch) => ch.id === id) || null;
    }

    function getActiveChannelObj() {
        return getChannel(state.activeChannel) || getVisibleChannels()[0] || null;
    }

    function pushHistory(text) {
        const clean = String(text || '').trim();
        if (!clean) return;
        if (state.history[state.history.length - 1] !== clean) {
            state.history.push(clean);
            if (state.history.length > 50) {
                state.history = state.history.slice(state.history.length - 50);
            }
        }
        state.historyIndex = -1;
        state.historyDraft = '';
    }

    function addRecentEmoji(emoji) {
        const next = [emoji, ...state.recentEmojis.filter((e) => e !== emoji)].slice(0, 16);
        state.recentEmojis = next;
        try {
            localStorage.setItem(RECENT_EMOJI_KEY, JSON.stringify(next));
        } catch (_) { /* ignore */ }
    }

    function addMessage(msg) {
        state.messages.push(msg);
        const cap = Math.max(40, (state.preferences.maxMessages || 100) * 2);
        if (state.messages.length > cap) {
            state.messages.splice(0, state.messages.length - cap);
        }

        // Update unread count if channel is not currently visible in open chat
        const ch = msg.channel || 'all';
        const viewingThis = state.isOpen && (state.activeChannel === 'all' || state.activeChannel === ch);
        if (!viewingThis) {
            if (ch !== 'all') {
                const entry = state.unread[ch] || { count: 0, mention: false };
                entry.count += 1;
                if (msg.mentioned) entry.mention = true;
                state.unread[ch] = entry;
            }
            if (!state.isOpen || state.activeChannel !== 'all') {
                if (state.activeChannel !== ch) {
                    const allEntry = state.unread.all || { count: 0, mention: false };
                    allEntry.count += 1;
                    if (msg.mentioned) allEntry.mention = true;
                    state.unread.all = allEntry;
                }
            }
        }
    }

    function clearUnread(channelId) {
        delete state.unread[channelId];
        if (channelId === 'all') {
            state.unread = {};
        }
    }

    function clearMessages() {
        state.messages = [];
        state.unread = {};
    }

    return {
        data: state,
        getVisibleChannels,
        getChannel,
        getActiveChannelObj,
        pushHistory,
        addRecentEmoji,
        addMessage,
        clearUnread,
        clearMessages
    };
})();
