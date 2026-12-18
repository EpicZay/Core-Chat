/* ==========================================================================
   Core Solutions Chat — Safe Message Formatter & XSS-Free DOM Builder
   ========================================================================== */

window.CSChat = window.CSChat || {};

CSChat.Sanitizer = (() => {
    const FIVEM_COLORS = {
        '0': '#FFFFFF',
        '1': '#F87171',
        '2': '#4ADE80',
        '3': '#FACC15',
        '4': '#60A5FA',
        '5': '#38BDF8',
        '6': '#E879F9',
        '7': '#F1F5F9',
        '8': '#FB923C',
        '9': '#94A3B8'
    };

    /** Decode server-escaped entities back into literal text characters for textNode insertion */
    function unescapeBasicEntities(str) {
        if (typeof str !== 'string') return '';
        return str
            .replace(/&lt;/g, '<')
            .replace(/&gt;/g, '>')
            .replace(/&quot;/g, '"')
            .replace(/&#039;/g, "'")
            .replace(/&amp;/g, '&');
    }

    /** Append text with inline @mentions & lightweight markdown into parent */
    function appendRichSegment(parent, text, style, options) {
        if (!text) return;

        const selfId = String(options.selfId || '');
        const selfFirst = (options.selfName || '').toLowerCase().split(/\s+/)[0] || '';
        const enableMarkdown = options.enableMarkdown !== false;
        const mentionsEnabled = options.mentionsEnabled !== false;

        // Combined safe tokenizer: code, bold, italic, @mention
        const tokens = [];
        let patternParts = [];
        if (enableMarkdown) {
            patternParts.push('`([^`]+)`');
            patternParts.push('\\*\\*([^*]+)\\*\\*');
            patternParts.push('\\*([^*\\n]+)\\*');
        }
        if (mentionsEnabled) {
            patternParts.push('@([\\w\\-]+)');
        }

        if (patternParts.length === 0) {
            tokens.push({ type: 'text', value: text });
        } else {
            const regex = new RegExp(patternParts.join('|'), 'g');
            let lastIndex = 0;
            let match;
            while ((match = regex.exec(text)) !== null) {
                if (match.index > lastIndex) {
                    tokens.push({ type: 'text', value: text.slice(lastIndex, match.index) });
                }

                let idx = 1;
                if (enableMarkdown) {
                    if (match[idx] !== undefined) {
                        tokens.push({ type: 'code', value: match[idx] });
                        lastIndex = regex.lastIndex;
                        continue;
                    }
                    idx++;
                    if (match[idx] !== undefined) {
                        tokens.push({ type: 'bold', value: match[idx] });
                        lastIndex = regex.lastIndex;
                        continue;
                    }
                    idx++;
                    if (match[idx] !== undefined) {
                        tokens.push({ type: 'italic', value: match[idx] });
                        lastIndex = regex.lastIndex;
                        continue;
                    }
                    idx++;
                }
                if (mentionsEnabled && match[idx] !== undefined) {
                    tokens.push({ type: 'mention', value: match[idx] });
                    lastIndex = regex.lastIndex;
                    continue;
                }
                lastIndex = regex.lastIndex;
            }
            if (lastIndex < text.length) {
                tokens.push({ type: 'text', value: text.slice(lastIndex) });
            }
        }

        for (let i = 0; i < tokens.length; i++) {
            const tok = tokens[i];
            if (tok.type === 'mention') {
                const span = document.createElement('span');
                const valLower = tok.value.toLowerCase();
                const isSelf = (selfId && tok.value === selfId) || (selfFirst.length >= 2 && valLower === selfFirst);
                span.className = isSelf ? 'mention-pill is-self' : 'mention-pill';
                span.textContent = '@' + tok.value;
                parent.appendChild(span);
                continue;
            }

            if (tok.type === 'code') {
                const code = document.createElement('code');
                code.className = 'msg-code';
                code.textContent = tok.value;
                parent.appendChild(code);
                continue;
            }

            const el = document.createElement('span');
            if (style.color) el.style.color = style.color;
            if (style.bold || tok.type === 'bold') el.style.fontWeight = '700';
            if (style.underline) el.style.textDecoration = style.strike ? 'underline line-through' : 'underline';
            else if (style.strike) el.style.textDecoration = 'line-through';
            if (style.italic || tok.type === 'italic') el.style.fontStyle = 'italic';

            el.textContent = tok.value;
            parent.appendChild(el);
        }
    }

    /**
     * Build a safe DocumentFragment for a chat message body.
     * Supports FiveM color codes (^0-^9, ^#hex, ^*, ^_, ^~, ^r), markdown, and @mentions.
     */
    function renderMessageBody(rawText, options = {}) {
        const frag = document.createDocumentFragment();
        const text = unescapeBasicEntities(String(rawText ?? ''));

        if (!options.enableColorCodes) {
            appendRichSegment(frag, text, {}, options);
            return frag;
        }

        const codeRegex = /\^(#[0-9a-fA-F]{6}|[0-9rR\*_~])/g;
        let lastIndex = 0;
        let match;
        let style = { color: null, bold: false, underline: false, strike: false, italic: false };

        while ((match = codeRegex.exec(text)) !== null) {
            if (match.index > lastIndex) {
                appendRichSegment(frag, text.slice(lastIndex, match.index), style, options);
            }
            const code = match[1];
            if (code.startsWith('#')) {
                style = { ...style, color: code };
            } else if (FIVEM_COLORS[code]) {
                style = { ...style, color: FIVEM_COLORS[code] };
            } else if (code === '*') {
                style = { ...style, bold: true };
            } else if (code === '_') {
                style = { ...style, underline: true };
            } else if (code === '~') {
                style = { ...style, strike: true };
            } else if (code === 'r' || code === 'R') {
                style = { color: null, bold: false, underline: false, strike: false, italic: false };
            }
            lastIndex = codeRegex.lastIndex;
        }

        if (lastIndex < text.length) {
            appendRichSegment(frag, text.slice(lastIndex), style, options);
        }

        return frag;
    }

    /**
     * Safely render legacy `chat:addTemplate` strings with `{0}`, `{1}` arguments.
     * Strips all HTML tags/attributes so third-party resources cannot execute scripts.
     */
    function renderCompatTemplate(template, args, options = {}) {
        let str = String(template || '');
        if (Array.isArray(args)) {
            str = str.replace(/\{(\d+)\}/g, (_, idx) => {
                const val = args[Number(idx)];
                return val !== undefined ? String(val) : '';
            });
        }
        // Strip HTML tags safely to prevent XSS while preserving readable text
        const temp = str.replace(/<br\s*\/?>/gi, ' ').replace(/<[^>]*>/g, '');
        return renderMessageBody(temp, options);
    }

    return {
        renderMessageBody,
        renderCompatTemplate,
        unescapeBasicEntities
    };
})();
