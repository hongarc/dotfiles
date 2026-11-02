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

`stow-all.sh` auto-discovers every top-level directory as a package, so a new
one only needs to exist to be linked.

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
non-interactive `claude -p` sessions. Excerpts may contain project or error details;
hide notification previews in macOS settings if these are sensitive. Clicking a
notification is handled by Ghostty and does not select a specific tmux pane.
