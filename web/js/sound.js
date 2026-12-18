/* ==========================================================================
   Core Solutions Chat — Subtle Web Audio Chime Synthesizer
   Zero external audio files, zero idle CPU usage.
   ========================================================================== */

window.CSChat = window.CSChat || {};

CSChat.Sound = (() => {
    let ctx = null;

    function getContext() {
        if (!ctx) {
            const AudioCtx = window.AudioContext || window.webkitAudioContext;
            if (!AudioCtx) return null;
            ctx = new AudioCtx();
        }
        if (ctx.state === 'suspended') {
            ctx.resume().catch(() => {});
        }
        return ctx;
    }

    function playTone(ac, freq, startOffset, duration, gainPeak, type = 'sine') {
        const osc = ac.createOscillator();
        const gain = ac.createGain();
        const t = ac.currentTime + startOffset;

        osc.type = type;
        osc.frequency.setValueAtTime(freq, t);

        gain.gain.setValueAtTime(0.0001, t);
        gain.gain.exponentialRampToValueAtTime(Math.max(0.0001, gainPeak), t + 0.015);
        gain.gain.exponentialRampToValueAtTime(0.0001, t + duration);

        osc.connect(gain);
        gain.connect(ac.destination);

        osc.start(t);
        osc.stop(t + duration + 0.02);
    }

    /**
     * Play a subtle notification chime.
     * kind: 'mention' | 'pm' | 'staff' | 'announce' | 'tick'
     */
    function play(kind, volume = 0.35) {
        const v = Math.max(0, Math.min(1, Number(volume) || 0));
        if (v <= 0.01) return;

        const ac = getContext();
        if (!ac) return;

        const base = v * 0.14;

        switch (kind) {
            case 'mention':
                playTone(ac, 660, 0, 0.11, base, 'sine');
                playTone(ac, 880, 0.075, 0.18, base * 0.9, 'sine');
                break;
            case 'pm':
                playTone(ac, 587.33, 0, 0.12, base, 'triangle');
                playTone(ac, 783.99, 0.08, 0.19, base * 0.85, 'sine');
                break;
            case 'staff':
                playTone(ac, 523.25, 0, 0.10, base * 0.8, 'triangle');
                playTone(ac, 659.25, 0.07, 0.14, base * 0.75, 'triangle');
                break;
            case 'announce':
                playTone(ac, 440, 0, 0.14, base * 0.9, 'triangle');
                playTone(ac, 554.37, 0.09, 0.14, base * 0.85, 'triangle');
                playTone(ac, 659.25, 0.18, 0.24, base * 0.85, 'sine');
                break;
            case 'tick':
                playTone(ac, 720, 0, 0.045, base * 0.28, 'sine');
                break;
            default:
                break;
        }
    }

    return { play };
})();
