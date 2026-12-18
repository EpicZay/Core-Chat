/* ==========================================================================
   Core Solutions Chat — Autocomplete, Emoji Picker & Interactive Settings
   ========================================================================== */

window.CSChat = window.CSChat || {};

CSChat.Components = (() => {
    const S = CSChat.State;
    const UI = CSChat.UI;

    let acPopover, acList, argHintBar;
    let emojiPopover, emojiSearch, emojiTabs, emojiGrid, btnEmoji;
    let settingsPopover, settingsBody, settingsTabs, btnSettings, btnSettingsClose, btnSettingsReset;

    let acItems = [];
    let acIndex = 0;
    let acMode = null; // 'command' | 'mention' | null
    let acMentionRange = null;
    let activeEmojiCat = 'smileys';
    let activeSettingsTab = 'appearance';
    let onPrefChange = () => {};
    let onPrefReset = () => {};

    function init(callbacks = {}) {
        onPrefChange = callbacks.onPrefChange || (() => {});
        onPrefReset = callbacks.onPrefReset || (() => {});

        acPopover = document.getElementById('autocomplete-popover');
        acList = document.getElementById('autocomplete-list');
        argHintBar = document.getElementById('arg-hint-bar');

        emojiPopover = document.getElementById('emoji-popover');
        emojiSearch = document.getElementById('emoji-search');
        emojiTabs = document.getElementById('emoji-tabs');
        emojiGrid = document.getElementById('emoji-grid');
        btnEmoji = document.getElementById('btn-emoji');

        settingsPopover = document.getElementById('settings-popover');
        settingsBody = document.getElementById('settings-body');
        settingsTabs = document.getElementById('settings-tabs');
        btnSettings = document.getElementById('btn-settings');
        btnSettingsClose = document.getElementById('btn-settings-close');
        btnSettingsReset = document.getElementById('btn-settings-reset');

        wireEmojiPicker();
        wireSettings();
    }

    function closeAllPopovers() {
        hideAutocomplete();
        hideEmoji();
        hideSettings();
    }

    // =========================================================================
    // Autocomplete (Commands + @Mentions)
    // =========================================================================

    function hideAutocomplete() {
        acPopover.hidden = true;
        acItems = [];
        acIndex = 0;
        acMode = null;
        acMentionRange = null;
    }

    function updateArgHint(text) {
        if (!text.startsWith('/')) {
            argHintBar.hidden = true;
            return;
        }
        const parts = text.split(' ');
        const cmdToken = parts[0].toLowerCase();
        if (parts.length < 2) {
            argHintBar.hidden = true;
            return;
        }

        const cmd = (S.data.suggestions || []).find((s) => s.name.toLowerCase() === cmdToken);
        if (!cmd || ((!cmd.params || cmd.params.length === 0) && !cmd.help)) {
            argHintBar.hidden = true;
            return;
        }

        const activeParamIdx = Math.max(0, parts.length - 2);
        const frag = document.createDocumentFragment();

        const nameEl = document.createElement('span');
        nameEl.className = 'arg-cmd-name';
        nameEl.textContent = cmd.name;
        frag.appendChild(nameEl);

        if (cmd.params && cmd.params.length > 0) {
            for (let i = 0; i < cmd.params.length; i++) {
                const p = cmd.params[i];
                const chip = document.createElement('span');
                const isLast = i === cmd.params.length - 1;
                const isActive = i === activeParamIdx || (isLast && activeParamIdx >= i);
                chip.className = 'arg-chip' + (isActive ? ' is-active' : '');
                chip.textContent = `<${p.name}>`;
                frag.appendChild(chip);
            }
        }

        const activeParam = cmd.params && cmd.params[Math.min(activeParamIdx, cmd.params.length - 1)];
        const descText = (activeParam && activeParam.help) || cmd.help || '';
        if (descText) {
            const desc = document.createElement('span');
            desc.className = 'arg-desc';
            desc.textContent = descText;
            frag.appendChild(desc);
        }

        argHintBar.textContent = '';
        argHintBar.appendChild(frag);
        argHintBar.hidden = false;
    }

    function updateAutocomplete(inputEl) {
        const val = inputEl.value;
        const cursor = inputEl.selectionStart ?? val.length;
        updateArgHint(val);

        // 1. Command autocomplete when typing leading /command (before first space)
        if (val.startsWith('/') && !val.includes(' ')) {
            const query = val.toLowerCase();
            const matches = (S.data.suggestions || [])
                .filter((s) => s.name.toLowerCase().startsWith(query))
                .sort((a, b) => {
                    if (a.isAlias !== b.isAlias) return a.isAlias ? 1 : -1;
                    if (a.category === 'chat' && b.category !== 'chat') return -1;
                    if (b.category === 'chat' && a.category !== 'chat') return 1;
                    return a.name.localeCompare(b.name);
                })
                .slice(0, 8);

            if (matches.length === 0) {
                hideAutocomplete();
                return;
            }
            acMode = 'command';
            acItems = matches;
            acIndex = 0;
            renderAutocomplete(inputEl);
            return;
        }

        // 2. @Mention autocomplete anywhere in input
        if (S.data.config.mentionsEnabled) {
            const before = val.slice(0, cursor);
            const m = before.match(/(?:^|\s)@([\w\-]*)$/);
            if (m) {
                const query = m[1].toLowerCase();
                const start = cursor - m[1].length - 1;
                const max = S.data.config.mentionMax || 8;
                const players = (S.data.players || [])
                    .filter((p) => {
                        if (!query) return true;
                        return String(p.id).startsWith(query) || (p.name || '').toLowerCase().includes(query);
                    })
                    .slice(0, max);

                if (players.length > 0) {
                    acMode = 'mention';
                    acMentionRange = { start, end: cursor };
                    acItems = players;
                    acIndex = 0;
                    renderAutocomplete(inputEl);
                    return;
                }
            }
        }

        hideAutocomplete();
    }

    function renderAutocomplete(inputEl) {
        const frag = document.createDocumentFragment();

        for (let i = 0; i < acItems.length; i++) {
            const item = acItems[i];
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.className = 'ac-item' + (i === acIndex ? ' is-selected' : '');

            const top = document.createElement('div');
            top.className = 'ac-top';

            if (acMode === 'command') {
                const name = document.createElement('span');
                name.className = 'ac-name';
                name.textContent = item.name;
                top.appendChild(name);

                if (item.params && item.params.length > 0) {
                    for (let p = 0; p < item.params.length; p++) {
                        const param = document.createElement('span');
                        param.className = 'ac-param';
                        param.textContent = `<${item.params[p].name}>`;
                        top.appendChild(param);
                    }
                }

                const badge = document.createElement('span');
                badge.className = 'ac-badge';
                badge.textContent = item.isAlias && item.aliasOf ? `alias → ${item.aliasOf}` : (item.category || 'cmd');
                top.appendChild(badge);
                btn.appendChild(top);

                if (item.help) {
                    const help = document.createElement('span');
                    help.className = 'ac-help';
                    help.textContent = item.help;
                    btn.appendChild(help);
                }
            } else {
                const idBadge = document.createElement('span');
                idBadge.className = 'ac-player-id';
                idBadge.textContent = `#${item.id}`;
                top.appendChild(idBadge);

                const name = document.createElement('span');
                name.className = 'ac-name';
                name.textContent = item.name;
                top.appendChild(name);

                if (item.role) {
                    const badge = document.createElement('span');
                    badge.className = 'ac-badge';
                    badge.textContent = item.role;
                    if (item.roleColor) badge.style.color = item.roleColor;
                    top.appendChild(badge);
                }
                btn.appendChild(top);
            }

            btn.addEventListener('mousedown', (e) => {
                e.preventDefault();
                acIndex = i;
                applyAutocomplete(inputEl);
            });

            frag.appendChild(btn);
        }

        acList.textContent = '';
        acList.appendChild(frag);
        acPopover.hidden = false;
    }

    function moveAutocomplete(delta, inputEl) {
        if (!isAutocompleteOpen()) return false;
        acIndex = (acIndex + delta + acItems.length) % acItems.length;
        renderAutocomplete(inputEl);
        const sel = acList.querySelector('.ac-item.is-selected');
        if (sel) sel.scrollIntoView({ block: 'nearest' });
        return true;
    }

    function applyAutocomplete(inputEl) {
        if (!isAutocompleteOpen()) return false;
        const item = acItems[acIndex];
        if (!item) return false;

        if (acMode === 'command') {
            const hasParams = item.params && item.params.length > 0;
            inputEl.value = hasParams ? `${item.name} ` : item.name;
            inputEl.setSelectionRange(inputEl.value.length, inputEl.value.length);
            updateArgHint(inputEl.value);
        } else if (acMode === 'mention' && acMentionRange) {
            const before = inputEl.value.slice(0, acMentionRange.start);
            const after = inputEl.value.slice(acMentionRange.end);
            const insert = `@${item.id} `;
            inputEl.value = before + insert + after;
            const pos = (before + insert).length;
            inputEl.setSelectionRange(pos, pos);
        }

        hideAutocomplete();
        UI.updateCharCounter();
        inputEl.focus();
        return true;
    }

    function isAutocompleteOpen() {
        return !acPopover.hidden && acItems.length > 0;
    }

    // =========================================================================
    // Emoji Picker
    // =========================================================================

    function wireEmojiPicker() {
        btnEmoji.addEventListener('click', (e) => {
            e.stopPropagation();
            if (emojiPopover.hidden) {
                hideSettings();
                hideAutocomplete();
                renderEmojiTabs();
                renderEmojiGrid(emojiSearch.value);
                emojiPopover.hidden = false;
                btnEmoji.classList.add('is-active');
                emojiSearch.focus();
            } else {
                hideEmoji();
            }
        });

        emojiSearch.addEventListener('input', () => {
            renderEmojiGrid(emojiSearch.value);
        });
    }

    function hideEmoji() {
        emojiPopover.hidden = true;
        btnEmoji.classList.remove('is-active');
    }

    function renderEmojiTabs() {
        const frag = document.createDocumentFragment();
        const cats = [];
        if (S.data.recentEmojis.length > 0) {
            cats.push({ id: 'recent', icon: '🕒', label: 'Recent' });
        }
        for (let i = 0; i < CSChat.EmojiCatalog.length; i++) {
            cats.push(CSChat.EmojiCatalog[i]);
        }

        for (let i = 0; i < cats.length; i++) {
            const c = cats[i];
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.className = 'emoji-cat-btn' + (c.id === activeEmojiCat ? ' is-active' : '');
            btn.textContent = c.icon;
            btn.title = c.label;
            btn.addEventListener('click', () => {
                activeEmojiCat = c.id;
                emojiSearch.value = '';
                renderEmojiTabs();
                renderEmojiGrid('');
            });
            frag.appendChild(btn);
        }

        emojiTabs.textContent = '';
        emojiTabs.appendChild(frag);
    }

    function insertEmoji(emoji) {
        const input = UI.getDom().input;
        const start = input.selectionStart ?? input.value.length;
        const end = input.selectionEnd ?? input.value.length;
        const next = input.value.slice(0, start) + emoji + input.value.slice(end);
        const max = S.data.config.maxMessageLength || 260;
        if (next.length <= max) {
            input.value = next;
            const pos = start + emoji.length;
            input.setSelectionRange(pos, pos);
            UI.updateCharCounter();
        }
        S.addRecentEmoji(emoji);
        input.focus();
    }

    function renderEmojiGrid(query) {
        const q = String(query || '').trim().toLowerCase();
        let list = [];

        if (q) {
            for (const cat of CSChat.EmojiCatalog) {
                for (const [emoji, kw] of cat.items) {
                    if (kw.includes(q)) list.push(emoji);
                }
            }
        } else if (activeEmojiCat === 'recent') {
            list = S.data.recentEmojis;
        } else {
            const cat = CSChat.EmojiCatalog.find((c) => c.id === activeEmojiCat) || CSChat.EmojiCatalog[0];
            list = cat.items.map((item) => item[0]);
        }

        const frag = document.createDocumentFragment();
        for (let i = 0; i < list.length; i++) {
            const emoji = list[i];
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.className = 'emoji-btn';
            btn.textContent = emoji;
            btn.addEventListener('click', () => insertEmoji(emoji));
            frag.appendChild(btn);
        }

        emojiGrid.textContent = '';
        emojiGrid.appendChild(frag);
    }

    // =========================================================================
    // Interactive Settings Drawer
    // =========================================================================

    function wireSettings() {
        btnSettings.addEventListener('click', (e) => {
            e.stopPropagation();
            if (settingsPopover.hidden) openSettings();
            else hideSettings();
        });

        btnSettingsClose.addEventListener('click', hideSettings);

        btnSettingsReset.addEventListener('click', () => {
            onPrefReset();
            renderSettingsBody();
        });

        const tabBtns = settingsTabs.querySelectorAll('.s-tab');
        for (let i = 0; i < tabBtns.length; i++) {
            tabBtns[i].addEventListener('click', () => {
                activeSettingsTab = tabBtns[i].dataset.tab;
                for (let j = 0; j < tabBtns.length; j++) {
                    tabBtns[j].classList.toggle('is-active', j === i);
                }
                renderSettingsBody();
            });
        }
    }

    function openSettings() {
        hideEmoji();
        hideAutocomplete();
        renderSettingsBody();
        settingsPopover.hidden = false;
        btnSettings.classList.add('is-active');
    }

    function hideSettings() {
        settingsPopover.hidden = true;
        btnSettings.classList.remove('is-active');
    }

    function updatePref(key, value, rerenderMessages = false) {
        S.data.preferences[key] = value;
        UI.applyPreferences();
        if (rerenderMessages) UI.rerenderMessageList();
        onPrefChange(S.data.preferences);
    }

    function buildSlider(label, key, min, max, step, format, rerender = false) {
        const group = document.createElement('div');
        group.className = 'setting-group';

        const row = document.createElement('div');
        row.className = 'setting-row';
        const lbl = document.createElement('span');
        lbl.className = 'setting-label';
        lbl.textContent = label;
        const val = document.createElement('span');
        val.className = 'setting-value';
        val.textContent = format(S.data.preferences[key]);
        row.appendChild(lbl);
        row.appendChild(val);

        const slider = document.createElement('input');
        slider.type = 'range';
        slider.className = 'slider';
        slider.min = String(min);
        slider.max = String(max);
        slider.step = String(step);
        slider.value = String(S.data.preferences[key]);

        slider.addEventListener('input', () => {
            const num = Number(slider.value);
            val.textContent = format(num);
            updatePref(key, num, rerender);
        });

        group.appendChild(row);
        group.appendChild(slider);
        return group;
    }

    function buildToggle(label, key, rerender = true) {
        const row = document.createElement('div');
        row.className = 'setting-row';

        const lbl = document.createElement('span');
        lbl.className = 'setting-label';
        lbl.textContent = label;

        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'toggle' + (S.data.preferences[key] ? ' is-on' : '');
        btn.setAttribute('role', 'switch');
        btn.setAttribute('aria-checked', String(Boolean(S.data.preferences[key])));

        btn.addEventListener('click', () => {
            const next = !S.data.preferences[key];
            btn.classList.toggle('is-on', next);
            btn.setAttribute('aria-checked', String(next));
            updatePref(key, next, rerender);
        });

        row.appendChild(lbl);
        row.appendChild(btn);
        return row;
    }

    function renderSettingsBody() {
        const frag = document.createDocumentFragment();
        const p = S.data.preferences;

        if (activeSettingsTab === 'appearance') {
            // Position selector
            const posGroup = document.createElement('div');
            posGroup.className = 'setting-group';
            const posLbl = document.createElement('span');
            posLbl.className = 'setting-label';
            posLbl.textContent = 'Screen Position';
            const grid = document.createElement('div');
            grid.className = 'pos-grid';
            const positions = [
                ['top-left', 'Top Left'],
                ['top-right', 'Top Right'],
                ['bottom-left', 'Bottom Left'],
                ['bottom-right', 'Bottom Right']
            ];
            for (const [id, name] of positions) {
                const btn = document.createElement('button');
                btn.type = 'button';
                btn.className = 'pos-btn' + (p.position === id ? ' is-active' : '');
                btn.textContent = name;
                btn.addEventListener('click', () => {
                    updatePref('position', id);
                    renderSettingsBody();
                });
                grid.appendChild(btn);
            }
            posGroup.appendChild(posLbl);
            posGroup.appendChild(grid);
            frag.appendChild(posGroup);

            // Accent color presets + custom picker
            const accGroup = document.createElement('div');
            accGroup.className = 'setting-group';
            const accLbl = document.createElement('span');
            accLbl.className = 'setting-label';
            accLbl.textContent = 'Accent Color';
            const swatches = document.createElement('div');
            swatches.className = 'swatches';
            const presets = S.data.config.accentPresets || [
                { name: 'Slate Blue', value: '#5B8DEF' },
                { name: 'Emerald', value: '#34C78A' },
                { name: 'Amber', value: '#E6A23C' },
                { name: 'Crimson', value: '#E05D5D' },
                { name: 'Violet', value: '#8E74F7' }
            ];
            for (const preset of presets) {
                const sw = document.createElement('button');
                sw.type = 'button';
                sw.className = 'swatch' + (p.accentColor.toLowerCase() === preset.value.toLowerCase() ? ' is-active' : '');
                sw.style.background = preset.value;
                sw.title = preset.name;
                sw.addEventListener('click', () => {
                    updatePref('accentColor', preset.value);
                    renderSettingsBody();
                });
                swatches.appendChild(sw);
            }
            const customWrap = document.createElement('label');
            customWrap.className = 'color-input-wrap';
            customWrap.title = 'Custom hex color';
            const customInput = document.createElement('input');
            customInput.type = 'color';
            customInput.value = p.accentColor;
            customInput.addEventListener('input', () => {
                updatePref('accentColor', customInput.value);
            });
            customWrap.appendChild(customInput);
            swatches.appendChild(customWrap);
            accGroup.appendChild(accLbl);
            accGroup.appendChild(swatches);
            frag.appendChild(accGroup);

            frag.appendChild(buildSlider('Background Opacity', 'opacity', 0.35, 1.0, 0.01, (v) => `${Math.round(v * 100)}%`));
            frag.appendChild(buildSlider('Font Size', 'fontSize', 11, 17, 1, (v) => `${v}px`));
            frag.appendChild(buildSlider('Chat Width', 'chatWidth', 320, 620, 10, (v) => `${v}px`));
            frag.appendChild(buildSlider('Panel Height', 'chatHeight', 200, 520, 10, (v) => `${v}px`));
        } else if (activeSettingsTab === 'display') {
            frag.appendChild(buildSlider('Message Fade Duration', 'messageDuration', 0, 30, 1, (v) => v === 0 ? 'Always on' : `${v}s`, true));
            frag.appendChild(buildToggle('Fade Out When Idle', 'fadeOutWhenIdle', true));
            frag.appendChild(buildToggle('Smooth Animations', 'animateMessages', false));
            frag.appendChild(buildToggle('Compact Mode', 'compactMode', false));
            frag.appendChild(buildToggle('Show Timestamps', 'showTimestamps', true));
            frag.appendChild(buildToggle('Show Player IDs', 'showIds', true));
            frag.appendChild(buildToggle('Show Role Badges', 'showRoles', true));
            frag.appendChild(buildToggle('Show Job Labels', 'showJobs', true));
            frag.appendChild(buildToggle('Show Distance Tags', 'showDistanceTag', true));
            frag.appendChild(buildToggle('Highlight @Mentions', 'mentionHighlight', true));
        } else if (activeSettingsTab === 'audio') {
            frag.appendChild(buildToggle('Enable Notification Sounds', 'soundEnabled', false));
            frag.appendChild(buildSlider('Notification Volume', 'soundVolume', 0, 1, 0.05, (v) => `${Math.round(v * 100)}%`));
            frag.appendChild(buildToggle('Subtle Tick On Every Message', 'soundOnMessage', false));

            const testRow = document.createElement('div');
            testRow.className = 'setting-row';
            const testLbl = document.createElement('span');
            testLbl.className = 'setting-label';
            testLbl.textContent = 'Preview Chimes';
            const btnGroup = document.createElement('div');
            btnGroup.style.display = 'flex';
            btnGroup.style.gap = '4px';

            for (const [kind, label] of [['mention', 'Mention'], ['pm', 'PM'], ['staff', 'Staff']]) {
                const b = document.createElement('button');
                b.type = 'button';
                b.className = 'ghost-btn';
                b.textContent = label;
                b.addEventListener('click', () => {
                    CSChat.Sound.play(kind, S.data.preferences.soundVolume);
                });
                btnGroup.appendChild(b);
            }
            testRow.appendChild(testLbl);
            testRow.appendChild(btnGroup);
            frag.appendChild(testRow);
        }

        settingsBody.textContent = '';
        settingsBody.appendChild(frag);
    }

    return {
        init,
        closeAllPopovers,
        updateAutocomplete,
        updateArgHint,
        hideAutocomplete,
        moveAutocomplete,
        applyAutocomplete,
        isAutocompleteOpen,
        openSettings,
        hideSettings,
        isSettingsOpen: () => !settingsPopover.hidden,
        isEmojiOpen: () => !emojiPopover.hidden
    };
})();
