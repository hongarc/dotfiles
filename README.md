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
