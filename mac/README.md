# Kivun Terminal — macOS support deprecated as of v1.2.4

**Kivun Terminal no longer ships a macOS build.** v1.2.0 → v1.2.3 each tried a different Mac terminal (Apple Terminal → iTerm2 → WezTerm) and each failed at mixed Hebrew + English rendering. In our tests as of 2026-05, no native macOS terminal correctly rendered bidirectional Hebrew+English text inside Claude Code. Gal Tidhar's guide describes a working setup: [I made my terminal speak Hebrew](https://gal.tidhar.org.il/blog/hebrew-terminal/) (2026-06: WezTerm with `bidi_enabled = true` plus the Miriam Mono CLM font, whose Hebrew letters are as wide as its Latin ones). We have not tested it on a Mac.

Verified failure points:

- **Apple Terminal** — has no BiDi engine. Paragraph direction cannot be set; Hebrew runs render LTR.
- **iTerm2 3.6.x** — BiDi engine mirrors Hebrew even with `BiDi=1` plist set. See [Claude Code #34134](https://github.com/anthropics/claude-code/issues/34134).
- **WezTerm 20240127+** — `bidi_enabled = true` detects direction but [character shaping is broken](https://github.com/wezterm/wezterm/discussions/5423). Mixed Hebrew+English does not render correctly.
- **Kitty / Alacritty / Foot** — no BiDi support shipped. See [kitty #2109](https://github.com/kovidgoyal/kitty/issues/2109), [alacritty #663](https://github.com/alacritty/alacritty/issues/663), [foot #756](https://codeberg.org/dnkl/foot/issues/756).
- **"Ghostty RTL fork"** — does not exist as a maintained project. The GitHub mirror sometimes referenced is a stale copy with zero original commits. Upstream Ghostty has accepted RTL [in principle](https://github.com/ghostty-org/ghostty/discussions/9774) but has not shipped it.

For Hebrew (or any RTL language) work with Claude Code today, use the **Linux** or **Windows** builds — both render correctly via Konsole. See the [root README](../README.md) for downloads.

**The Mac route:** follow [Gal Tidhar's guide](https://gal.tidhar.org.il/blog/hebrew-terminal/). It sets up WezTerm and the Miriam Mono CLM font with an install script, for Claude Code in Hebrew on macOS. It is his project, not part of Kivun.

We will re-evaluate macOS when an upstream terminal ships verified working BiDi for mixed scripts. Track that effort at the [Ghostty RTL discussions](https://github.com/ghostty-org/ghostty/discussions/9774).

## Uninstalling a v1.2.x macOS install

If you previously installed `Kivun_Terminal_Setup_mac.pkg` (v1.2.0–v1.2.3), remove it with:

```bash
sudo /usr/local/share/kivun-terminal/uninstall.sh
```

If that script is missing, download a copy: [`uninstall.sh` (v1.10.0 source)](https://raw.githubusercontent.com/noambrand/kivun-terminal-wsl/v1.10.0/mac/_archive/uninstall.sh), then run it with `bash uninstall.sh`.

The uninstaller removes the desktop shortcut, the Finder Quick Action, the `/usr/local/share/kivun-terminal/` tree, and the `com.kivun.terminal` pkg receipt. It deliberately leaves Homebrew, Node.js, Git, Claude Code, and (if installed by v1.2.2/v1.2.3) WezTerm in place — remove those manually if desired.

## Earlier macOS source

The v1.2.3 macOS source (the .pkg postinstall, the .pkg builder, the WezTerm config, the uninstaller and the old README) is in the repository history: see [`mac/_archive` at v1.10.0](https://github.com/noambrand/kivun-terminal-wsl/tree/v1.10.0/mac/_archive). None of it is part of current releases.

## Rolling back to v1.2.3

The `Kivun_Terminal_Setup_mac.pkg` from the v1.2.3 GitHub Release is preserved for users who want to keep using the deprecated build (with its known Hebrew rendering issues). See the [v1.2.3 release page](https://github.com/noambrand/kivun-terminal-wsl/releases/tag/v1.2.3) — note the deprecation banner there.
