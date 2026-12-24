# Claude Code voice alerts

Short spoken clips that tell you what Claude Code is doing without you watching the
screen. Bundled with the installer and wired up automatically. Pure **Node.js** (the
runtime the installer already sets up) plus the bundled `.wav` clips — no Python, no
PowerShell. The installer also adds the small Linux program that plays them (`paplay`).

## The four alerts (and when each fires)

| Alert | Plays when | Hook (event) |
|-------|-----------|--------------|
| **done** | Claude has genuinely finished the task — nothing left to do | on-demand (Claude runs it) |
| **permission** | The numbered **1. Yes / 2. No** confirm appears and you must pick | `PermissionRequest` |
| **waiting** | Claude's last reply asked you something and you haven't answered (~60s idle), or a question box / plan approval is up | `Notification` (idle only) + those two prompts |
| **save** | You must go do something by hand (manual intervention) | on-demand (Claude runs it) |

`done` and `save` are **on-demand**: Claude plays them itself when it has truly finished
or needs you to act by hand. They are **not** tied to a hook — in particular not to
`Stop`, which fires at the end of *every* turn (not at true task completion), so wiring
`done` there made it announce on every turn.

`permission` fires **only** on a real interactive confirm — never on an auto-approved
tool. `waiting` is filtered to the idle notification (`matcher: "idle_prompt"`), so it
never fires just because a permission prompt appeared (that's `permission`'s job). This
matters: an earlier version put the permission clip on `Notification`, which also fires
on idle, so it announced "permission required" when none was needed.

Claude Code sends the idle notification after every reply, also when nothing was asked.
`play.js` therefore reads the last reply in the session and plays `waiting` only when it
holds a question mark (`?`, `؟` or `？`). When the reply can't be read, the clip plays.

## Regular vs Funny mode

Every alert has two recordings — a plain one and a joke one:

| Alert | Regular says | Funny says |
|-------|--------------|------------|
| done | "Done." | "Done. I'll pretend that took effort." |
| permission | "Permission required." | "Permission needed. I'm about to run a command I have feelings about." |
| waiting | "Attention required." | "Waiting for you. I've been very patient." |
| save | "Manual intervention." | "About to delete things. Last chance to press escape." |

Clips live in `regular/<name>.wav` and `funny/<name>.wav`; `config.json` `"mode"`
selects the set and `play.js` falls back `funny → regular → flat`, so a missing funny
clip never goes silent. Switch any time (applies immediately):

- Double-click **Regular Sounds ON** / **Funny Sounds ON**
- or `node voice.js mode regular|funny`

## Make it your own — write your own jokes (in any language)

Every clip is a plain `.wav` file, so you can swap in your own recording. Want Claude to
deliver *your* punchline — or to speak Hebrew, Arabic, or any other language? Record it
and drop it in.

1. Record a short clip (1–3 seconds works best) and save it as a `.wav`.
2. Name it exactly `done.wav`, `permission.wav`, `waiting.wav`, or `save.wav`.
3. Put it in the matching set: `funny/` for the joke clips, `regular/` for the plain
   ones. After install these live in `~/.claude/sounds/funny/` and
   `~/.claude/sounds/regular/`. On Windows that folder is inside Ubuntu: type
   `\\wsl.localhost` in File Explorer's address bar, then open your Ubuntu, `home`, your
   user name, `.claude`, `sounds`.
4. Double-click **Test Sounds** to hear it. Nothing else to configure — `config.json`
   `"mode"` decides which set plays.

- **Any language.** `play.js` plays the file by name, so the voice and language are
  whatever you record — Hebrew, Arabic, English, your own voice, all fine. (Built-in
  voice packs in more languages are planned; recording your own works today.)
- **Mix and match.** Replace just one clip (say a funnier `done.wav`) and leave the rest.
- **Never goes silent.** The fallback is `funny → regular → flat`, so if you record only
  a Hebrew `funny/done.wav`, every other alert still plays.
- **Your recording stays.** Starting or updating Kivun never replaces a clip that is
  already there. To get a bundled clip back, delete your recording and start Kivun again
  (on native Linux, run the installer again).

## How playback works per platform

