# WezTerm Config

My [WezTerm](https://wezfurlong.org/wezterm/) config: a tmux-style,
keyboard-driven setup with a Catppuccin Mocha theme and a custom status bar.

Everything lives in a single file: [`wezterm.lua`](./wezterm.lua).

## Install

WezTerm loads `~/.config/wezterm/wezterm.lua` on startup. To use this config:

```bash
git clone <this-repo> ~/.config/wezterm
```

Then launch (or relaunch) WezTerm. After an edit, reload in place with
**`Leader` → `r`**. Most settings apply without a restart.

### Requirements

- **WezTerm** (recent build; uses `config_builder`, `SplitPane`, key tables).
- **Fonts:** [JetBrains Mono](https://www.jetbrains.com/lp/mono/) and
  [Symbols Nerd Font](https://www.nerdfonts.com/) (the tab bar, status icons,
  and powerline separators need the Nerd Font glyphs).
- **git** on `PATH`. The right-side status bar shows the branch and a dirty
  marker inside a repo.

## The Leader key

Most shortcuts are chords: press the **leader**, release, then press the next
key, like tmux.

- **Leader = `Ctrl+a`**, with a 1.5-second timeout.
- Need a literal `Ctrl+a` (e.g. jump-to-line-start in your shell)? Press
  **`Leader` then `Ctrl+a`**.

In the tables below, `Leader x` means "press `Ctrl+a`, then `x`."

## Keybindings

### Panes

| Keys | Action |
| --- | --- |
| `Leader \` | Split horizontally (new pane to the side) |
| `Leader -` | Split vertically (new pane below) |
| `Leader h` / `j` / `k` / `l` | Move focus left / down / up / right |
| `Leader ← ↓ ↑ →` | Resize the active pane (by 5) in that direction |
| `Leader z` | Toggle zoom (fullscreen the active pane) |
| `Leader x` | Close the active pane (asks to confirm) |
| `Leader s` | Pick a pane and swap it with the active one |
| `Leader d` | Pop the active pane out into its own window (moves it) |
| `Leader o` | Open a brand-new window with a fresh shell (creates one) |
| `Leader Ctrl+r` | Enter **sticky resize mode** (see below) |

`Leader d` and `Leader o` are easy to mix up. `d` **moves** the pane you're in
somewhere else; `o` **creates** something new and leaves your panes alone.

Wezterm has no drag-to-detach gesture on the tab bar (dragging a tab only
reorders it). `Leader d` is the substitute: it moves the **active pane** into a
new window. If the tab holds a single pane, that detaches the tab. If the tab is
split, only the focused pane leaves and the others stay put. On the last
remaining pane it does nothing, because that would leave an empty window behind.
There's no way to merge a window back in as a tab, so for a temporary
"make this bigger" use `Leader z` instead.

#### Sticky resize mode

`Leader Ctrl+r` enters a mode where you resize without holding the leader each
time:

- `h j k l` or the **arrow keys**: nudge the border (by 3) each press.
- `Esc`, `Enter`, or `q`: leave the mode.

A `⤢ RESIZE` badge appears at the bottom-left while it's active.

### Tabs

| Keys | Action |
| --- | --- |
| `Leader t` | New tab |
| `Leader n` / `p` | Next / previous tab |
| `Leader 1`…`9` | Jump to tab 1–8 (`9` jumps to the **last** tab) |
| `Alt 1`…`9` | Jump to tab 1–9 directly (no leader needed) |
| `Leader ,` | Rename the current tab (prompts for a name) |
| `Leader q` | Close the current tab (asks to confirm) |
| `Leader f` | Fuzzy tab switcher |

### Workspaces

| Keys | Action |
| --- | --- |
| `Leader w` | Fuzzy workspace switcher / launcher |

The status bar shows the active workspace name at the far right.

### Copy, search & paste

| Keys | Action |
| --- | --- |
| `Leader [` | Enter copy mode (vi-style selection) |
| `Leader /` | Search the scrollback (case-insensitive) |
| `Leader Space` | Quick-select (grab URLs, paths, hashes by label) |
| `Leader v` | Paste from the clipboard |

### Font size

| Keys | Action |
| --- | --- |
| `Ctrl+=` | Increase font size |
| `Ctrl+-` | Decrease font size |
| `Ctrl+0` | Reset to default size |

Note: the window does **not** resize when you change font size
(`adjust_window_size_when_changing_font_size = false`).

### Config

| Keys | Action |
| --- | --- |
| `Leader r` | Reload the config |

### Mouse

| Action | Result |
| --- | --- |
| `Ctrl` + left-click | Open the link under the cursor |
| Right-click | Paste from the clipboard |

## Status bar

- **Left:** a badge for the active mode: `⤢ RESIZE` in resize mode, or
  `⌨ LEADER` while the leader is pending.
- **Right:** workspace · current directory (basename) · git branch
  (`*` = uncommitted changes) · battery · clock. The config caches git lookups
  for 3 seconds so the bar doesn't shell out on every tick.

## Appearance notes

- **Theme:** Catppuccin Mocha, 92% window opacity.
- **Font:** JetBrains Mono Medium, 13pt, with ligatures enabled.
- **Tab bar:** custom retro (non-fancy) style with powerline separators, tabs
  numbered and labeled by title or the running program.
- **`enable_wayland = false`**: on GNOME/Wayland the native backend mis-sizes
  the window when you snap or tile it, so the bottom rows spill off-screen.
  Running through XWayland fixes it.

## Making changes

The file has comments throughout, grouped into sections (theme, fonts,
appearance, tab bar, status, keybindings, mouse). Keybindings live in the
`config.keys` table. Each entry maps a `key` + `mods` combo to an `action`.
A given `key`+`mods` pair maps to one action only. If two entries share the
same combo, the **last one defined wins**.
