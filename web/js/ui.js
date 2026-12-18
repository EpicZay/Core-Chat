/* ==========================================================================
   Core Solutions Chat — High-Performance DOM Renderer & Idle Fade Engine
   ========================================================================== */

window.CSChat = window.CSChat || {};

CSChat.UI = (() => {
    const S = CSChat.State;
    const dom = {};
    let fadeTimer = null;
    let isPinnedToBottom = true;

    function cacheDom() {
        dom.root = document.getElementById('cs-chat-root');
        dom.messages = document.getElementById('chat-messages');
        dom.tabs = document.getElementById('channel-tabs');
        dom.input = document.getElementById('chat-input');
        dom.modePill = document.getElementById('mode-pill');
        dom.modeDot = document.getElementById('mode-dot');
        dom.modeLabel = document.getElementById('mode-label');
        dom.charCounter = document.getElementById('char-counter');
        dom.scrollBtn = document.getElementById('btn-scroll-bottom');
        dom.saveIndicator = document.getElementById('save-indicator');
        dom.settingsMeta = document.getElementById('settings-meta');

        dom.messages.addEventListener('scroll', () => {
            const distFromBottom = dom.messages.scrollHeight - dom.messages.scrollTop - dom.messages.clientHeight;
            isPinnedToBottom = distFromBottom < 36;
            if (isPinnedToBottom) {
                dom.scrollBtn.hidden = true;
            }
        });

        dom.scrollBtn.addEventListener('click', () => {
            scrollToBottom(true);
            dom.scrollBtn.hidden = true;
        });
    }

    function hexToRgb(hex) {
        const clean = String(hex || '#5B8DEF').replace('#', '');
        if (!/^[0-9a-fA-F]{6}$/.test(clean)) return '91, 141, 239';
        const num = parseInt(clean, 16);
        return `${(num >> 16) & 255}, ${(num >> 8) & 255}, ${num & 255}`;
    }

    function applyPreferences() {
        const p = S.data.preferences;
        const rootStyle = document.documentElement.style;

        rootStyle.setProperty('--accent', p.accentColor || '#5B8DEF');
        rootStyle.setProperty('--accent-rgb', hexToRgb(p.accentColor));
        rootStyle.setProperty('--bg-alpha', String(p.opacity ?? 0.86));
        rootStyle.setProperty('--font-size', `${p.fontSize || 13}px`);
        rootStyle.setProperty('--chat-width', `${p.chatWidth || 440}px`);
        rootStyle.setProperty('--chat-height', `${p.chatHeight || 310}px`);
        rootStyle.setProperty('--offset-x', `${p.offsetX ?? 20}px`);
        rootStyle.setProperty('--offset-y', `${p.offsetY ?? 20}px`);

        dom.root.classList.remove('pos-top-left', 'pos-top-right', 'pos-bottom-left', 'pos-bottom-right');
        dom.root.classList.add(`pos-${p.position || 'top-left'}`);

        dom.root.dataset.compact = String(Boolean(p.compactMode));
        dom.root.dataset.animate = String(Boolean(p.animateMessages));

        if (dom.settingsMeta) {
            const fw = (S.data.config.framework || 'standalone').toUpperCase();
            dom.settingsMeta.textContent = `Core Solutions v${S.data.config.version || '1.0.0'} • ${fw}`;
        }

        // Refresh fade timers in case messageDuration / fadeOutWhenIdle changed
        scheduleNextFade();
    }

    function setOpenState(open) {
        S.data.isOpen = open;
        dom.root.dataset.open = String(open);

        if (open) {
            clearFadeTimer();
            S.clearUnread(S.data.activeChannel);
            renderTabs();
            updateModeIndicator();
            // Reveal any previously faded messages in DOM
            const faded = dom.messages.querySelectorAll('.msg.is-faded, .msg.is-fading');
            for (let i = 0; i < faded.length; i++) {
                faded[i].classList.remove('is-faded', 'is-fading');
            }
            requestAnimationFrame(() => scrollToBottom(true));
        } else {
            dom.scrollBtn.hidden = true;
            // Re-apply fade states & schedule timer for newest visible messages
            applyImmediateFades();
            scheduleNextFade();
        }
    }

    function clearFadeTimer() {
        if (fadeTimer !== null) {
            clearTimeout(fadeTimer);
            fadeTimer = null;
        }
    }

    function triggerFadeOut(el) {
        if (el.classList.contains('is-faded') || el.classList.contains('is-fading')) return;
        if (!S.data.preferences.animateMessages) {
            el.classList.add('is-faded');
            return;
        }
        el.classList.add('is-fading');
        setTimeout(() => {
            if (!S.data.isOpen && el.classList.contains('is-fading')) {
                el.classList.remove('is-fading');
                el.classList.add('is-faded');
            }
        }, 320);
    }

    function applyImmediateFades() {
        const p = S.data.preferences;
        if (S.data.isOpen || !p.fadeOutWhenIdle || !p.messageDuration || p.messageDuration <= 0) {
            const faded = dom.messages.querySelectorAll('.msg.is-faded, .msg.is-fading');
            for (let i = 0; i < faded.length; i++) faded[i].classList.remove('is-faded', 'is-fading');
            return;
        }

        const now = Date.now();
        const nodes = dom.messages.children;
        for (let i = 0; i < nodes.length; i++) {
            const el = nodes[i];
            if (!el.classList.contains('msg')) continue;
            const exp = Number(el.dataset.expiresAt || 0);
            if (exp && now >= exp) {
                triggerFadeOut(el);
            }
        }
    }

    /** Single managed timeout for the next message expiration (0 idle polling!) */
    function scheduleNextFade() {
        clearFadeTimer();
        const p = S.data.preferences;
        if (S.data.isOpen || !p.fadeOutWhenIdle || !p.messageDuration || p.messageDuration <= 0) {
            return;
        }

        const now = Date.now();
        let nextDelay = Infinity;
        const nodes = dom.messages.children;

        for (let i = 0; i < nodes.length; i++) {
            const el = nodes[i];
            if (!el.classList.contains('msg') || el.classList.contains('is-faded') || el.classList.contains('is-fading')) continue;
            const exp = Number(el.dataset.expiresAt || 0);
            if (!exp) continue;
            const remaining = exp - now;
            if (remaining <= 0) {
                triggerFadeOut(el);
            } else if (remaining < nextDelay) {
                nextDelay = remaining;
            }
        }

        if (nextDelay !== Infinity) {
            fadeTimer = setTimeout(() => {
                fadeTimer = null;
                applyImmediateFades();
                scheduleNextFade();
            }, nextDelay + 20);
        }
    }

    function scrollToBottom(force = false) {
        if (!force && !isPinnedToBottom) {
            dom.scrollBtn.hidden = false;
            return;
        }
        dom.messages.scrollTop = dom.messages.scrollHeight;
        isPinnedToBottom = true;
        dom.scrollBtn.hidden = true;
    }

    function renderTabs() {
        const channels = S.getVisibleChannels();
        const frag = document.createDocumentFragment();

        for (let i = 0; i < channels.length; i++) {
            const ch = channels[i];
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.className = 'channel-tab' + (ch.id === S.data.activeChannel ? ' is-active' : '');
            btn.setAttribute('role', 'tab');
            btn.setAttribute('aria-selected', String(ch.id === S.data.activeChannel));
            btn.title = ch.description || ch.label;

            const dot = document.createElement('span');
            dot.className = 'tab-dot';
            dot.style.backgroundColor = ch.color || 'var(--accent)';
            btn.appendChild(dot);

            const label = document.createElement('span');
            label.textContent = ch.label;
            btn.appendChild(label);

            const unread = S.data.unread[ch.id];
            if (unread && unread.count > 0 && ch.id !== S.data.activeChannel) {
                const pill = document.createElement('span');
                pill.className = 'tab-unread' + (unread.mention ? ' is-mention' : '');
                pill.textContent = unread.count > 99 ? '99+' : String(unread.count);
                btn.appendChild(pill);
            }

            btn.addEventListener('click', () => {
                setActiveChannel(ch.id);
                dom.input.focus();
            });

            frag.appendChild(btn);
        }

        dom.tabs.textContent = '';
        dom.tabs.appendChild(frag);
    }

    function updateModeIndicator() {
        const ch = S.getActiveChannelObj();
        if (!ch) return;
        dom.modeLabel.textContent = ch.shortLabel || ch.label.toUpperCase();
        dom.modeDot.style.backgroundColor = ch.color || 'var(--accent)';
        dom.input.placeholder = ch.placeholder || 'Type a message...';
    }

    function setActiveChannel(channelId) {
        const visible = S.getVisibleChannels();
        if (!visible.some((c) => c.id === channelId)) {
            channelId = visible[0] ? visible[0].id : 'all';
        }
        S.data.activeChannel = channelId;
        S.clearUnread(channelId);
        renderTabs();
        updateModeIndicator();
        rerenderMessageList();
        scrollToBottom(true);
    }

    function cycleChannel(step = 1) {
        const visible = S.getVisibleChannels();
        if (visible.length <= 1) return;
        const idx = visible.findIndex((c) => c.id === S.data.activeChannel);
        const nextIdx = (idx + step + visible.length) % visible.length;
        setActiveChannel(visible[nextIdx].id);
    }

    function getMessageTypeClass(msg) {
        const t = msg.type || 'local';
        if (t === 'system') {
            return `msg-system-${msg.variant || 'info'}`;
        }
        return `msg-${t}`;
    }

    function getTagBadgeClass(msg) {
        const t = msg.type || 'local';
        if (t === 'system') return `badge-sys-${msg.variant || 'info'}`;
        const map = {
            ooc: 'badge-ooc',
            looc: 'badge-looc',
            me: 'badge-me',
            do: 'badge-do',
            pm: 'badge-pm',
            staff: 'badge-staff',
            announce: 'badge-announce'
        };
        return map[t] || 'badge-tag';
    }

    function buildMessageElement(msg, animate = true) {
        const p = S.data.preferences;
        const el = document.createElement('div');
        const classes = ['msg', getMessageTypeClass(msg)];
        if (msg.mentioned && p.mentionHighlight) classes.push('is-mentioned');
        if (animate && p.animateMessages) classes.push('is-entering');
        el.className = classes.join(' ');
        el.dataset.msgId = msg.id || '';

        const durSec = Number(p.messageDuration ?? 8);
        const createdAt = msg._receivedAt || Date.now();
        if (durSec > 0) {
            el.dataset.expiresAt = String(createdAt + durSec * 1000);
        }

        const line = document.createElement('div');
        line.className = 'msg-line';

        // Timestamp
        if (p.showTimestamps && msg.timestamp) {
            const time = document.createElement('span');
            time.className = 'msg-time';
            time.textContent = msg.timestamp;
            line.appendChild(time);
        }

        // Channel / Type tag badge
        if (msg.tag) {
            const tag = document.createElement('span');
            tag.className = `badge ${getTagBadgeClass(msg)}`;
            tag.textContent = msg.tag;
            line.appendChild(tag);
        }

        // Proximity distance badge (optional)
        if (p.showDistanceTag && typeof msg.distance === 'number' && msg.distance >= 0) {
            const dist = document.createElement('span');
            dist.className = 'msg-dist';
            dist.textContent = `${msg.distance}m`;
            line.appendChild(dist);
        }

        // Author block (role badge, job badge, server ID, name)
        if (msg.author) {
            if (p.showRoles && msg.author.role && msg.author.role.label) {
                const role = document.createElement('span');
                role.className = 'badge badge-role';
                role.textContent = msg.author.role.label;
                if (msg.author.role.color) role.style.color = msg.author.role.color;
                if (msg.author.role.bg) role.style.background = msg.author.role.bg;
                if (msg.author.role.border) role.style.borderColor = msg.author.role.border;
                line.appendChild(role);
            }

            if (p.showJobs && msg.author.job && msg.author.job.label) {
                const job = document.createElement('span');
                job.className = 'badge badge-job';
                job.textContent = msg.author.job.label;
                if (msg.author.job.color) job.style.color = msg.author.job.color;
                if (msg.author.job.bg) job.style.background = msg.author.job.bg;
                line.appendChild(job);
            }

            if (p.showIds && typeof msg.author.id === 'number' && msg.author.id > 0) {
                const idEl = document.createElement('span');
                idEl.className = 'msg-id';
                idEl.textContent = `#${msg.author.id}`;
                line.appendChild(idEl);
            }

            if (msg.author.name) {
                const author = document.createElement('span');
                author.className = 'msg-author' + (msg.type === 'me' || msg.type === 'do' ? ' no-colon' : '');
                author.textContent = msg.author.name;
                if (msg.author.color) author.style.color = msg.author.color;
                line.appendChild(author);
            }
        }

        // Message body (XSS-safe rich rendering)
        const body = document.createElement('span');
        body.className = 'msg-body';
        const fmtOptions = {
            selfId: S.data.selfId,
            selfName: S.data.selfName,
            enableColorCodes: S.data.config.enableColorCodes,
            enableMarkdown: S.data.config.enableMarkdown,
            mentionsEnabled: S.data.config.mentionsEnabled
        };

        if (msg._compatTemplate) {
            body.appendChild(CSChat.Sanitizer.renderCompatTemplate(msg._compatTemplate, msg._compatArgs, fmtOptions));
        } else {
            body.appendChild(CSChat.Sanitizer.renderMessageBody(msg.message || '', fmtOptions));
        }

        if (msg.color && !msg.author) {
            body.style.color = msg.color;
        }

        line.appendChild(body);
        el.appendChild(line);

        if (animate && p.animateMessages) {
            el.addEventListener('animationend', () => el.classList.remove('is-entering'), { once: true });
        }

        return el;
    }

    function messageMatchesChannel(msg, channelId) {
        if (channelId === 'all') return true;
        return (msg.channel || 'all') === channelId;
    }

    function rerenderMessageList() {
        const ch = S.data.activeChannel;
        const maxDom = S.data.preferences.maxMessages || 100;
        const filtered = S.data.messages.filter((m) => messageMatchesChannel(m, ch));
        const slice = filtered.length > maxDom ? filtered.slice(filtered.length - maxDom) : filtered;

        const frag = document.createDocumentFragment();
        if (slice.length === 0 && S.data.isOpen) {
            const empty = document.createElement('div');
            empty.className = 'chat-empty';
            empty.textContent = 'No messages in this channel yet.';
            frag.appendChild(empty);
        } else {
            for (let i = 0; i < slice.length; i++) {
                frag.appendChild(buildMessageElement(slice[i], false));
            }
        }

        dom.messages.textContent = '';
        dom.messages.appendChild(frag);
        applyImmediateFades();
        scheduleNextFade();
    }

    function appendMessage(msg) {
        msg._receivedAt = Date.now();
        S.addMessage(msg);

        const matches = messageMatchesChannel(msg, S.data.activeChannel);
        if (matches) {
            // Remove empty placeholder if present
            const empty = dom.messages.querySelector('.chat-empty');
            if (empty) empty.remove();

            const el = buildMessageElement(msg, true);
            dom.messages.appendChild(el);

            const maxDom = S.data.preferences.maxMessages || 100;
            while (dom.messages.children.length > maxDom) {
                dom.messages.removeChild(dom.messages.firstElementChild);
            }

            scrollToBottom(!S.data.isOpen);
            scheduleNextFade();
        }

        if (S.data.isOpen) {
            renderTabs();
        }

        // Play subtle notification chime if enabled
        const p = S.data.preferences;
        if (p.soundEnabled) {
            if (msg.sound) {
                CSChat.Sound.play(msg.sound, p.soundVolume);
            } else if (p.soundOnMessage && matches) {
                CSChat.Sound.play('tick', p.soundVolume);
            }
        }
    }

    function clearMessagesUI() {
        S.clearMessages();
        rerenderMessageList();
        renderTabs();
    }

    function updateCharCounter() {
        const len = dom.input.value.length;
        const max = S.data.config.maxMessageLength || 260;
        if (len < max * 0.72) {
            dom.charCounter.hidden = true;
            return;
        }
        dom.charCounter.hidden = false;
        dom.charCounter.textContent = `${len}/${max}`;
        dom.charCounter.classList.toggle('is-warn', len >= max * 0.85 && len < max);
        dom.charCounter.classList.toggle('is-full', len >= max);
    }

    let saveTimer = null;
    function flashSaved() {
        if (!dom.saveIndicator) return;
        dom.saveIndicator.classList.add('is-visible');
        clearTimeout(saveTimer);
        saveTimer = setTimeout(() => {
            dom.saveIndicator.classList.remove('is-visible');
        }, 1200);
    }

    return {
        cacheDom,
        applyPreferences,
        setOpenState,
        renderTabs,
        updateModeIndicator,
        setActiveChannel,
        cycleChannel,
        rerenderMessageList,
        appendMessage,
        clearMessagesUI,
        updateCharCounter,
        scrollToBottom,
        flashSaved,
        getDom: () => dom
    };
})();
