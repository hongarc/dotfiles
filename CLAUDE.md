# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Overview

This is a personal dotfiles repository managed with [GNU Stow](https://www.gnu.org/software/stow/). Each top-level directory represents a stow package that mirrors the target file structure (usually `~`).

## Commands

```bash
# Apply all configurations to home directory
./stow-all.sh

# Apply specific package
stow zsh
stow tmux
stow neovim

# Remove a package
stow -D zsh

# Dry run (preview changes)
stow -n zsh
```

The `.stowrc` file sets `--target=~` and ignores `.DS_Store`/`Thumbs.db` by default.

## Structure

```
dotfiles/
├── zsh/          # Shell: .zshrc, .zsh_plugins.txt, starship.toml
├── tmux/         # Tmux config with Catppuccin theme
├── neovim/       # LazyVim-based Neovim config
├── ghostty/      # Ghostty terminal config (macOS)
├── git/          # Shared git config; identity split into untracked config.local
├── hunk/         # hunk diff viewer config (Catppuccin frappe, split view)
├── lazygit/      # LazyGit TUI config
├── lazydocker/   # LazyDocker TUI config
├── yazi/         # Yazi file manager config
├── btop/         # btop system monitor config
├── claude/       # Claude Code statusline
├── aerospace/    # AeroSpace tiling window manager (macOS)
└── hyprland/     # Hyprland Wayland bundle (Fedora)
```

## Key Configurations

### Zsh (`zsh/`)
- Uses **Antidote** plugin manager with plugins defined in `.zsh_plugins.txt`
- **Starship** prompt configured in `.config/starship.toml`
- Key plugins: fzf-tab, zoxide, zsh-autosuggestions, zsh-syntax-highlighting
- FZF completion trigger: `//`
- `options.zsh` re-asserts a blinking block cursor (`\e[1 q`) in `precmd` so it
  survives tmux
- `functions.zsh` holds standalone ports of the oh-my-zsh functions worth having
  (`take`, `x`/`extract`, `copypath`, `copyfile`, `zsh_stats`) plus the ZLE
  widgets `keys.zsh` binds (`copybuffer` on Ctrl-O, `sudo-command-line` on
  Esc Esc). Nothing in it depends on omz's `lib/` — the ports are deliberate, so
  don't swap them back for `ohmyzsh/ohmyzsh path:lib/*` bundles
- **omz plugin gotcha:** an `ohmyzsh/ohmyzsh path:plugins/<name>` bundle does NOT
  pull in the omz `lib/` functions that plugin calls. `plugins/git` is the live
  example: its `ggl`/`ggp`/`ggpull`/`ggpush` call `git_current_branch`, which
  upstream keeps in `lib/git.zsh`. We define it in `functions.zsh` instead.
  Symptom of a missing lib function: `zsh: command not found: <fn>` when running
  a plugin alias. Check with `rg -o '<libfn>' plugins/<name>/*.plugin.zsh`
- The main keymap is aliased to `viins`, so key bindings need `-M viins`/`-M vicmd`
  to take effect (a bare `bindkey` hits `main`, i.e. `viins`)

### Ghostty (`ghostty/`)
- Config lives at `~/.config/ghostty/config` (XDG); Ghostty reads that on macOS
  too, so the `~/Library/Application Support/com.mitchellh.ghostty/` copy is
  deliberately unused — keeping both would silently drift
- `shell-integration-features = no-cursor` is required for the blinking block
  cursor. Ghostty's zsh integration registers a `zle-line-init` hook that prints
  `\e[5 q` (bar); zle runs *after* `precmd`, so it overrides the shell's cursor
  on every prompt. Symptom if re-enabled: block cursor at startup, bar at the
  prompt, and a nested `zsh` looks correct (the integration is injected once via
  a `ZDOTDIR` swap and is not inherited by child shells)

### Neovim (`neovim/`)
- Based on **LazyVim** starter template
- Entry point: `init.lua` → `lua/config/lazy.lua`
- Custom plugins in `lua/plugins/`
- Custom keymaps in `lua/config/keymaps.lua`

### Tmux (`tmux/`)
- Entry: `.tmux.conf` sets prefix then sources four modules from `.config/tmux/`:
  - `options.conf` — server/session/window options (terminal, mouse, history, focus-events, base-index, etc.)
  - `theme.conf` — Catppuccin (frappe) + status bar
  - `keys.conf` — all bindings (splits, pane nav, resize, window switch, reload, copy-mode)
  - `plugins.conf` — plugin env vars + `run` loaders
- Plugins: catppuccin, tmux-cpu, tmux-battery, tmux-fzf, tmux-agent-sidebar
- Status bar at top: session (left), application + cpu (right)
- Prefix: `Ctrl-m`
- **Colemak keyboard layout** bindings: hnei instead of hjkl
- Key bindings:
  - Split (open in current path): `|` horizontal, `-` vertical, `c` new window
  - Pane navigation: `h/n/e/i` (Colemak)
  - Pane resize (repeatable): `H/N/E/I`
  - Window switching: `u/y` (next/previous)
  - tmux-fzf menu: `f` (popup)
  - Agent sidebar: `a` this window, `A` all windows (not `e`/`E` — those are
    Colemak pane-up / resize-up)
  - Reload config: `r`
- Copy mode: vi-style with Colemak navigation, `v` to select, `y` copies via `pbcopy`
- Windows/panes start at index 1

### Colemak Navigation Note

This setup uses **Colemak keyboard layout** navigation keys throughout:
- `h/n/e/i` replaces `h/j/k/l` for left/down/up/right
- This applies to tmux pane navigation, copy mode, and vim-style keybindings
- AeroSpace window focus/move too, via `[key-mapping] preset = 'colemak'` — that
  preset resolves `h/n/e/i` to the physical QWERTY `h/j/k/l` keys, so writing
  `hjkl` there would land on QWERTY `h/y/n/u` instead. `j/k/l` are workspaces.

## Git Submodules

Tmux plugins are git submodules. After cloning:
```bash
git submodule update --init --recursive
```

## Harness: Dotfiles Consistency

**Goal:** Keep theme, keybindings, and bootstrap consistent across all tools (tmux, zsh, neovim, lazygit, lazydocker, yazi, btop, hyprland).

**Trigger:** For any cross-tool consistency request (make configs consistent, theme/keybinding consistency, audit my dotfiles, re-run the consistency check), use the `dotfiles-consistency` skill. Simple single-tool questions can be answered directly. Single-nvim-plugin asks → `polaron`; applying one known edit → `quark`/`/implement`.

**Reviewers:** `theme-reviewer` (Catppuccin frappe uniformity), `keybind-reviewer` (Colemak `hnei` parity), `repro-reviewer` (stow/submodules/lockfiles/hygiene). All read-only; fixes route to `quark`.

**Changelog:**
| Date | Change | Target | Reason |
|------|--------|--------|--------|
| 2026-06-19 | Initial build (lean harness) | agents/{theme,keybind,repro}-reviewer, skills/dotfiles-consistency | reuse global dotfiles-audit; add parallel per-dimension reviewers + orchestrator |
