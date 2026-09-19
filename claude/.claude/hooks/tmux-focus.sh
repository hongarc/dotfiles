#!/usr/bin/env bash
# Bring the tmux pane named by $1 to the front: retarget a client at its
# session, select the window and pane, then raise Ghostty.
#
# Called from a notification's click action (terminal-notifier -execute), so it
# runs with no TMUX in the environment — every tmux target is therefore spelled
# out rather than relying on "current". Exits quietly when the pane is gone,
# which is normal: the agent may have finished and the window closed between
# the notification firing and the click.
set -eu

pane=${1:?usage: tmux-focus.sh <pane-id>}

info=$(tmux display -p -t "$pane" '#{session_name}|#{window_index}' 2>/dev/null) || exit 0
session=${info%%|*}
window=${info##*|}
[ -n "$session" ] || exit 0

# Prefer a client already attached to this session — switching that one keeps
# any other client where its user left it. Otherwise retarget the most recently
# active client. `client_activity` is a unix timestamp, so a reverse numeric
# sort puts the freshest first.
client=$(tmux list-clients -F '#{client_activity} #{client_session} #{client_name}' 2>/dev/null |
  sort -rn |
  awk -v s="$session" '$2 == s { print $3; exit }')

if [ -z "${client:-}" ]; then
  client=$(tmux list-clients -F '#{client_activity} #{client_name}' 2>/dev/null |
    sort -rn | head -1 | cut -d' ' -f2-)
  [ -n "${client:-}" ] && tmux switch-client -c "$client" -t "$session" 2>/dev/null || true
fi

tmux select-window -t "$session:$window" 2>/dev/null || true
tmux select-pane -t "$pane" 2>/dev/null || true

open -a Ghostty 2>/dev/null || true
