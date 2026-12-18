<div align="center">

# Core Solutions Chat (`cs-chat`)

**A modern, compact, zero-idle-overhead custom chat resource for FiveM.**

[![Version](https://img.shields.io/badge/version-1.0.0-5B8DEF?style=flat-square)](https://github.com/EpicZay/Core-Chat/releases)
[![FiveM](https://img.shields.io/badge/FiveM-cerulean%20%7C%20Lua%205.4-F40552?style=flat-square)](https://fivem.net)
[![Frameworks](https://img.shields.io/badge/frameworks-ESX%20%7C%20QBCore%20%7C%20Qbox%20%7C%20Standalone-34C78A?style=flat-square)](#installation)
[![Idle](https://img.shields.io/badge/resmon%20idle-0.00ms-2FB8C6?style=flat-square)](#performance)
[![Locales](https://img.shields.io/badge/locales-EN%20%7C%20DE%20%7C%20FR%20%7C%20ES%20%7C%20NL-8E74F7?style=flat-square)](#configuration)
[![License](https://img.shields.io/badge/license-MIT-9EA7B3?style=flat-square)](LICENSE)

[Demo](#preview) · [Features](#features) · [Screenshots](#screenshots) · [Installation](#installation) · [Configuration](#configuration) · [Exports](#compatibility--exports) · [Issues](https://github.com/EpicZay/Core-Chat/issues)

<br />

<img src="docs/demo.gif" alt="Core Solutions Chat Demo" width="840" />

</div>

---

## Why Core Solutions Chat?

Most free FiveM chat resources are either dated theme reskins or heavy frontend bundles with constant tick loops. **Core Solutions Chat** is built from scratch with **Lua 5.4, HTML, CSS, and vanilla JavaScript** — zero build step, drop-in `provide 'chat'` compatibility, and smooth animations with **near-zero idle CPU usage**.

---

## Features

- **Modern, Compact UI** — Dark translucent slate panel with subtle gradients, 1px borders, rounded corners, tabular numbers, and customizable accent colors (no excessive glow or oversized boxes).
- **Smooth Animations** — Fluid message entrances, fade-out exits after inactivity, channel transitions, and animated popovers.
- **Multi-Channel System** — `All`, `Local`, `OOC`, `RP`, `PM`, and permission-gated `Staff` tabs with unread badges (red highlight for `@mentions`).
- **Roleplay & Utility Commands**:
  - Proximity chat (default in `All` & `Local`, Routing Bucket aware, optional distance tag)
  - `/ooc` (`/g`) global out-of-character & `/looc` (`/b`) local OOC
  - `/me` & `/do` with optional zero-idle-cost 3D overhead text
  - `/pm <id> <message>` (`/w`, `/msg`, `/whisper`) & `/r <message>` quick reply
  - `/sc <message>` (`/staff`, `/a`) staff-only chat
  - `/announce <message>` (`/ann`) server-wide announcements
  - `/clear` (personal) & `/clearall` (staff)
  - `/chat` (`/chatsettings`) opens interactive settings panel
- **Smart Autocomplete** — Live `/` command search with descriptions, category badges, alias indicators, active-argument hints, automatic server command discovery, and `@mention` player autocomplete.
- **Message History** — Cycle previously sent commands and messages with `↑` / `↓` (persisted via FiveM KVP).
- **Mentions & Subtle Chimes** — `@id` or `@firstname` highlights messages and plays a subtle Web Audio API chime (no external audio files needed).
- **Role Badges, Job Labels & IDs** — Priority-ordered role badges (`OWNER`, `ADMIN`, `MOD`, `SUPPORT`, `VIP`), automatic **ESX / QBCore / Qbox** job badges (with optional `showOnlyOnDuty`), and server IDs.
- **Emoji Picker** — Searchable Unicode categories with recent history.
- **Interactive Personal Settings** — Live side-by-side controls for corner position, accent color (presets + custom hex picker), opacity, font size, width, height, fade duration, compact mode, badge toggles, and audio volume + test chimes. Persisted per player via FiveM KVP.
- **Flexible Mouse Cursor Behavior** — Unlock the mouse automatically on open or use keyboard-only mode (`Config.UnlockMouse = false`) with an instant toggle button and hotkey (`F2` / `/chatcursor`).
- **Server-Side Security** — Sliding-window anti-spam, duplicate detection, temporary auto-mute, UTF-8 length caps, control/zero-width character stripping, XSS-safe DOM rendering (zero `innerHTML`), optional URL & word filters, and optional Discord webhook logging.
- **5 Locales Included** — `en`, `de`, `fr`, `es`, and `nl` out of the box.
- **Framework Ready** — Native **Qbox (`qbx_core`)**, **QBCore (`qb-core`)**, **ESX (`es_extended`)**, and **Standalone** support (`qbx_core` is detected before `qb-core`).

---

## Screenshots

| Overview | Live Settings (Appearance) |
| :---: | :---: |
| ![Chat Overview](docs/01-overview.png) | ![Chat Settings Appearance](docs/04-settings.png) |

| Command Autocomplete | Emoji Picker |
| :---: | :---: |
| ![Command Autocomplete](docs/02-autocomplete.png) | ![Emoji Picker](docs/03-emoji-picker.png) |

<p align="center">
  <img src="docs/05-theme-showcase.png" alt="Emerald Accent & Display Settings" width="88%" />
</p>

---

## Installation

1. Clone or download the latest release into your server's `resources/` folder:
   ```bash
   git clone https://github.com/EpicZay/Core-Chat.git cs-chat
   ```
2. **Disable the default FiveM `chat` resource** in your `server.cfg` (comment out or remove `ensure chat`).
3. Ensure `cs-chat` after your framework resource (if using ESX, QBCore, or Qbox):
   ```cfg
   # disable default chat
   # ensure chat

   ensure cs-chat
   ```
4. *(Optional)* Configure ACE permissions for staff/VIP roles in `server.cfg`:
   ```cfg
   add_ace group.admin cschat.admin allow
   add_ace group.mod cschat.mod allow
   add_ace group.support cschat.support allow
   add_ace identifier.license:YOUR_LICENSE_HERE cschat.owner allow
   ```
5. Edit `config.lua` to match your framework, locale, channels, roles, job badges, and anti-spam rules.
6. Restart your server.

> **UI Preview:** Open `web/index.html` directly in any browser to preview and test the UI, autocomplete, emoji picker, and settings panel without launching FiveM.

---

## Keybindings

Players can rebind any key under **GTA V Settings → Key Bindings → FiveM**.

| Key | Action |
| :---: | :--- |
| `T` | Open chat |
| `/` | Open chat directly in command mode |
| `F2` | Toggle mouse cursor on/off while chat is open (also `/chatcursor` or header button) |
| `Tab` | Accept autocomplete suggestion (or cycle channels when closed) |
| `Shift + Tab` | Cycle channels |
| `↑` / `↓` | Navigate autocomplete menu or message history |
| `Enter` | Send message / execute command |
| `Esc` | Close active popover or close chat |

---

## Configuration

<details>
<summary><b>Click to expand <code>config.lua</code> reference</b></summary>

<br />

| Section | Purpose |
| :--- | :--- |
| `Config.Framework` | `'auto'`, `'standalone'`, `'esx'`, `'qbcore'`, or `'qbox'` (`'qbbox'` / `'qbx'` / `'qb'` aliases accepted) |
| `Config.Locale` | `'en'`, `'de'`, `'fr'`, `'es'`, or `'nl'` |
| `Config.OpenKey` / `Config.CommandKey` | Default `RegisterKeyMapping` keys |
| `Config.UnlockMouse` / `Config.CursorToggleKey` | Auto-unlock mouse on open or toggle with hotkey (`'f2'` by default) |
| `Config.Defaults` | Default position, accent, opacity, font size, fade timer, toggles |
| `Config.AccentPresets` | Accent swatches shown in the Settings panel |
| `Config.Channels` | Channel tabs, send modes, placeholders, permission gates |
| `Config.Proximity` | Distances for local/LOOC/me/do and routing bucket isolation |
| `Config.HeadText` | 3D floating `/me` and `/do` overhead text settings |
| `Config.Roles` | Priority-ordered role badges (ACE, framework groups, license IDs) |
| `Config.Jobs` | Custom ESX/QBCore/Qbox job badge labels, colors & `showOnlyOnDuty` |
| `Config.Commands` | Enable/disable, rename, add aliases, and set cooldowns |
| `Config.AntiSpam` | Sliding-window rate limit, duplicate check, auto-mute rules |
| `Config.Sanitizer` | HTML neutralization, invisible-char strip, URL & word filters |
| `Config.Mentions` | Max mentions per message & sync interval |
| `Config.Compatibility` | Legacy `chatMessage` event, color codes, markdown, command discovery |
| `Config.Logging` | Console and optional Discord webhook logging |

### Permissions

Each role in `Config.Roles` grants capabilities (`staff`, `announce`, `clearall`, `bypass_spam`, `mute`). A role matches if the player satisfies **any** of:
- `ace`: `IsPlayerAceAllowed(src, role.ace)`
- `groups`: ESX group, QBCore permission, or Qbox ACE/group (`group.<name>`, `HasPermission`, `HasGroup`)
- `licenses`: exact identifier string (`license:...`, `discord:...`, etc.)

Direct ACE overrides are also supported:
```cfg
add_ace group.admin cschat.perm.staff allow
add_ace group.admin cschat.perm.announce allow
add_ace group.admin cschat.perm.clearall allow
add_ace group.admin cschat.perm.bypass_spam allow
```

</details>

---

## Compatibility & Exports

`cs-chat` declares `provide 'chat'` in `fxmanifest.lua` and handles standard FiveM chat events (`chat:addMessage`, `chat:addTemplate`, `chat:addSuggestion`, `chat:addSuggestions`, `chat:removeSuggestion`, `chat:clear`, `chat:addMode`, `chat:removeMode`, `_chat:messageEntered`, and `chatMessage`).

<details>
<summary><b>Click to expand Server & Client Export examples</b></summary>

<br />

### Server Exports

```lua
-- Standard compatible message broadcast
exports['cs-chat']:addMessage(targetSource, {
    color = { 91, 141, 239 },
    args = { 'Dispatch', 'Robbery reported at Pacific Standard.' }
})

-- Rich custom message with badges & channel targeting
exports['cs-chat']:sendCustomMessage(-1, {
    channel = 'all',
    type = 'system',
    variant = 'info',
    tag = 'EVENT',
    message = 'Double XP is now active for the next 2 hours!'
})

-- Add autocomplete suggestion
exports['cs-chat']:addSuggestion(source, '/revive', 'Revive a player', {
    { name = 'id', help = 'Target server ID' }
})

-- Permission & moderation helpers
local isStaff = exports['cs-chat']:hasPermission(source, 'staff')
exports['cs-chat']:mutePlayer(source, 60)
exports['cs-chat']:unmutePlayer(source)

-- Register message hook (compatible with default chat)
exports['cs-chat']:registerMessageHook(function(source, outMessage, hookRef)
    -- hookRef.cancel() or hookRef.updateMessage({ args = { ... } })
end)
```

### Client Exports

```lua
exports['cs-chat']:open('/me ')
exports['cs-chat']:close()
local open = exports['cs-chat']:isOpen()
exports['cs-chat']:clear()
exports['cs-chat']:addMessage({ args = { 'Notice', 'Welcome back!' } })
exports['cs-chat']:addSuggestion('/hud', 'Toggle HUD visibility')
```

</details>

---

## Performance

- **Client Lua (`0.00ms` idle):** Zero tick loops in normal operation. Keybinds use `RegisterKeyMapping`. The 3D `/me`/`/do` overhead text thread starts only when text is active and terminates immediately once empty.
- **NUI (`~0%` idle CPU):** No `requestAnimationFrame` loops or `setInterval` polling. Message expiration uses a single scheduled `setTimeout` for the earliest expiring message, and collapsed pills avoid stacked per-node `backdrop-filter`.
- **Server Lua:** Anti-spam and sanitization run only on message receipt; the `@mention` player list syncs only when the snapshot hash changes.

---

## In-Game Release Test Checklist

Before deploying to a live server, run a quick 2-player check:

- [ ] Confirm default `chat` is stopped/commented and `ensure cs-chat` starts cleanly with no console errors.
- [ ] Check `resmon` while chat is idle — verify client usage sits at `0.00ms`.
- [ ] Test local proximity chat inside and outside `Config.Proximity.defaultDistance` (and across routing buckets).
- [ ] Test `/ooc`, `/looc`, `/me`, `/do` (with 3D head text), `/pm <id> <msg>`, and `/r <msg>`.
- [ ] Verify `@id` / `@name` mention highlighting and subtle notification sound.
- [ ] Verify `/sc`, `/announce`, and `/clearall` permissions for both staff and regular players.
- [ ] Test `Config.UnlockMouse = true` and `false` + `F2` cursor toggle and `/chat` settings persistence across reconnects.
- [ ] Verify at least one external script calling `chat:addMessage` / `chat:addSuggestion` renders correctly.

---

## Project Structure

```text
cs-chat/
├── fxmanifest.lua
├── config.lua
├── LICENSE
├── README.md
├── docs/
│   ├── index.html          # Optional GitHub Pages landing page
│   ├── demo.gif
│   ├── 01-overview.png
│   ├── 02-autocomplete.png
│   ├── 03-emoji-picker.png
│   ├── 04-settings.png
│   ├── 05-theme-showcase.png
│   └── preview.png
├── locales/
│   ├── de.lua
│   ├── en.lua
│   ├── es.lua
│   ├── fr.lua
│   └── nl.lua
├── shared/
│   ├── constants.lua
│   └── utils.lua
├── bridge/
│   ├── client.lua
│   └── server.lua
├── server/
│   ├── antispam.lua
│   ├── commands.lua
│   ├── main.lua
│   ├── permissions.lua
│   └── sanitizer.lua
├── client/
│   ├── headtext.lua
│   ├── main.lua
│   ├── preferences.lua
│   └── suggestions.lua
└── web/
    ├── index.html
    ├── styles/
    │   ├── tokens.css
    │   ├── main.css
    │   └── components.css
    └── js/
        ├── sanitizer.js
        ├── sound.js
        ├── emojis.js
        ├── state.js
        ├── ui.js
        ├── components.js
        └── app.js
```

---

## Contributing & Support

Found a bug or have a feature idea? Open an issue or pull request on [EpicZay/Core-Chat](https://github.com/EpicZay/Core-Chat/issues).

## License

Released under the [MIT License](LICENSE) — © 2026 **Core Solutions**. Free to use, customize, and share.
