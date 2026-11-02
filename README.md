# Dotfiles

Configuration files managed with [GNU Stow](https://www.gnu.org/software/stow/).

## Packages

```
dotfiles/
├── zsh/          # .zshrc, .zsh_plugins.txt, starship.toml — Antidote + Starship
├── tmux/         # Catppuccin Frappé theme, Colemak bindings, Ctrl-m prefix
├── neovim/       # LazyVim-based config with custom plugins and keymaps
├── ghostty/      # Terminal (macOS) — Frappé theme, blinking block cursor
├── git/          # Shared git config; identity split into untracked config.local
├── hunk/         # Diff viewer — Frappé, split view
├── lazygit/      # Git TUI — Frappé palette, Colemak keybindings
├── lazydocker/   # Docker TUI — Frappé palette
├── yazi/         # File manager — Frappé theme
├── btop/         # System monitor config
├── claude/       # Claude Code statusline
├── aerospace/    # Tiling window manager (macOS)
├── hyprland/     # Wayland compositor bundle (Fedora) — see hyprland/README.md
└── stow-all.sh   # Apply all packages at once
```

`stow-all.sh` uses an explicit package list, with AeroSpace on macOS and Hyprland
on Linux. Add new packages to that list. Scratch directories are not deployed.
The script works from any working directory; `--dry-run` previews links without
updating submodules or creating the sidebar launcher.

## Fresh machine bootstrap

```bash
# 1. Clone
git clone https://github.com/hongarc/dotfiles.git ~/dotfiles
cd ~/dotfiles

# 2. Pull submodules (tmux plugins, etc.)
git submodule update --init --recursive

# 3. Install tools
brew bundle --file=Brewfile

# 4. Link configs into home directory
./stow-all.sh
```

## Stow commands

```bash
# Apply all packages (idempotent)
./stow-all.sh

# Preview all packages without changing home directory
./stow-all.sh --dry-run

# Apply or re-apply a single package
stow -Rt ~ zsh

# Remove a package's symlinks
stow -Dt ~ zsh

# Dry run — preview what would change
stow -nRt ~ zsh
```

## Key details

- **Keyboard layout:** Colemak — navigation keys are `h/n/e/i` instead of `h/j/k/l`
- **Theme:** Catppuccin Frappé throughout (ghostty, tmux, lazygit, lazydocker, yazi, hunk)
- **Cursor:** blinking block — set by ghostty and re-asserted each zsh prompt
- **Tmux prefix:** `Ctrl-m`
- **FZF completion trigger:** `//`
- **Plugin manager:** Antidote (zsh), LazyVim/Lazy.nvim (neovim)

### Git and Docker navigation

LazyGit uses `h/n/e/i` for left/down/up/right. `F3` repeats a search forward and
`F2` repeats it backward. `Ctrl+n` moves a commit down; `Ctrl+e` moves it up
(Alt+Down/Up also work). `j` opens interactive rebase in Commits or initializes
a submodule in Submodules. These actions can change Git state.

Menus and scrolling keep LazyGit's defaults: `W` for diff, `Ctrl+s` for filtering,
`PgUp/PgDown` or `Ctrl+u/Ctrl+d` for scrolling. `I` ignores a file, `s` stashes all
changes, and `S` opens stash options. `Z` redoes an undo; `Ctrl+r` opens recent
repositories. `C` copies a commit for cherry-picking in Commits.

LazyDocker 0.25 does not support custom navigation bindings. Use arrows and Tab.
Its `e` key edits project configuration or toggles stopped containers, depending
on the focused panel.

## Claude notifications in Ghostty

The Claude hook sends Ghostty a project name and a plain-text excerpt of the
final response (up to 240 characters). Permission and MCP input requests show
their request text. API failures show error details and light the tmux waiting
indicator. Idle reminders and informational events are ignored.

Requires `jq`, Ghostty desktop notification permission, and a Claude Code
version supporting the hook output field `terminalSequence` (tested configuration:
2.1.314). In tmux, `allow-passthrough on` must be enabled. No `terminal-notifier`
installation is needed. The hook strips terminal controls from message text.

After stowing `claude`, merge these entries into `~/.claude/settings.json`.
Keep any existing hooks in each array. This machine-local file is not tracked.

```json
{
  "preferredNotifChannel": "notifications_disabled",
  "hooks": {
    "Stop": [{
      "hooks": [{
        "type": "command",
        "command": "bash ~/.claude/hooks/tmux-notify.sh done",
        "timeout": 5
      }]
    }],
    "StopFailure": [{
      "hooks": [{
        "type": "command",
        "command": "bash ~/.claude/hooks/tmux-notify.sh fail",
        "timeout": 5
      }]
    }],
    "Notification": [{
      "hooks": [{
        "type": "command",
        "command": "bash ~/.claude/hooks/tmux-notify.sh wait",
        "timeout": 5
      }]
    }]
  }
}
```

`notifications_disabled` disables only the built-in generic banners. Hooks still
run and send custom notifications through Ghostty using OSC 777. Keep the tmux
sidebar's notifications disabled to avoid duplicates, then restart Claude.
The hooks work with and without tmux, but Claude ignores `terminalSequence` in
non-interactive `claude -p` sessions. In this repository's LazyVim configuration
(`nv`), the managed Claude terminal forwards OSC 777 notifications to Ghostty,
including through outer tmux. Other embedded terminals do not forward them.
Restart Neovim after updating the configuration. This does not configure the
separate Boson editor launched by `v`.

Excerpts may contain project or error details;
hide notification previews in macOS settings if these are sensitive. Clicking a
notification is handled by Ghostty and does not select a specific tmux pane.
