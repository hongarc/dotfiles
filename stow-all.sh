#!/usr/bin/env bash
set -eu

# Warn if tmux is too old for this config (needs >= 3.4; Amazon Linux 2 ships 1.8).
if command -v tmux >/dev/null 2>&1; then
  tmux_ver=$(tmux -V | sed -E 's/tmux ([0-9.]+).*/\1/')
  if [ "$(printf '%s\n3.4\n' "$tmux_ver" | sort -V | head -1)" != "3.4" ]; then
    echo "WARNING: tmux $tmux_ver < 3.4 — config uses the sync terminal feature (3.4)," >&2
    echo "         plus allow-passthrough (3.3), %if/%hidden and Catppuccin." >&2
    echo "         Build a newer tmux from source; see tmux/README.md." >&2
  fi
fi

# Ensure tmux plugins (and any other submodules) are present on a fresh clone
git submodule update --init --recursive

# tmux-agent-sidebar hooks: Claude Code runs hook.sh from its own plugin cache,
# where PLUGIN_DIR has no bin/. That copy then looks for ~/.tmux/plugins (TPM) —
# which this repo does not use — and otherwise gives up silently, so the sidebar
# would show git status and nothing else. Putting the binary on PATH gives the
# wrapper a resolvable third option. Skipped until the binary is downloaded
# (see tmux/README.md).
sidebar_bin="$PWD/tmux/.config/tmux/plugins/hiroppy/tmux-agent-sidebar/bin/tmux-agent-sidebar"
if [ -x "$sidebar_bin" ]; then
  mkdir -p ~/.local/bin
  ln -sf "$sidebar_bin" ~/.local/bin/tmux-agent-sidebar
fi

# Re-stow all packages (idempotent: -R removes then re-creates symlinks)
# */  auto-discovers every top-level directory as a stow package
stow -Rt ~ */
