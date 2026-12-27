<p align="center">
  <img src="assets/Kivun_Terminal_Hero.png" width="700" alt="Kivun Terminal - RTL Claude Code on Windows and Linux">
</p>

<p align="center">
  <strong>For Hebrew, Arabic and Persian replies right to left on Windows, start with <a href="https://github.com/noambrand/Launchpad-CLI">Launchpad CLI</a>, the main product.</strong><br>
  One installer, no WSL, no administrator rights, and features arrive there first.<br>
  Choose Kivun Terminal when the whole screen has to read right to left (tool output, question boxes, permission prompts and the input box), or when you work on a Linux desktop.<br>
  Launchpad in your language: <a href="https://github.com/noambrand/Launchpad-CLI">English</a> &bull; <a href="https://github.com/noambrand/Launchpad-CLI#%D7%A2%D7%91%D7%A8%D7%99%D7%AA">עברית</a> &bull; <a href="https://github.com/noambrand/Launchpad-CLI/blob/main/README.ar.md">العربية</a> &bull; <a href="https://github.com/noambrand/Launchpad-CLI/blob/main/README.fa.md">فارسی</a>
</p>

<p align="center">
  <img src="assets/kivun-demo.gif" width="700" alt="Kivun Terminal demo: a Hebrew request, Claude's answer and a question box, right to left, with the status line below">
</p>

<p align="center">
  <em>📹 A Hebrew request, Claude's answer and a question box, all right to left, with the status line below, in the real Kivun window.</em>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT License"></a>
  <a href="https://github.com/noambrand/kivun-terminal-wsl/releases/latest"><img src="https://img.shields.io/github/v/release/noambrand/kivun-terminal-wsl?label=version&color=brightgreen&cb=v1.5.2" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/platform-Windows%20%7C%20Linux-lightgrey" alt="Platform">
  <img src="https://img.shields.io/badge/RTL%20languages-11-orange" alt="11 RTL Languages">
  <a href="https://github.com/noambrand/kivun-terminal-wsl/stargazers"><img src="https://img.shields.io/github/stars/noambrand/kivun-terminal-wsl?style=flat&color=yellow" alt="GitHub Stars"></a>
  <img src="https://img.shields.io/github/last-commit/noambrand/kivun-terminal-wsl?label=last%20commit&color=brightgreen" alt="Last Commit">
  <img src="https://img.shields.io/badge/downloads-2862%2B-blue" alt="Total Downloads">
</p>

<h3 align="center">Real RTL Claude Code terminal. Hebrew, Arabic, Persian, Urdu and 8 more - rendered correctly, on Windows and Linux.</h3>

<p align="center"><sub><strong>macOS support deprecated as of v1.2.4</strong> - in our 2026-05 tests no native Mac terminal rendered mixed Hebrew+English correctly. Gal Tidhar's guide describes a working setup: <a href="https://gal.tidhar.org.il/blog/hebrew-terminal/">I made my terminal speak Hebrew</a>. <a href="mac/README.md">Details &amp; uninstall instructions →</a></sub></p>

<p align="center">
  <a href="#quick-start">Quick Start</a> &bull;
  <a href="#kivun-terminal-or-launchpad-cli">Kivun or Launchpad?</a> &bull;
  <a href="#bidi-wrapper">BiDi Wrapper</a> &bull;
  <a href="#tech-stack">Tech Stack</a> &bull;
  <a href="#configuration">Configuration</a> &bull;
  <a href="docs/CHANGELOG.md">Changelog</a> &bull;
  <a href="docs/TROUBLESHOOTING.md">Troubleshooting</a>
</p>

---

<table align="center" border="0" cellspacing="0" cellpadding="6"><tr>
<td valign="middle"><img src="https://flagcdn.com/20x15/gb.png" alt="GB" width="20" height="15"></td>
<td valign="middle"><a href="#english"><b>English</b></a></td>
<td valign="middle"><img src="https://flagcdn.com/20x15/il.png" alt="IL" width="20" height="15"></td>
<td valign="middle"><a href="#%D7%A2%D7%91%D7%A8%D7%99%D7%AA"><b>עברית</b></a></td>
<td valign="middle">🌐</td>
<td valign="middle"><a href="README.ar.md"><b>العربية</b></a></td>
<td valign="middle">🌐</td>
<td valign="middle"><a href="README.fa.md"><b>فارسی</b></a></td>
</tr></table>

## English

## Kivun Terminal or Launchpad CLI?

