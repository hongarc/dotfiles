#!/usr/bin/env bash
# Desktop notification for a Claude Code session running in tmux, whose click
# action jumps to the pane that raised it.
#
# Why not let tmux-agent-sidebar do this: its notifier is a hardcoded
# `osascript -e 'display notification'` (src/desktop_notification.rs:239), and
# that AppleScript command has no click action at all — the notification is
# attributed to Script Editor, so clicking it does nothing. The sidebar's own
# jump-to-pane lives inside its running TUI (src/tmux/commands.rs:101) and is
# not exposed as a subcommand, so nothing external can call it. Hence our own
# notifier: terminal-notifier's -execute runs a command on click.
#
# Argument: `wait` (Claude needs you) or `done` (turn finished).
# Registered in ~/.claude/settings.json. The hook payload on stdin is drained
# and ignored; the pane comes from $TMUX_PANE, which Claude Code inherits from
# the shell it was started in.
set -eu

kind=${1:-wait}

cat >/dev/null 2>&1 || true

[ -n "${TMUX_PANE:-}" ] || exit 0
command -v terminal-notifier >/dev/null 2>&1 || exit 0

pane=$TMUX_PANE
info=$(tmux display -p -t "$pane" \
  '#{session_name}|#{window_index}|#{pane_current_path}|#{pane_active}#{window_active}#{session_attached}' \
  2>/dev/null) || exit 0

session=${info%%|*}; rest=${info#*|}
window=${rest%%|*};  rest=${rest#*|}
cwd=${rest%%|*}
watching=${rest##*|}   # "111" only when this pane is the one on screen
[ -n "$session" ] || exit 0

# Update the tab flag FIRST, unconditionally. The suppression check below may
# exit early, and it must only ever suppress the banner — never leave the red
# dot lit on a pane that has finished. (Getting this backwards stranded the dot
# on every pane whose turn ended while it was on screen.)
case $kind in
  wait)
    title="Claude needs you"
    # Lights the red dot in the window tab. @claude_wait is WINDOW-scoped:
    # options.conf clears it with `set -w @claude_wait 0` on pane-focus-in, and
    # tmux resolves #{@claude_wait} pane-first, so a pane-scoped value here
    # would shadow that 0 and strand the dot on forever.
    tmux set-option -w -t "$pane" @claude_wait 1 2>/dev/null || true
    ;;
  done)
    title="Claude finished"
    tmux set-option -w -t "$pane" @claude_wait 0 2>/dev/null || true
    ;;
  *) title="Claude" ;;
esac

# Don't interrupt someone who is already looking at this pane. lsappinfo needs
# no Accessibility permission, unlike a System Events frontmost query.
if [ "$watching" = "111" ]; then
  front=$(lsappinfo info -only bundleid "$(lsappinfo front 2>/dev/null)" 2>/dev/null || true)
  case $front in *com.mitchellh.ghostty*) exit 0 ;; esac
fi

# -group replaces this pane's previous notification instead of stacking.
terminal-notifier \
  -title "$title" \
  -subtitle "$(basename "${cwd:-$PWD}") — $session:$window" \
  -message "Click to jump to this pane" \
  -group "claude-$pane" \
  -execute "$HOME/.claude/hooks/tmux-focus.sh $pane" \
  >/dev/null 2>&1 || true