| Platform | Player | Notes |
|----------|--------|-------|
| Windows  | `cscript play.vbs` (Windows Media Player COM) | No PowerShell — avoids antivirus false positives |
| macOS    | `afplay` | Built in |
| Linux / WSL | `paplay` then `aplay` | The installer adds `paplay` (package `pulseaudio-utils`). From WSL the sound reaches Windows through WSLg; without WSLg the alerts are silent |

## The repeat reminder — OFF by default

When Claude has asked you something and you've gone idle, an optional reminder repeats the
**waiting** clip every couple of minutes until you respond (capped at 15). It is **off by default** so you are never
nagged. Turn it on with `node voice.js repeat on`; off with `node voice.js repeat off`.
It stops the instant you type a prompt (`UserPromptSubmit`) or Claude runs its next
tool (`PostToolUse`).

## Trigger log — `alerts.log` (debug "why did I hear that?")

Every time a sound *would* fire, `play.js` appends one line to `alerts.log` in this
folder — even when sound is OFF, or when the last reply asked nothing. Open it with
**View Alert Log** (or `node voice.js log`). Each line shows **when**, **which
project/session**, **why** (which hook event), and **which .wav** ran:

```
2026-06-27 21:22 | alert=permission | event=PermissionRequest | type=default | wav=regular\permission.wav | why=tool=Bash: npm install foo | project=VBAConverter | session=node-AAA | path=...
```

**Spot a *fake* permission alert:** a real one reads `event=PermissionRequest`. If you
ever see `alert=permission | event=Notification`, that line came from an **old session**
started before the hooks were wired (hooks load only at startup) — restart that Claude
window and it stops. The log self-trims to the last 2000 lines.

## Controls

On Windows, double-click the `.cmd` files in `%LOCALAPPDATA%\Kivun-WSL\sounds`. They change
the alerts inside Ubuntu, where Kivun plays them. On macOS use the `.command` files. Or run
the command:

| File | Command | Does |
|------|---------|------|
| **Sound ON** | `voice.js on` | enable all alerts |
| **Sound OFF** | `voice.js off` | silence everything + stop any nag |
| **Regular Sounds ON** | `voice.js mode regular` | use the plain clips |
| **Funny Sounds ON** | `voice.js mode funny` | use the joke clips |
| **Test Sounds** | — | play all four alerts in the current mode |
| **View Alert Log** | `voice.js log` | show `alerts.log` — when/why each sound fired |
| — | `voice.js repeat on\|off` | repeat reminder (off by default) |
| — | `voice.js status` | show current settings |

## config.json

```json
{ "enabled": true, "mode": "regular", "repeat_enabled": false, "repeat_minutes": 2 }
```

`enabled`, `mode`, and `repeat_*` are re-read on every play, so they apply
**immediately**. The hooks themselves load only when Claude Code starts, so a fresh
install takes effect in the next session.

## Files

| File | Role |
|------|------|
| `play.js` | Plays one alert: `node play.js done\|permission\|waiting\|save` |
| `play.vbs` | Windows player used by `play.js` (no PowerShell) |
| `reminder.js` | The repeat reminder: `arm` / `disarm` / internal `wait` |
| `voice.js` | All controls (on/off, mode, repeat, status, test) |
| `configure-sound-hooks.js` | Deploys to `~/.claude/sounds` and merges the hooks (idempotent) |
| `config.json` | `enabled` + `mode` + `repeat_enabled` + `repeat_minutes` |
| `regular/`, `funny/` | The two clip sets (`done/permission/waiting/save.wav`) |
| `alerts.log` | Trigger log — auto-created at runtime; when/why each alert fired |
| `*.cmd` / `*.command` | Double-click launchers |
| `run-in-ubuntu.cmd` | Used by the `.cmd` files: runs their command in the Ubuntu that Kivun uses |

Kivun copies this whole folder (including `regular/` and `funny/`) to
`~/.claude/sounds/` and wires the hooks with `node configure-sound-hooks.js`: on every
start on Windows, at install on Linux. Re-running that command is safe — it keeps your
`config.json` and the clips already there, replaces only its own hooks and leaves every
other setting untouched. If `~/.claude/settings.json` is not valid JSON, the command leaves
the file exactly as it is and says so.