**For most people, the recommended choice is [ClaudeCode Launchpad CLI](https://github.com/noambrand/Launchpad-CLI)**, by the same author. It runs on Windows and macOS without WSL or administrator rights, sets up Claude Code, Codex, GitHub Copilot or Antigravity, and on Windows shows Claude's Hebrew, Arabic and Persian replies right to left.

Choose Kivun Terminal only when one of these is a must:

- **You work on a Linux desktop.** Kivun installs with apt, dnf, pacman or zypper. Launchpad has no Linux version.
- **On Windows, Claude Code has to run inside Ubuntu (WSL2)**, with Linux tools and paths, in a Konsole window.
- **Right to left has to cover the whole screen**, not only Claude's replies: tool output, question boxes, permission prompts and the input box. Right-to-left text you copy with the mouse also pastes in the right order.

|  | Launchpad CLI | Kivun Terminal |
|---|---|---|
| **Windows** | ✅ Runs in Windows Terminal, no administrator rights | ✅ Runs Claude Code in Ubuntu on WSL2, in a Konsole window. If WSL is missing, the installer asks for administrator permission and a reboot to add it |
| **macOS** | ✅ Claude Code | ❌ |
| **Linux** | ❌ | ✅ apt / dnf / pacman / zypper |
| **AI agents** | Claude Code, plus Codex, GitHub Copilot and Antigravity on Windows | Claude Code |
| **Claude hands work to Codex** (`/codex:review`, `/codex:rescue`) | ✅ Windows | ❌ |
| **Claude's Hebrew / Arabic / Persian replies, right to left** | ✅ On Windows, with Claude Code, plus a preview above the input box while you type | ✅ |
| **Right to left in tool output, question boxes and the input box** | ❌ | ✅ |
| **Copying right-to-left text** | `/copy` copies Claude's last reply as clean text | Mouse copy keeps the right order |
| **Live status bar** | Model, context, tokens, session and weekly limits with a countdown and the exact day and hour of each reset, your plan and the Claude Code version | Model, context, tokens, session and weekly limits with a countdown and the exact day and hour of each reset, your plan and the Claude Code version |
| **Voice alerts** | 5 alerts, regular or funny, in 11 voices | 4 alerts, regular or funny, in one voice |
| **Folder picker, saved projects, terminal color, right-click "Open with…"** | ✅ | ✅ |
| **Work continues by itself after a usage limit resets** | ✅ Claude Code does it | ✅ Claude Code does it |

**[Get Launchpad CLI →](https://github.com/noambrand/Launchpad-CLI)**

> Technical details (BiDi wrapper, RLM injection, Konsole 23.x workarounds, etc.) live in the rest of this README and in [`docs/`](docs/) for anyone who wants them.

<p align="center">
  <a href="https://github.com/noambrand/kivun-terminal-wsl/releases/latest/download/Kivun_Terminal_Setup.exe"><img src="https://img.shields.io/badge/Download%20for%20Windows-0078D6?style=for-the-badge&logo=data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCIgZmlsbD0iI2ZmZmZmZiI%2BPHBhdGggZD0iTTAgMy40NDkgOS43NSAyLjF2OS40NTFIMG0xMC45NDktOS42MDJMMjQgMHYxMS40SDEwLjk0OU0wIDEyLjZoOS43NXY5LjQ1MUwwIDIwLjY5OU0xMC45NDkgMTIuNkgyNFYyNGwtMTIuOS0xLjgwMSIvPjwvc3ZnPg%3D%3D&logoColor=white" alt="Download for Windows" height="42"></a>
  &nbsp;
  <a href="https://github.com/noambrand/kivun-terminal-wsl/releases/latest"><img src="https://img.shields.io/badge/Download%20for%20Linux-FCC624?style=for-the-badge&logo=linux&logoColor=black" alt="Download for Linux" height="42"></a>
</p>

## What's included out of the box

<p align="center">
  <img src="assets/picker.png" alt="The Kivun Terminal window. Step 1, Choose your project folder: saved projects, a path box and Browse. Step 2, Choose how Claude works: the model and the conversation. Then Advanced options, Save as a project, Cancel and Launch Kivun Terminal" width="780">
</p>

- **Saved projects** - **Save as a project...** beside Launch keeps the folder, the model, the conversation choice, the flags, the startup slash-commands and the environment variables under a name of your own. From then on the project stands at the top of the window, and one click brings all of it back. A project keeps its folder when you launch another folder once; the **Save folder** button beside the path box changes it. A project's env vars (`ANTHROPIC_API_KEY`, `DEBUG`, custom `MCP_*`, …) are propagated through `WSLENV` on Windows / `export` on Linux so they reach the Claude Code session. Values are masked in the resolved-command preview by default for screenshot safety; click `👁 show values` to reveal.
- **A window that asks two things**, opened by the desktop shortcut (screenshot above) - **1** your project folder (click **Browse...**, or type or paste its path) and **2** how Claude works (Opus / Sonnet / Haiku; start fresh, continue the last conversation or pick an earlier one). Under **Advanced options**: one-click **Quick options** (Respond in Hebrew, Plan first, Auto, High / Extra high / Max effort, Auto-accept file edits, Read-only, etc.), and a textarea for startup slash commands like `/voicemode:converse`.
- **Right-click "Open with Kivun Terminal"** on any folder in File Explorer - launches straight into that folder, skipping the picker.
- **Live two-line statusline** at the bottom of every Claude Code session - model, context %, tokens of the main conversation and of its helper agents, session duration, 5-hour / 7-day usage with a countdown and the exact day and hour of each reset, your plan and the Claude Code version.
- **Choose your terminal background color** for Konsole, right in the folder picker's **Advanced options** (or via `TERMINAL_COLOR=` in the config). Light-blue Kivun (`#C8E6FF`) on by default; switch to `dark`, `black`, `white`, `default` (your emulator's own theme), or any custom hex like `#1e1e2e`. Text color is picked automatically for readability. **Apply now** shows a color change in a new tab (Ctrl+Shift+T) right away; otherwise it applies on your next launch.
- **Cap WSL's memory** from the folder picker's **Advanced options** — WSL2 runs a small Linux VM that can hold a lot of RAM. Set a limit (saved to your `.wslconfig`); it takes effect after WSL next restarts.
- **BiDi wrapper** that fixes Hebrew/Arabic/Persian rendering bugs in Claude Code's TUI (see [BiDi Wrapper](#bidi-wrapper) below for the seven specific fixes).
- **Auto-installs everything** - WSL2 + Ubuntu + Konsole + Node.js + Claude Code itself, on a clean Windows machine. The installer asks once and handles the rest.

## Quick Start

### Windows

> ⚠️ **Install in this exact order.** Almost every install problem comes from skipping step 2 (Run as administrator).

1. **[Download `Kivun_Terminal_Setup.exe`](https://github.com/noambrand/kivun-terminal-wsl/releases/latest/download/Kivun_Terminal_Setup.exe)** from the latest release.
2. **Right-click the file → `Run as administrator`.** Do **not** just double-click it. This lets the installer set up WSL in one go - the most common failure ("WSL install not started") is simply a missing admin step.
3. If a **black window** appears asking to **create a Ubuntu user**: type a username (lowercase, no spaces), press Enter, then type a password and press Enter, twice. The password stays **invisible while you type** - that is normal, just keep typing.
4. If the installer asks you to **reboot**, reboot, then run the **same `.exe` again** with **right-click → `Run as administrator`** to finish.
5. **Installing takes about 5–15 minutes.** The progress bar may sit still for several minutes during the download, that's normal, not a freeze. It's done **only** when it shows **"Installation Complete"** with a **Finish** button, leave the window open until then.
6. Launch the **Kivun Terminal** desktop shortcut → pick a folder (browse the tree or paste a Windows path), or right-click any folder in File Explorer → **Open with Kivun Terminal**.

<details>
<summary>If something goes wrong: WSL not installed / SAC blocks / SmartScreen warning</summary>

- **WSL2 missing.** If the wizard says *"WSL is not installed"*, open **Terminal (Admin)**, run `wsl --install`, reboot, and re-run the installer. You only do this once per machine.
- <a id="windows-smartscreen"></a>**SmartScreen warning** (*"Windows protected your PC"*): click **More info** → **Run anyway**. The installer is code-signed by its verified publisher, but a brand-new signature still builds Microsoft's reputation signal over time, so the warning can appear for a while and fades as real downloads accumulate.
- **Smart App Control on Windows 11** (the harder block - *"Smart App Control blocked an app that may be unsafe"* with only an *Ok* button): SAC is very strict and may still block a newly signed app until it earns reputation. Open **Start** → search **Smart App Control** → set it to **Off**. SAC cannot be re-enabled without reinstalling Windows, so leave it off only if you're comfortable running other apps this way.
- **Still stuck? Send a 1-click report.** Download **[`kivun-diagnostics.cmd`](https://github.com/noambrand/kivun-terminal-wsl/releases/latest)** from the latest release (or open **"Kivun Diagnostics"** from the Start menu if it installed) and double-click it. It saves **`Kivun-Report.txt`** to your Desktop - email it to noambbb@gmail.com. No admin, nothing sent automatically.

</details>

### Linux

```bash
git clone https://github.com/noambrand/kivun-terminal-wsl.git
cd kivun-terminal-wsl
./linux/install.sh
```

Supports apt (Debian/Ubuntu), dnf (Fedora/RHEL), pacman (Arch/Manjaro), zypper (openSUSE). Installs Konsole, Node.js, Git, Claude Code, the BiDi wrapper, and right-click integrations for Nautilus + Dolphin.

### macOS

**Not supported as of v1.2.4.** In our 2026-05 tests no native macOS terminal rendered mixed Hebrew + English correctly (Apple Terminal lacks a BiDi engine, iTerm2 3.6.x mirrors Hebrew, WezTerm's `bidi_enabled` is half-broken in mixed scripts). Gal Tidhar's guide describes a working setup: [I made my terminal speak Hebrew](https://gal.tidhar.org.il/blog/hebrew-terminal/) (WezTerm with `bidi_enabled = true` plus the Miriam Mono CLM font). We have not tested it on a Mac. For Hebrew work on Mac, follow that guide or use a Windows or Linux machine. Full context, evidence, and uninstall instructions in [`mac/README.md`](mac/README.md). Existing v1.2.x Mac users can still download the deprecated `.pkg` from the [v1.2.3 release](https://github.com/noambrand/kivun-terminal-wsl/releases/tag/v1.2.3) for rollback purposes.

> First run on Windows or Linux requires a Claude Pro/Max subscription or an [Anthropic API key](https://console.anthropic.com).

## 🆘 Something not working?

**First launch is slow:** the very first time you open Kivun, the window can take about
**10–15 seconds** to appear (it sets up the Hebrew renderer and starts Claude). That's
normal — please wait a few seconds before assuming anything's wrong.

**Window is blank or only in the taskbar?** Open the **Start menu → "Repair Kivun
Display"** (one click). It restarts the part of Windows that draws Linux windows, then
open Kivun again. No commands to type — the installer also does this for you at the end of
setup, so you usually never need it.

### Send us a report (1 minute)

If that didn't help, or you see an error, please send us a small report. It tells us what
went wrong **on your computer** so we can fix it fast. This helps far more than describing
what you saw, and **it is the quickest way to get it solved.**

**If an error appeared, the report opens by itself — you don't have to do anything.**
Otherwise, click **Start** (the Windows button), type **Kivun Diagnostics**, and press
**Enter**.

Then it's just drag‑and‑drop:

1. A file called **Kivun-Report.txt** is saved to your **Desktop** and opens on screen.
2. A folder also opens with that file already **highlighted** — so you don't have to hunt
   for it.
3. **Drag the highlighted file** into either:
   - an **email** to **noambbb@gmail.com**, or
   - a **new post** at **<https://github.com/noambrand/kivun-terminal-wsl/issues>**

Nothing is sent on its own — you're in control. That's it; we'll take it from there.

## Status Bar

A two-line live status bar at the bottom of every Claude Code session - the same `statusline.mjs` ships in all three installers and registers into `~/.claude/settings.json` automatically:

> **MyProject** | 🟡 Sonnet 4.6 | Context 🟨🟨🟨🟨🟨⬜⬜⬜⬜⬜ 51% | main: 284K tokens | agents: 0 tokens | duration:24m
>
> Session 🟨🟨🟨🟨🟨🟨🟨🟨⬜⬜ 77% resets in 4h15m (Sun Jan 4 18:30) &nbsp;|&nbsp; Weekly 🟩🟩⬜⬜⬜⬜⬜⬜⬜⬜ 16% resets in 6d18h (Sun Jan 11 08:15) &nbsp;|&nbsp; Max &nbsp;|&nbsp; v2.1.334

| Field | What it shows |
|-------|---------------|
| **Model** | Active Claude model (color-coded: green = Opus, yellow = Sonnet/Haiku) |
| **Context** | % of context window consumed (green/yellow/red) |
| **main / agents** | Size of the main conversation at Claude's last reply (drops after `/compact`), and the tokens of its helper agents |
| **Session / Weekly** | Usage limit % with a countdown and the exact day and hour of the reset. On the Ultra plan, Session reads `unlimited` |
| **Plan and version** | Your Claude plan and the Claude Code version |

> **When do the numbers update?** The **Session / Weekly** percentages and the token
> counts change when Claude finishes a reply. The countdowns and the session duration
> move every minute, also while you are typing or reading. Before Claude's first reply
> the limits read `--`.

## Voice Alerts

Short spoken clips so you don't have to watch the screen, registered into
`~/.claude/settings.json` automatically and **on by default** — each tied to the moment
that actually means it:

| Alert | Plays when | Event |
|-------|-----------|-------|
| **done** | Claude has genuinely finished — nothing left to do | on-demand (Claude runs it) |
| **permission** | A genuine *allow this tool?* request (a file edit, a command) | `PermissionRequest` — real tool permissions only; question boxes & plan approval play *waiting* instead |
| **waiting** | Claude's last reply asked you something and you haven't answered (~60s idle), or a question / plan-approval prompt is up | `Notification` (idle) + reclassified prompts |
| **save** | Manual intervention — act by hand | on-demand |

**Regular or Funny mode** — every alert has a plain recording and a joke one (e.g. done:
*"Done."* vs *"Done. I'll pretend that took effort."*). Switch with **Regular Sounds ON** /
**Funny Sounds ON** or `node ~/.claude/sounds/voice.js mode regular|funny`. An optional
**repeat reminder** (off by default) re-plays the *waiting* clip every couple of minutes
after Claude has asked you something, until you respond.

Pure **Node.js** plus bundled `.wav` clips — no Python, no PowerShell. Toggle any time
with `node ~/.claude/sounds/voice.js on|off|mode <m>|repeat on|off|status`, or the
**Sound ON/OFF** / **Regular/Funny Sounds ON** launchers; settings live in
`~/.claude/sounds/config.json` (inside WSL).

**Make it yours — write your own jokes, in any language.** Every clip is a plain `.wav`
in `~/.claude/sounds/regular/` and `funny/`. Record your own punchlines, or clips in
Hebrew, Arabic, or any language, and drop them in as `done.wav`, `permission.wav`,
`waiting.wav`, or `save.wav`. Kivun never replaces a clip that is already there, so your
recordings stay. Full how-to in `sounds/README.md`.

### Turn all voice alerts off (one global switch)

The on/off setting is **global** — a single switch for **every project, every folder, and
every window**. It is **not** per project. Turning it off silences
**all** of it: the four alerts *and* the repeat reminder.

Two ways to do it, no commands needed:

1. **In the launcher's picker** — open Kivun Terminal's launcher, expand **Advanced options
   → 🔊 Sound alerts**, and set **Sounds: Off**. It saves the instant you click, so you can
   just close the window; you don't have to start a session.
2. **Double-click `Sound OFF.cmd`** in `%LOCALAPPDATA%\Kivun-WSL\sounds` (paste that path into
   File Explorer's address bar). It turns the alerts off inside Ubuntu, where they run.

**When does it take effect?** Immediately — in every window that's already open, with **no
restart**. (The setting is re-read before every sound, so the very next alert obeys it.) It
also **survives updates and reinstalls**, so once it's off it stays off until you set it back
to **On** the same way. Nothing is removed or uninstalled — it's a reversible switch. The
picker writes this setting inside the Ubuntu that Kivun uses, so it applies to every Claude
session there.

> **WSL/Linux note:** Kivun runs Claude Code inside WSL. The installer adds `paplay` (package
> `pulseaudio-utils`) to Ubuntu to play the clips, and WSLg carries the sound to Windows. On
> macOS and native Linux desktops the clips play directly.

## Terminal Theme

A custom **light-blue Kivun color scheme** (`#C8E6FF` background, dark text, blue cursor) ships with every installer and is enabled by default:

| Platform | What gets configured | File |
|---|---|---|
| Windows (WSL+Konsole) | `KivunTerminal.profile` + `ColorSchemeNoam.colorscheme` | `~/.local/share/konsole/` (WSL) |
| Linux (Konsole) | Same profile + color scheme | `~/.local/share/konsole/` |

Change it in the folder picker's **Advanced options**, or via `TERMINAL_COLOR=` in your config:
a named theme (`kivun`, `dark`, `black`, `white`), `default` to keep the terminal emulator's own
theme, or any custom hex color such as `TERMINAL_COLOR=#1e1e2e`. The text color is chosen
automatically for readability. **Apply now** regenerates the Konsole scheme so a new tab (Ctrl+Shift+T)
shows the color right away; the already-open window keeps its color until you relaunch (close all open
Kivun windows first).

## Terminal Font (Hebrew-friendly)

Kivun ships **Miriam Mono CLM at size 12** by default: a Hebrew-first monospace whose Hebrew glyphs fill the cell tightly, so Hebrew reads cleanly **without big gaps between letters**. If Miriam Mono CLM isn't installed, it falls back to **FreeMono**. You can change the font or size any time, right inside the terminal.

**To change the font** (in the Kivun / Konsole window):

1. Open the menu — the **☰ button in the top-right corner** (or press `Ctrl+Shift+M` to show the menu bar).
2. **Edit Current Profile** → **Appearance** tab → **Select Font**.
3. Pick a font and size (e.g. **Miriam Mono CLM**, 12) → **OK** → **OK**.

**Fonts that render Hebrew well (no gaps):**

| Font | How to get it | Notes |
|---|---|---|
| **Miriam Mono CLM** | ships with the installer (`fonts-culmus`) | Kivun's default, Hebrew-first design, the nicest Hebrew, plainer Latin |
| **FreeMono** | ships with the installer (`fonts-freefont-ttf`) | Automatic fallback, tight Hebrew, broad coverage |
| **Liberation Mono** | usually already installed | Good Hebrew, Courier-like Latin |
| **Cascadia Mono** | `sudo apt install fonts-cascadia-code` (Ubuntu 24.04+) | Matched Hebrew/Latin stroke weights |

**Avoid for Hebrew:** *DejaVu Sans Mono* and *Noto Sans Mono* — their Hebrew letters sit narrow in the monospace cell, so words look split apart (e.g. קריפטו appears as separated letters). Full reference: [`docs/FONTS.md`](docs/FONTS.md).

## Copy, paste & colors

- **Copy/paste:** select text and press **`Ctrl+Shift+C`** to copy, **`Ctrl+Shift+V`** to paste (or right-click → Copy / Paste). Plain **`Ctrl+C`** does **not** copy in a terminal — it interrupts the running command. Copied Hebrew keeps its correct logical order, so it pastes cleanly into any editor.
- **Colored words** in Claude's replies (bold, headings, code, file/folder names) are normal markdown formatting, **not** a rendering bug.

## BiDi Wrapper

v1.1.0 ships a `kivun-claude-bidi` Node.js wrapper that pipes Claude Code's output through a state machine doing seven complementary fixes for known Konsole BiDi limitations. Every fix here was added in response to a specific user-visible Hebrew rendering bug; cumulatively they make Hebrew/English mixed terminal output behave the way `<bdi>` makes it behave in HTML.

| Fix | What it does | Solves | Default |
|---|---|---|---|
| **RLE/PDF bracketing of Hebrew runs in LTR paragraphs** | Wraps every Hebrew run in `U+202B` / `U+202C` *only* when the surrounding paragraph is LTR | Hebrew embedded in English needs an explicit direction marker; otherwise BiDi sees Hebrew chars as just another part of the LTR flow | on |
| **Line-start RLM injection** | Inserts `U+200F` at the start of any line whose first strong char is RTL | Fixes Claude's `● שלום` first-line LTR bug ([anthropics/claude-code#39881](https://github.com/anthropics/claude-code/issues/39881)) | on |
| **Bullet-strip** (v1.1.8) | Removes the leading `●` from Hebrew bullet lines so the line's first visible char is Hebrew | Konsole 23.x classifies `●` as a direction-anchoring neutral; without strip, lines stay LTR even with line-start RLM | on |
| **Strip-incoming bidi controls** (v1.1.9) | Strips embedding (`U+202A`–`U+202E`) and isolate (`U+2066`–`U+2069`) marks from Claude's stream; preserves LRM/RLM | Stops upstream-emitted bidi controls from compounding with wrapper-injected RLM and producing nondeterministic positioning | auto |
| **Flatten colors on RTL lines** (v1.1.10) | Strips ANSI SGR (CSI`...m`) sequences from any line whose first strong char is Hebrew so the line is one attribute run | Konsole's BiDi only runs within continuous-attribute regions; color changes split the BiDi run and Qt mispositions the resulting fragments | on |
| **No per-run RLE/PDF on RTL lines** (v1.1.11) | When the line is already RTL via line-start RLM, skip per-Hebrew-run RLE/PDF brackets - let UAX #9 handle direction across the whole single-attribute line | Per-run brackets *themselves* act as attribute-region boundaries; on lines with multiple Hebrew runs separated by LTR runs, they recreated the same misposition v1.1.10 was supposed to fix | off |
| **Cursor-forward → space replacement on RTL lines** (v1.1.16, **user-confirmed working** April 2026) | Replaces each `\x1b[NC` cursor-forward CSI with N literal space characters on RTL lines. Visually identical (cursor moves over presumed-blank cells; spaces write to those same cells) but no attribute-region boundary | Claude Code's TUI uses cursor-forward escapes instead of literal spaces between every word - confirmed via `KIVUN_BIDI_DUMP_RAW=on` capture showing **306 cursor-forward CSIs in one short Hebrew session**. Each one was splitting Konsole's BiDi run the same way SGR colors did, just invisibly. v1.1.10 caught the visible color splitters; v1.1.16 catches the invisible cursor-forward splitters | on (gated on the same `KIVUN_BIDI_FLATTEN_COLORS_RTL` flag) |

**Why this isn't fixable upstream:** Konsole has no real BiDi engine - it hands continuous-attribute regions to Qt's text layout, and Qt has no idea where a colored, bracketed, or cursor-positioned fragment logically belongs in the surrounding RTL paragraph. This is documented at [terminal-wg.pages.freedesktop.org](https://terminal-wg.pages.freedesktop.org/bidi/prior-work/terminals.html) and was empirically confirmed via April 2026 A/B tests on Konsole 23.08.5. KDE has shown no signs of changing it; the wrapper's job is to give Konsole exactly what it can render correctly: a single attribute run per RTL line.

**Trade-offs:**
- v1.1.10 flatten loses syntax color on Hebrew lines. Set `KIVUN_BIDI_FLATTEN_COLORS_RTL=off` to keep colors at the cost of broken positioning. (v1.1.16 cursor-forward replacement is gated on the same flag, so opting out of color-flatten also opts out of cursor-forward replacement.)
- v1.1.11 no-bracket is the cleaner path; if you preferred the legacy v1.1.0–v1.1.10 behavior set `KIVUN_BIDI_BRACKET_RTL_RUNS=on`.

**The "look for invisible CSI splitters" debugging pattern** (v1.1.16 lesson learned, also captured in `docs/TROUBLESHOOTING.md`): when a wrapper-rendered terminal output looks wrong even though all *visible* escapes (colors, RLE/PDF) are stripped, look for *invisible* CSI sequences acting as attribute-region boundaries. Cursor-forward (`...C`), cursor-back (`...D`), set/reset mode (`...h`/`...l`) all qualify. Turn on `KIVUN_BIDI_DUMP_RAW=on` and inspect `~/.local/state/kivun-terminal/bidi-raw-dump.bin` - anything that *looks* like text in the dump but is actually an escape sequence is a candidate splitter.

Toggle the wrapper itself via `KIVUN_BIDI_WRAPPER=on|off` in your config. Each individual fix has its own toggle (`KIVUN_BIDI_STRIP_BULLET`, `KIVUN_BIDI_STRIP_INCOMING`, `KIVUN_BIDI_FLATTEN_COLORS_RTL`, `KIVUN_BIDI_BRACKET_RTL_RUNS`). Test coverage as of v1.1.16: 87 injector unit fixtures + end-to-end smoke against a fake-claude stand-in via node-pty.

**What it guarantees:** the wrapper holds mixed-line run ordering, non-substitution of arrows/box-drawing characters, streaming-safe chunk handling, and input passthrough for live Hebrew editing. See [`kivun-claude-bidi/README.md`](kivun-claude-bidi/README.md#what-the-wrapper-guarantees) for details. For the Claude desktop app (a different surface), [liorshaya/claude-desktop-rtl](https://github.com/liorshaya/claude-desktop-rtl) is a separate DOM/CSS-based tool.


## Tech Stack

| Component | Technology | Purpose |
|-----------|-----------|---------|
| Windows installer | NSIS | Per-user install with WSL/Ubuntu/Konsole bootstrap |
| Linux installer | Bash + apt/dnf/pacman/zypper | Distro-aware package install + user-home deploy |
| BiDi wrapper | Node.js + node-pty | Pipes Claude output through Unicode RLE/PDF/RLM state machine |
| Konsole profile | KDE Konsole `.profile` + `.colorscheme` | Light-blue Kivun theme + BidiEnabled=true |
| Language map | Shared `payload/languages.sh` | 23-language `--append-system-prompt` map sourced by all launchers |
| CI/CD | GitHub Actions | Automated Windows .exe + Linux .tar.gz builds on tag |

## Configuration

Per-platform config files (same schema across all three):

| Platform | Path |
|---|---|
| Windows | `%LOCALAPPDATA%\Kivun-WSL\config.txt` |
| Linux | `~/.config/kivun-terminal/config.txt` |

```ini
# 23+ languages supported
RESPONSE_LANGUAGE=hebrew
# rtl or ltr
TEXT_DIRECTION=rtl
# on (default) or off
KIVUN_BIDI_WRAPPER=on
# show the picker dialog from the desktop shortcut
FOLDER_PICKER=true
# default Claude flags
CLAUDE_FLAGS=
```

### Default Claude flags

`CLAUDE_FLAGS` is appended to every `claude` invocation Kivun starts - so you can pin model selection, conversation continuation, etc. without typing flags every time. Example:

```ini
CLAUDE_FLAGS=--model opus --continue
```

The full reference of supported flags (sourced from `claude --help`, ~25 options) lives at the top of the Windows `config.txt` itself for easy lookup; on Linux, run `claude --help`. Common ones:

| Flag | What it does |
|---|---|
| `--model opus` | force Claude Opus for this session (instead of the default) |
| `--model sonnet` | force Claude Sonnet |
| `--continue` | resume the most recent conversation in this folder |
| `--resume` | open the conversation picker and pick which past chat to resume |
| `--dangerously-skip-permissions` | skip the per-tool permission prompts (use with care) |
| `--append-system-prompt "..."` | add custom instructions to the system prompt |

Put a value that has spaces in it in double quotes: `CLAUDE_FLAGS=--append-system-prompt "keep answers short"`. On Windows, the folder picker writes this line again at every launch, so set flags for the picker with its **Quick options** or in its **Custom** box; a change made in `config.txt` works for right-click launches, until the next launch from the picker. On Linux, set the flags in `config.txt`.

See `docs/CHANGELOG.md` for the full list of supported languages and config keys.

## Contributing

Contributions welcome. Areas where help is especially useful:

- **Wayland keyboard toggle** - `setxkbmap` is X11-only; Wayland needs DE-specific layout switching (KWin: `qdbus org.kde.keyboard`, GNOME: `gsettings input-sources`, Sway: per-config). No CI for Wayland; needs a contributor with the hardware.
- **More RTL language coverage** - N'Ko, Adlam, Mandaic, Samaritan, and a few others currently fall back to Hebrew xkb layouts. PRs adding entries to `payload/languages.sh` welcome.
- **Konsole 25.x bring-up** - the BiDi wrapper's RLE/PDF/RLM workarounds were tuned against Konsole 23.08 and re-validated on 24.x. If you're on a 25.x preview and see Hebrew misrendering, file an issue with `KONSOLE_VERSION` + a paste of the broken line.
- **Pacman / zypper installer paths** - Arch / openSUSE branches in `linux/install.sh` are written but only manually tested. CI covers apt (Ubuntu 24.04) and dnf (Fedora 40) automatically; pacman/zypper are field-tested only.

### What CI already covers

| Surface | Tested by CI | Workflow |
|---|---|---|
| apt installer + Konsole 24.x + node-pty (glibc 2.39) | ✅ | `build-linux.yml` (ubuntu-latest container) |
| dnf installer + Konsole 24.x + node-pty (Fedora gcc) | ✅ | `build-linux.yml` (fedora:40 container, added v1.4.8+) |
| Windows + WSL2 Ubuntu launcher path | ✅ | `validate-launcher-windows.yml` |
| BiDi wrapper unit suite (36 fixtures, capability detection, smoke vs fake-claude) | ✅ | both above |
| Wayland / multi-DE / Konsole 25.x / pacman / zypper | ❌ | needs manual contributor testing |

Fork the repo, make your changes, and open a PR.

## 🤝 Related projects in the RTL-for-AI-tools community

Seven independent developers each built userland RTL fixes for the AI-tooling stack. The fact that all of us had to ship our own fix is itself a comment on how overdue the upstream BiDi work is:

- **[Adaptive-RTL-Extension](https://github.com/Lidor-Mashiach/Adaptive-RTL-Extension)** by Lidor Mashiach - generic browser extension with click-to-select RTL for any website, including LLM chat UIs (Claude.ai, ChatGPT, Gemini, etc.).
- **[Claude.ai RTL Support (Chrome extension)](https://chromewebstore.google.com/detail/claude-ai-rtl-support/lkopcjdmfmffphbomfhecalbojiaeape)** - Chrome extension purpose-built for Claude.ai specifically. Lighter than the generic adaptive one if you only need RTL on Claude's web UI.
- **[rtl-for-vs-code-agents](https://github.com/GuyRonnen/rtl-for-vs-code-agents)** by Guy Ronnen - VS Code extension covering Claude Code, Cursor, Antigravity, and Gemini Code Assist in the VS Code webview layer.
- **[Claude Code RTL Support](https://open-vsx.org/extension/yechielby/claude-code-rtl)** by Yechiel Bar-Yehuda - VS Code / Cursor / Antigravity extension purpose-built for the official Claude Code IDE plugin. **6,700+ installs** <sub><sup>(4.6K+ Open VSX / 2.1K+ [VS Marketplace](https://marketplace.visualstudio.com/items?itemName=yechielby.claude-code-rtl))</sup></sub>. Complementary to Guy Ronnen's broader webview fix above - **pick this one if you specifically live inside the Claude Code IDE panel.**
- **[Claude-for-word-RTL-fix](https://github.com/asaf-aizone/Claude-for-word-RTL-fix)** by Asaf Aizone - Hebrew/Arabic RTL fix for the Claude for Word (Desktop) add-in.
- **[I made my terminal speak Hebrew](https://gal.tidhar.org.il/blog/hebrew-terminal/)** by Gal Tidhar - macOS guide and install script: WezTerm with `bidi_enabled = true` and the Miriam Mono CLM font, so Claude Code's Hebrew replies render right to left in a Mac terminal. This is the Mac route, since Kivun has no macOS build (see [`mac/README.md`](mac/README.md)).
- **[kivun-terminal-wsl](https://github.com/noambrand/kivun-terminal-wsl)** (this repo) - terminal-layer fix: a `kivun-claude-bidi` Node wrapper for Claude Code's TUI output, plus a one-click installer for WSL2+Konsole on Windows or Konsole on Linux. (macOS deprecated as of v1.2.4 - see [`mac/README.md`](mac/README.md).)

The surfaces (generic browser DOM, Claude.ai web UI, VS Code / IDE webview, Microsoft Word, terminal) are largely disjoint - pick the one that matches where you're hitting the BiDi problem.

<div dir="rtl">

## עברית

### כיוון טרמינל או Launchpad?

**לרוב האנשים מומלץ [ClaudeCode Launchpad CLI](https://github.com/noambrand/Launchpad-CLI#%D7%A2%D7%91%D7%A8%D7%99%D7%AA)**, של אותו מפתח. הוא רץ ב-Windows וב-macOS בלי WSL ובלי הרשאות מנהל, מתקין את Claude Code, Codex, GitHub Copilot או Antigravity, וב-Windows מציג את התשובות של Claude בעברית, בערבית ובפרסית מימין לשמאל.

בחרו בכיוון טרמינל רק כשאחד מאלה הכרחי:

- **אתם עובדים על מחשב Linux.** כיוון מותקן דרך apt, dnf, pacman או zypper. ל-Launchpad אין גרסת Linux.
- **ב-Windows, Claude Code צריך לרוץ בתוך Ubuntu (WSL2)**, עם הכלים והנתיבים של Linux, בחלון Konsole.
- **הכיוון מימין לשמאל צריך לחול על כל המסך:** גם על פלט הכלים, חלונות השאלות, בקשות ההרשאה ותיבת הקלט. גם טקסט מימין לשמאל שמעתיקים בעכבר נדבק בסדר הנכון.

|  | Launchpad CLI | כיוון טרמינל |
|---|---|---|
| **Windows** | ✅ רץ ב-Windows Terminal, בלי הרשאות מנהל | ✅ מריץ את Claude Code ב-Ubuntu על WSL2, בחלון Konsole. אם WSL חסר, ההתקנה מבקשת הרשאות מנהל ואתחול כדי להוסיף אותו |
| **macOS** | ✅ Claude Code | ❌ |
| **Linux** | ❌ | ✅ apt / dnf / pacman / zypper |
| **סוכני AI** | Claude Code, וב-Windows גם Codex, GitHub Copilot ו-Antigravity | Claude Code |
| **Claude מעביר עבודה ל-Codex** (`/codex:review`, `/codex:rescue`) | ✅ ב-Windows | ❌ |
| **התשובות של Claude בעברית, בערבית ובפרסית, מימין לשמאל** | ✅ ב-Windows, עם Claude Code, ובנוסף תצוגה מקדימה מעל תיבת הקלט בזמן ההקלדה | ✅ |
| **מימין לשמאל גם בפלט הכלים, בחלונות השאלות ובתיבת הקלט** | ❌ | ✅ |
| **העתקת טקסט מימין לשמאל** | `/copy` מעתיק את התשובה האחרונה של Claude כטקסט נקי | העתקה בעכבר שומרת על הסדר הנכון |
| **שורת סטטוס חיה** | מודל, קונטקסט, טוקנים, מגבלות Session ו-Weekly עם ספירה לאחור והיום והשעה המדויקים של כל איפוס, התוכנית שלכם וגרסת Claude Code | מודל, קונטקסט, טוקנים, מגבלות Session ו-Weekly עם ספירה לאחור והיום והשעה המדויקים של כל איפוס, התוכנית שלכם וגרסת Claude Code |
| **התראות קוליות** | 5 התראות, רגילות או מצחיקות, ב-11 קולות | 4 התראות, רגילות או מצחיקות, בקול אחד |
| **בחירת תיקייה, פרויקטים שמורים, צבע הטרמינל, "Open with" בקליק ימני** | ✅ | ✅ |
| **העבודה ממשיכה לבד אחרי שמגבלת השימוש מתאפסת** | ✅ Claude Code עושה זאת | ✅ Claude Code עושה זאת |

**[להורדת Launchpad CLI ←](https://github.com/noambrand/Launchpad-CLI#%D7%A2%D7%91%D7%A8%D7%99%D7%AA)**

### 🎯 מה זה?

כיוון טרמינל היא חבילת התקנה ושיגור עבור Claude Code עם תמיכה מלאה ב-RTL. רץ על Windows (דרך WSL2 + Konsole) ו-Linux. הוא פותר את בעיית הצגת עברית/ערבית/פרסית/אורדו ועוד 7 שפות RTL ב-CLI של Claude Code, שלא נתמכות כראוי כברירת מחדל בטרמינלים מודרניים.

> ⚠️ <strong>תמיכת macOS הוסרה ב-v1.2.4.</strong> בבדיקות שלנו ב-2026-05 אף אמולטור טרמינל ב-macOS לא הציג עברית+אנגלית מעורבת בצורה תקינה (Apple Terminal חסר מנוע BiDi, iTerm2 3.6.x מהפך עברית, BiDi של WezTerm חצי-שבור). המדריך של גל תדהר מתאר הגדרה שעובדת: <a href="https://gal.tidhar.org.il/blog/hebrew-terminal/">I made my terminal speak Hebrew</a> (WezTerm עם <code>bidi_enabled = true</code> והגופן Miriam Mono CLM). לא בדקנו אותו על Mac. למשתמשי Mac שצריכים עברית: המדריך הזה, או מחשב Windows או Linux. פרטים והוראות הסרה ב-<a href="mac/README.md"><code>mac/README.md</code></a>.

כיוון מתקין את Claude Code, מקנפג את הטרמינל לפרופיל המתאים, ומעביר את הפלט של Claude דרך wrapper ייעודי (`kivun-claude-bidi`) שמטפל בבעיות הכיוון של עברית - כולל הבאג המעצבן שגרם לשורה הראשונה בכל תגובה להופיע מיושרת לשמאל.

### ✨ במה זה שונה?

- **לעומת Claude Code ב-Windows Terminal:** ClaudeCode Launchpad CLI מציג ב-Windows Terminal את התשובות של Claude מימין לשמאל (ראו למעלה). כיוון מריץ את Claude Code בחלון Konsole בתוך WSL2, ושם הכיוון מימין לשמאל חל על כל המסך.
- **לעומת Claude Code ב-VS Code:** כיוון הוא לטרמינל, לא ל-IDE. אם אתם עובדים בעיקר משורת פקודה - זה מה שאתם רוצים. למי שעובד מ-IDE יש פתרון נפרד של [גיא רונן](https://github.com/GuyRonnen/rtl-for-vs-code-agents) (ראו פרויקטים קשורים למטה).
- **לעומת Claude Desktop:** Desktop הוא בעיקר ממשק צ'אט - לא עובד בפועל על הקבצים בפרויקט שלכם. **בחרו ב-Desktop** לשאלות מהירות וצ'אט. **בחרו בכיוון** כשאתם רוצים ש-Claude יעבוד אמת בפרויקט (יפתח קבצים, יערוך, יריץ פקודות) - ובמיוחד אם התוכן כולל עברית או RTL.
- **לעומת אפליקציות הצ'אט של Claude (Claude.ai בדפדפן ואפליקציית המובייל לאייפון/אנדרואיד):** ממשקי הצ'אט הם שיחה בלבד - לא יכולים לקרוא קבצים מהמחשב שלכם, להריץ פקודות, או לערוך קוד בפועל. בחרו בצ'אט לשאלה מהירה ובודדת; בחרו ב-Claude Code (ובכיוון, לעבודה בעברית/RTL) כשרוצים assistant שעובד אמת בפרויקט שלכם - קורא קבצים, מריץ tests, ועושה commits.

### 🚀 פיצ'רים

- ✅ הצגה תקינה של עברית/ערבית/פרסית/אורדו ועוד 7 שפות RTL בפלט של Claude Code
- ✅ תיקון לבאג של השורה הראשונה (`● שלום` היה מופיע משמאל לימין; עכשיו מימין לשמאל)
- ✅ פרופיל Konsole בצבעי Kivun (תכלת בהיר, נעים לעין)
- ✅ סטטוסליין חי בתחתית המסך (מודל פעיל, אחוז קונטקסט, מגבלות שימוש)
- ✅ קיצור דרך לשולחן העבודה + תפריט קליק ימני על תיקיות
- ✅ חלון פתיחה ששואל שני דברים: באיזו תיקייה קלוד יעבוד (לוחצים על **Browse...** או מדביקים נתיב), ואיך הוא יעבוד (מודל ושיחה). תחת **Advanced options** יש כפתורי **Quick options** לבחירות נפוצות (Respond in Hebrew, Plan first, Auto, Max effort ועוד)
- ✅ <strong>פרויקטים שמורים</strong> - הכפתור <code>Save as a project...</code> שומר בשם שתבחרו את התיקייה, המודל, השיחה, ה-flags, פקודות ה-slash ומשתני הסביבה. בפעם הבאה לחיצה אחת בראש החלון מחזירה הכול. הפעלה חד-פעמית בתיקייה אחרת לא משנה את התיקייה של הפרויקט. מחליפים אותה בכפתור <code>Save folder</code> שליד שדה הנתיב. משתני הסביבה של כל פרויקט (כמו <code>ANTHROPIC_API_KEY</code>) עוברים דרך <code>WSLENV</code> ל-WSL ומגיעים ל-Claude Code. ערכים מוסתרים בתצוגה כברירת מחדל - בטוח לצילום מסך.
- ✅ Alt+Shift להחלפה בין עברית לאנגלית בתוך הטרמינל
- ✅ נתמך על Windows ו-Linux (apt/dnf/pacman/zypper). תמיכת macOS הוסרה ב-v1.2.4 - ראו <a href="mac/README.md"><code>mac/README.md</code></a>

### 📥 התקנה

הוראות ההתקנה מפורטות באנגלית בקטעי **Quick Start** למעלה. הפקודות (`npm install`, נתיבים וכד') זהות בכל השפות ולא תורגמו.

<blockquote dir="rtl" align="right">
<strong>⚠️ Windows - התקינו בדיוק בסדר הזה.</strong> רוב התקלות נובעות מדילוג על שלב 1 (הפעלה כמנהל).
<ol dir="rtl" align="right">
<li>מורידים את <a href="https://github.com/noambrand/kivun-terminal-wsl/releases/latest/download/Kivun_Terminal_Setup.exe"><code>Kivun_Terminal_Setup.exe</code></a>.</li>
<li><strong>קליק ימני על הקובץ ← <code>Run as administrator</code> (הפעל כמנהל).</strong> לא דאבל-קליק רגיל. כך WSL מותקן בפעם אחת - התקלה הנפוצה ("WSL install not started") היא פשוט דילוג על שלב זה.</li>
<li>אם נפתח <strong>חלון שחור</strong> שמבקש ליצור משתמש Ubuntu: הקלידו שם משתמש באותיות קטנות באנגלית, בלי רווחים, Enter, ואז סיסמה פעמיים. הסיסמה <strong>לא מופיעה על המסך</strong> בזמן ההקלדה - זה תקין, פשוט הקלידו.</li>
<li>אם מבקשים <strong>לאתחל</strong> - אתחלו, ואז הריצו <strong>שוב את אותו קובץ</strong> עם קליק ימני ← <code>Run as administrator</code>.</li>
<li>ההתקנה לוקחת בערך <strong>5 עד 15 דקות</strong>. הפס עלול לעמוד במקום כמה דקות בזמן ההורדה, וזה תקין (לא תקיעה). ההתקנה הסתיימה <strong>רק</strong> כשמופיע <strong>"Installation Complete"</strong> עם כפתור <strong>Finish</strong>, <strong>אל תסגרו</strong> עד אז.</li>
</ol>
</blockquote>

<ul dir="rtl" align="right">
<li><strong>Linux:</strong> <code>git clone</code> + <code>./linux/install.sh</code>. תומך ב-apt/dnf/pacman/zypper.</li>
<li><strong>macOS:</strong> לא נתמך מ-v1.2.4 ואילך - ראו <a href="mac/README.md"><code>mac/README.md</code></a>.</li>
</ul>

<blockquote dir="rtl" align="right">
<strong>Windows 11 - Smart App Control חוסם את ההתקנה.</strong> אם רואים <em>"Smart App Control blocked an app that may be unsafe"</em> בלי כפתור עקיפה - SAC לא מאפשר אפליקציות לא חתומות בכלל. כדי להתקין: פותחים <strong>Start</strong> ← מחפשים <strong>Smart App Control</strong> ← מעבירים ל-<strong>Off</strong>. אי אפשר להפעיל מחדש את SAC בלי התקנה מחדש של Windows, אז להשאיר Off רק אם זה בסדר עבורכם להריץ אפליקציות לא חתומות אחרות. אחרי שמכבים את SAC, ייתכן שעדיין תופיע אזהרת SmartScreen <em>"Windows protected your PC"</em> - לוחצים <strong>More info</strong> ואז <strong>Run anyway</strong>.
</blockquote>

### 🆘 משהו לא עובד?

<div dir="rtl" align="right">

<strong>ההפעלה הראשונה איטית:</strong> בפעם הראשונה שפותחים את Kivun, ייתכן שהחלון ייקח בערך <strong>10 עד 15 שניות</strong> להופיע (הוא מכין את מנוע העברית ומפעיל את Claude). זה תקין - חכו כמה שניות לפני שמניחים שמשהו תקוע.

<strong>החלון ריק או רק בשורת המשימות?</strong> פותחים את תפריט <strong>Start ← "Repair Kivun Display"</strong> (לחיצה אחת). זה מפעיל מחדש את החלק ב-Windows שמצייר חלונות של לינוקס, ואז פותחים שוב את Kivun. בלי להקליד שום פקודה - גם ההתקנה עושה את זה בשבילכם בסוף, אז בדרך כלל לא תצטרכו את זה בכלל.

#### שליחת דוח (דקה אחת)

אם זה לא עזר, או שמופיעה שגיאה - שלחו לנו דוח קטן. הוא מספר לנו מה בדיוק קרה <strong>במחשב שלכם</strong>, כדי שנוכל לתקן מהר. זה עוזר הרבה יותר מאשר לתאר מה ראיתם, וזו הדרך <strong>הכי מהירה</strong> לפתור את הבעיה.

<strong>אם הופיעה שגיאה, הדוח נפתח לבד - אתם לא צריכים לעשות כלום.</strong> אחרת, לוחצים על <strong>Start</strong> (כפתור Windows), מקלידים <strong>Kivun Diagnostics</strong> ולוחצים <strong>Enter</strong>.

ואז זו פשוט גרירה:

</div>

<ol dir="rtl" align="right">
<li>קובץ בשם <code>Kivun-Report.txt</code> נשמר על <strong>שולחן העבודה</strong> ונפתח על המסך.</li>
<li>גם נפתחת תיקייה כשהקובץ כבר <strong>מסומן</strong> - כדי שלא תצטרכו לחפש אותו.</li>
<li><strong>גוררים את הקובץ המסומן</strong> אל אחד מאלה:
<ul dir="rtl" align="right">
<li><strong>מייל</strong> אל <strong>noambbb@gmail.com</strong>, או</li>
<li><strong>פוסט חדש</strong> ב-<a href="https://github.com/noambrand/kivun-terminal-wsl/issues">GitHub Issues</a></li>
</ul>
</li>
</ol>

<div dir="rtl" align="right">

שום דבר לא נשלח לבד - אתם בשליטה. זהו, אנחנו נמשיך מכאן.

</div>

### 📊 סטטוסליין

סטטוסליין חי בשתי שורות בתחתית כל סשן Claude Code - אותו `statusline.mjs` מותקן בכל ההתקנות (Windows / Linux) ונרשם אוטומטית ב-`~/.claude/settings.json`:

> **MyProject** | 🟡 Sonnet 4.6 | Context 🟨🟨🟨🟨🟨⬜⬜⬜⬜⬜ 51% | main: 284K tokens | agents: 0 tokens | duration:24m
>
> Session 🟨🟨🟨🟨🟨🟨🟨🟨⬜⬜ 77% resets in 4h15m (Sun Jan 4 18:30) &nbsp;|&nbsp; Weekly 🟩🟩⬜⬜⬜⬜⬜⬜⬜⬜ 16% resets in 6d18h (Sun Jan 11 08:15) &nbsp;|&nbsp; Max &nbsp;|&nbsp; v2.1.334

| שדה | מה זה מציג |
|------|------------|
| **מודל** | המודל הפעיל של Claude (צבעים: ירוק = Opus, צהוב = Sonnet/Haiku) |
| **קונטקסט** | אחוז חלון הקונטקסט שנוצל (ירוק/צהוב/אדום) |
| **main / agents** | גודל השיחה הראשית נכון לתשובה האחרונה של Claude (המספר יורד אחרי `/compact`), והטוקנים של סוכני המשנה |
| **Session / Weekly** | כמה ניצלתם ממגבלת השימוש, ספירה לאחור, והיום והשעה המדויקים של האיפוס. בתוכנית Ultra כתוב ליד Session `unlimited` |
| **תוכנית וגרסה** | תוכנית ה-Claude שלכם וגרסת Claude Code |

> **מתי המספרים מתעדכנים?** האחוזים של **Session / Weekly** ומספרי הטוקנים מתעדכנים
> כש-Claude מסיים תשובה. הספירה לאחור ומשך הסשן מתקדמים כל דקה, גם בזמן שאתם מקלידים
> או קוראים. לפני התשובה הראשונה כתוב במקום המגבלות `--`.

### 🔔 התראות קוליות

קטעי קול קצרים כדי שלא תצטרכו להסתכל על המסך, נרשמים אוטומטית ב-`~/.claude/settings.json`
ו**פעילים כברירת מחדל**, כל אחד קשור לאירוע שבאמת מתאר אותו:

| התראה | מתי מתנגנת | אירוע |
|-------|-----------|-------|
| **done** | Claude באמת סיים, אין יותר מה לעשות | לפי דרישה (Claude מפעיל אותו) |
| **permission** | בקשת *הרשאה אמיתית להפעלת כלי* (עריכת קובץ, הרצת פקודה) | `PermissionRequest`, רק הרשאות כלי אמיתיות. תיבות שאלה ואישור תוכנית מנגנים *waiting* במקום |
| **waiting** | Claude שאל אתכם משהו בתשובה האחרונה ועוד לא עניתם (כ-60 שניות), או שמופיעה שאלה / אישור תוכנית | `Notification` (idle) ובקשות שסווגו מחדש |
| **save** | התערבות ידנית - לעשות משהו בידיים | לפי דרישה |

**מצב רגיל או מצחיק** - לכל התראה יש הקלטה רגילה והקלטת בדיחה (למשל done: *"Done."* מול
*"Done. I'll pretend that took effort."*). מחליפים עם **Regular Sounds ON** / **Funny Sounds ON**
או `node ~/.claude/sounds/voice.js mode regular|funny`. אפשר גם **תזכורת חוזרת** (כבויה כברירת
מחדל) שמשמיעה שוב את קטע ה-waiting כל כמה דקות אחרי ש-Claude שאל אתכם משהו, עד שתגיבו.

**Node.js** בלבד עם קטעי `.wav` מצורפים - בלי Python, בלי PowerShell. אפשר להדליק ולכבות
בכל רגע עם `node ~/.claude/sounds/voice.js on|off|mode <m>|repeat on|off|status`, או עם קובצי
**Sound ON/OFF** / **Regular/Funny Sounds ON**. ההגדרות נמצאות ב-`~/.claude/sounds/config.json`.

**שיהיה שלכם, כתבו בדיחות משלכם, בכל שפה.** כל קטע הוא קובץ `.wav` פשוט בתוך
`~/.claude/sounds/regular/` ו-`funny/`. הקליטו שורות משלכם, או קטעים בעברית, בערבית או בכל
שפה, והכניסו אותם בשמות `done.wav`, `permission.wav`, `waiting.wav` או `save.wav`. Kivun לא מחליף
קטע שכבר נמצא בתיקייה, כך שההקלטות שלכם נשמרות. הסבר מלא ב-`sounds/README.md`.

> **הערה ל-WSL/לינוקס:** Kivun מריץ את Claude Code בתוך WSL. ההתקנה מוסיפה ל-Ubuntu את `paplay`
> (חבילת `pulseaudio-utils`), שמנגן את הקטעים, ו-WSLg מעביר את הצליל ל-Windows. ב-macOS ובלינוקס
> שולחני הקטעים מתנגנים ישירות.

#### כיבוי כל ההתראות הקוליות (מתג אחד, גלובלי)

הגדרת ההדלקה/כיבוי היא **גלובלית**: מתג אחד לכל הפרויקטים, כל התיקיות וכל החלונות. זו
**אינה** הגדרה נפרדת לכל פרויקט. כיבוי משתיק את **הכול**: ארבע ההתראות וגם
התזכורת החוזרת. שתי דרכים, בלי שום פקודה:

1. **מתוך הפיקר של המשגר:** פותחים את המשגר של Kivun, פותחים **Advanced options →
   🔊 Sound alerts**, ומעבירים את **Sounds** ל-**Off**. ההגדרה נשמרת ברגע הלחיצה, אפשר
   פשוט לסגור את החלון, אין צורך להתחיל סשן.
2. **לחיצה כפולה על `Sound OFF.cmd`** בתיקייה `%LOCALAPPDATA%\Kivun-WSL\sounds` (מדביקים את הנתיב
   בשורת הכתובת של סייר הקבצים). הקובץ מכבה את ההתראות בתוך Ubuntu, כי הן פועלות שם.

**מתי זה נכנס לתוקף?** מיד, בכל חלון שכבר פתוח, בלי להפעיל מחדש. ההגדרה נקראת מחדש לפני כל
צליל, כך שההתראה הבאה כבר תכבד אותה. הכיבוי גם **שורד עדכונים והתקנות מחדש**, כך שברגע
שכיביתם הוא נשאר כבוי עד שתחזירו ל-**On** באותה דרך. שום דבר לא נמחק ולא מוסר, זהו מתג הפיך.
הפיקר כותב את ההגדרה בתוך ה-Ubuntu שבו Kivun רץ, כך שהיא חלה על כל סשן של Claude שם.

### 🎨 ערכת נושא לטרמינל

ערכת צבעים בתכלת בהיר של Kivun (`#C8E6FF` ברקע, טקסט כהה, סמן כחול) מותקנת אוטומטית ומופעלת כברירת מחדל:

| פלטפורמה | מה מותקן | קובץ |
|---|---|---|
| Windows (WSL+Konsole) | `KivunTerminal.profile` + `ColorSchemeNoam.colorscheme` | `~/.local/share/konsole/` (בתוך WSL) |
| Linux (Konsole) | אותו פרופיל וערכת צבעים | `~/.local/share/konsole/` |

לשנות את צבע הרקע: בחלון בחירת התיקייה תחת **אפשרויות מתקדמות**, או `TERMINAL_COLOR=` בקובץ ה-config — ערכה בשם `kivun`, `dark`, `black`, `white`, או `default` כדי להשאיר את ערכת הטרמינל שלכם, או צבע HEX משלכם כמו `#1e1e2e`. צבע הטקסט נבחר אוטומטית לקריאות טובה. כפתור **Apply now** מרענן את ערכת הצבעים כך שטאב חדש (Ctrl+Shift+T) מציג את הצבע מיד; החלון הפתוח שומר על צבעו עד הפעלה מחדש (סגרו קודם את כל חלונות כיוון). באותו מקום אפשר גם להגביל את הזיכרון ש-WSL תופס (נשמר ב-`.wslconfig`, נכנס לתוקף אחרי הפעלה-מחדש של WSL).

### 🔤 פונט הטרמינל (ידידותי לעברית)

ברירת המחדל היא **Miriam Mono CLM בגודל 12** , פונט מונוספייס עברי שאותיות העברית בו ממלאות את התא היטב, כך שהעברית נקראת צמוד ו**בלי רווחים גדולים בין האותיות**. אם Miriam Mono CLM לא מותקן, נעשה שימוש ב-**FreeMono** כברירת מחדל חלופית. אפשר להחליף פונט וגודל בכל רגע, ישר מתוך הטרמינל.

**להחלפת הפונט** (בחלון Kivun):

1. פותחים את התפריט , כפתור **☰ בפינה הימנית למעלה** (או `Ctrl+Shift+M` להצגת סרגל התפריט).
2. **Edit Current Profile** ← לשונית **Appearance** ← **Select Font**.
3. בוחרים פונט וגודל (למשל **Miriam Mono CLM**, 12) ← **OK** ← **OK**.

**פונטים שמציגים עברית יפה (בלי רווחים):**

| פונט | איך משיגים | הערות |
|---|---|---|
| **Miriam Mono CLM** | מותקן עם הקובץ (`fonts-culmus`) | ברירת המחדל, עיצוב עברי, העברית הכי יפה |
| **FreeMono** | מותקן עם הקובץ (`fonts-freefont-ttf`) | ברירת מחדל חלופית, עברית צמודה וכיסוי רחב |
| **Liberation Mono** | בדרך כלל כבר מותקן | עברית טובה |
| **Cascadia Mono** | `sudo apt install fonts-cascadia-code` | משקלי קו תואמים לעברית ואנגלית |

**להימנע בעברית:** *DejaVu Sans Mono* ו-*Noto Sans Mono* , אותיות העברית בהם צרות בתוך התא, אז המילים נראות מפורקות. פירוט מלא: [`docs/FONTS.md`](docs/FONTS.md).

### 📋 העתקה, הדבקה וצבעים

- **העתקה/הדבקה:** מסמנים טקסט ולוחצים **`Ctrl+Shift+C`** להעתקה, **`Ctrl+Shift+V`** להדבקה (או קליק ימני ← Copy / Paste). **`Ctrl+C`** רגיל **לא** מעתיק בטרמינל, אלא עוצר את הפקודה הרצה. העברית מועתקת בסדר הלוגי הנכון ונדבקת תקין בכל עורך.
- **המילים הצבעוניות** בתשובות של Claude (מודגש, כותרות, קוד, שמות קבצים) הן עיצוב markdown רגיל, **לא** באג בתצוגה.

### 🧠 על תמיכת ה-RTL

ה-wrapper `kivun-claude-bidi` הוא מודול Node שמלפף סביב Claude Code. הוא מזהה רצפי טקסט בעברית בפלט ועוטף אותם בסימני BiDi של Unicode (RLE/PDF), כך שהם מוצגים בכיוון הנכון גם בטרמינלים שתמיכת ה-BiDi שלהם חלקית. בנוסף, הוא מחדיר RLM (U+200F) בתחילת כל שורה שהאות החזקה הראשונה שלה היא RTL - מה שמתקן את הבאג ב-Claude Code שבו `● שלום` היה מופיע משמאל לימין במקום מימין לשמאל.

**אופציונלי - עוקף לבעיית ה-bullet ב-Konsole 23.x:** אם אתם על Konsole 23.x (ברירת המחדל ב-Ubuntu 24.04) ושורות bullet בעברית עדיין מופיעות LTR גם אחרי תיקון ה-RLM, ניתן להפעיל `KIVUN_BIDI_STRIP_BULLET=on` ב-`config.txt` (ברירת מחדל `off`). זה מסיר את ה-`●` מתחילת שורות עבריות, כך שהתו הראשון הוא עברית וה-BiDi מתהפך אוטומטית. המחיר: הסימן `●` נעלם מ-bullet-lines בעברית (רק ההזחה נשארת). Konsole 24.04+ אמור לפתור את זה ב-upstream.

לפירוט מלא של האלגוריתם, ראו [`docs/specs/BIDI_ALGORITHM.md`](docs/specs/BIDI_ALGORITHM.md). למעקב אחרי הבאג ב-upstream של Anthropic, ראו [anthropics/claude-code#39881](https://github.com/anthropics/claude-code/issues/39881). אם אתם רוצים לתרום תיעוד עברי לריפו הזה, יש מדריך מעשי ב-[`docs/HEBREW_RTL_GITHUB.md`](docs/HEBREW_RTL_GITHUB.md) על איך לכתוב עברית שתעבוד נכון ב-GitHub.


### 🧰 ערכת הכלים

| רכיב | טכנולוגיה | מטרה |
|------|-----------|------|
| התקנה ל-Windows | NSIS | התקנה למשתמש בלבד עם בוטסטראפ של WSL/Ubuntu/Konsole |
| התקנה ל-Linux | Bash + apt/dnf/pacman/zypper | התקנת חבילות מודעת-distro + פריסה לבית המשתמש |
| BiDi wrapper | Node.js + node-pty | מעביר פלט Claude דרך מכונת מצבים של Unicode RLE/PDF/RLM |
| פרופיל Konsole | KDE Konsole `.profile` + `.colorscheme` | ערכת Kivun בתכלת + `BidiEnabled=true` |
| מפת שפות | `payload/languages.sh` משותף | מפת `--append-system-prompt` ל-23 שפות, נטענת על ידי כל המשגרים |
| CI/CD | GitHub Actions | בנייה אוטומטית של `.exe` ל-Windows + `.tar.gz` ל-Linux בכל tag |

### ⚙️ קונפיגורציה

קובצי קונפיג לפי פלטפורמה (אותה סכמה ב-2):

| פלטפורמה | נתיב |
|---|---|
| Windows | `%LOCALAPPDATA%\Kivun-WSL\config.txt` |
| Linux | `~/.config/kivun-terminal/config.txt` |

```ini
# 23+ שפות נתמכות
RESPONSE_LANGUAGE=hebrew
# rtl או ltr
TEXT_DIRECTION=rtl
# on (ברירת מחדל) או off
KIVUN_BIDI_WRAPPER=on
# yes (ברירת מחדל) / ask / no
AUTO_INSTALL_CLAUDE=yes
# דגלים ל-Claude בכל הפעלה, למשל --continue
CLAUDE_FLAGS=
```

ערך שיש בו רווחים כותבים בתוך מירכאות כפולות: `CLAUDE_FLAGS=--append-system-prompt "keep answers short"`. ב-Windows, חלון בחירת התיקייה כותב את השורה הזאת מחדש בכל הפעלה, ולכן מי שמפעיל דרכו בוחר את הדגלים ב-**Quick options** או בתיבת **Custom**. שינוי ב-`config.txt` פועל כשפותחים תיקייה בקליק ימני, עד להפעלה הבאה מהחלון. ב-Linux קובעים את הדגלים ב-`config.txt`.

ראו [`docs/CHANGELOG.md`](docs/CHANGELOG.md) לרשימה המלאה של השפות הנתמכות וכל מפתחות ה-config.

### 🤝 לתרום לפרויקט

מוזמנים לעזור. תחומים שעזרה בהם תהיה שימושית במיוחד:

- **מתג מקלדת ל-Wayland** - `setxkbmap` עובד רק ב-X11; Wayland דורש החלפת layout ספציפית לסביבת השולחן (KWin: `qdbus org.kde.keyboard`, GNOME: `gsettings input-sources`, Sway: ב-config). אין CI ל-Wayland; דרוש contributor עם החומרה.
- **כיסוי שפות RTL נוספות** - N'Ko, Adlam, Mandaic, Samaritan ועוד מספר שפות נופלות כרגע ל-fallback של מפת ה-xkb של עברית. PRs שמוסיפים ערכים ל-`payload/languages.sh` מתקבלים בברכה.
- **התאמה ל-Konsole 25.x** - workarounds של ה-BiDi wrapper (RLE/PDF/RLM) כויילו מול Konsole 23.08 ואומתו מחדש על 24.x. אם אתם על preview של 25.x ורואים תקלות בהצגת עברית, פתחו issue עם `KONSOLE_VERSION` ושורת דוגמה.
- **התקנה דרך pacman / zypper** - ענפי Arch / openSUSE ב-`linux/install.sh` כתובים אבל נבדקו רק ידנית. ה-CI מכסה apt (Ubuntu 24.04) ו-dnf (Fedora 40) אוטומטית; pacman ו-zypper נבדקים רק בשטח.

### מה ה-CI כבר מכסה

<table dir="rtl" align="right">
<thead><tr><th>סביבה</th><th>נבדק ב-CI</th><th>Workflow</th></tr></thead>
<tbody>
<tr><td>התקנת apt + Konsole 24.x + node-pty (glibc 2.39)</td><td>✅</td><td><code>build-linux.yml</code> (ubuntu-latest)</td></tr>
<tr><td>התקנת dnf + Konsole 24.x + node-pty (gcc של Fedora)</td><td>✅</td><td><code>build-linux.yml</code> (fedora:40 container, נוסף ב-v1.4.8+)</td></tr>
<tr><td>נתיב launcher של Windows + WSL2 Ubuntu</td><td>✅</td><td><code>validate-launcher-windows.yml</code></td></tr>
<tr><td>סוויטת unit-tests של ה-BiDi wrapper (36 fixtures + capability + smoke מול fake-claude)</td><td>✅</td><td>שני האזורים מעלה</td></tr>
<tr><td>Wayland / DEs נוספים / Konsole 25.x / pacman / zypper</td><td>❌</td><td>דורש בדיקה ידנית של contributor</td></tr>
</tbody>
</table>

עשו fork לריפו, בצעו את השינויים, ופתחו PR.

### 🤝 פרויקטים קשורים בקהילת RTL-for-AI-tools

שבעה מפתחים עצמאיים בנו פתרונות RTL לסביבות השונות של ה-AI tooling. העובדה שכולנו נאלצנו לכתוב פתרון userland נפרד מעידה לבדה על כמה זמן זה כבר נדחה ב-upstream:

<ul dir="rtl" align="right">
<li><strong><a href="https://github.com/Lidor-Mashiach/Adaptive-RTL-Extension">Adaptive-RTL-Extension</a></strong> מאת לידור משיח - הרחבת דפדפן גנרית עם click-to-select ל-RTL בכל אתר, כולל ממשקי צ'אט של מודלי שפה.</li>
<li><strong><a href="https://chromewebstore.google.com/detail/claude-ai-rtl-support/lkopcjdmfmffphbomfhecalbojiaeape">Claude.ai RTL Support (הרחבת Chrome)</a></strong> - הרחבה ל-Chrome ייעודית ל-Claude.ai. קלה יותר מהגנרית אם אתם צריכים RTL רק על ממשק הווב של Claude.</li>
<li><strong><a href="https://github.com/GuyRonnen/rtl-for-vs-code-agents">rtl-for-vs-code-agents</a></strong> מאת גיא רונן - הרחבה ל-VS Code עבור Claude Code, Cursor, Antigravity ו-Gemini Code Assist בשכבת ה-webview.</li>
<li><strong><a href="https://open-vsx.org/extension/yechielby/claude-code-rtl">Claude Code RTL Support</a></strong> מאת יחיאל בר-יהודה - תוסף ייעודי ל-VS Code, Cursor ו-Antigravity, המעניק תמיכה ב-RTL לתוסף Claude Code הרשמי. <strong>6,700+ התקנות (</strong><sub><a href="https://open-vsx.org/extension/yechielby/claude-code-rtl"><img src="https://img.shields.io/open-vsx/dt/yechielby/claude-code-rtl?label=&color=c160ef" alt="Open VSX Installs" title="Open VSX Installs"></a></sub> <sub><a href="https://marketplace.visualstudio.com/items?itemName=yechielby.claude-code-rtl"><img src="https://img.shields.io/badge/2.1k%2B-blue" alt="Visual Studio Marketplace Installs" title="Visual Studio Marketplace Installs"></a></sub>). משלימה את הפתרון של גיא רונן מלמעלה - <strong>בחרו את זו אם אתם עובדים בתוך פאנל Claude Code שב-IDE.</strong></li>
<li><strong><a href="https://github.com/asaf-aizone/Claude-for-word-RTL-fix">Claude-for-word-RTL-fix</a></strong> מאת אסף אייזון - תיקון RTL לעברית/ערבית עבור תוסף Claude ל-Microsoft Word (Desktop).</li>
<li><strong><a href="https://gal.tidhar.org.il/blog/hebrew-terminal/">I made my terminal speak Hebrew</a></strong> מאת גל תדהר - מדריך וסקריפט התקנה ל-macOS: WezTerm עם <code>bidi_enabled = true</code> והגופן Miriam Mono CLM, כך שהתשובות של Claude Code בעברית מוצגות מימין לשמאל בטרמינל של Mac. זו הדרך ל-Mac, כי לכיוון אין גרסת macOS (ראו <a href="mac/README.md"><code>mac/README.md</code></a>).</li>
<li><strong><a href="https://github.com/noambrand/kivun-terminal-wsl">kivun-terminal-wsl</a></strong> (הפרויקט הזה) - תיקון בשכבת הטרמינל.</li>
</ul>

הסביבות (DOM של דפדפן גנרי, ממשק הווב של Claude.ai, webview של VS Code / IDE, Microsoft Word, טרמינל) נפרדות זו מזו ברובן - בחרו את הפתרון שמתאים למקום שבו אתם נתקלים בבעיית ה-BiDi.

</div>

## License

[MIT](LICENSE)

---

<p align="center">
  <strong>Made by <a href="https://github.com/noambrand">Noam Brand</a></strong>
  <br><br>
  <a href="https://github.com/noambrand"><img src="https://img.shields.io/badge/GitHub-noambrand-181717?logo=github" alt="GitHub"></a>
  <a href="https://www.linkedin.com/in/noambrand/"><img src="https://img.shields.io/badge/LinkedIn-noambrand-0A66C2?logo=linkedin&logoColor=white" alt="LinkedIn"></a>
  <a href="https://www.facebook.com/noambbb/"><img src="https://img.shields.io/badge/Facebook-noambbb-1877F2?logo=facebook&logoColor=white" alt="Facebook"></a>
  <a href="mailto:noambbb@gmail.com"><img src="https://img.shields.io/badge/Email-noambbb%40gmail.com-EA4335?logo=gmail&logoColor=white" alt="Email"></a>
</p>
