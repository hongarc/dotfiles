#!/usr/bin/env bash
# Send contextual Ghostty notifications and update the tmux waiting indicator.
# Built-in banners are disabled with preferredNotifChannel to avoid duplicates.
#
# Argument: `wait` (needs input), `done` (turn finished), or `fail` (API error).
# Registered in ~/.claude/settings.json. Claude emits terminalSequence from
# the JSON output, including when running inside tmux or outside it.
set -eu

kind=${1:-wait}

input=$(cat)

# Stop already reports the final answer. A later idle reminder is redundant.
if [ "$kind" = wait ]; then
  notification_type=$(jq -r '.notification_type // ""' <<<"$input")
  case $notification_type in
    permission_prompt|agent_needs_input|elicitation_dialog|elicitation_url_dialog) ;;
    *) exit 0 ;;
  esac
fi

if [ -n "${TMUX_PANE:-}" ]; then
  case $kind in
    wait|fail)
      # Keep this WINDOW-scoped: pane-focus-in clears the window's flag.
      # A pane-scoped flag would shadow that reset and stay lit forever.
      tmux set-option -w -t "$TMUX_PANE" @claude_wait 1 2>/dev/null || true
      ;;
    done)
      tmux set-option -w -t "$TMUX_PANE" @claude_wait 0 2>/dev/null || true
      ;;
  esac
fi

# Strip terminal controls and OSC field separators from untrusted message text.
# This is an excerpt, not an extra model call to generate a summary.
jq -c --arg kind "$kind" '
  def clean: gsub("[\u0000-\u001f\u007f-\u009f;]"; " ")
    | gsub("\\s+"; " ") | sub("^ +"; "") | sub(" +$"; "");
  def preview: gsub("(?m)^ *#{1,6} +"; "")
    | gsub("\\[(?<label>[^]\\n]+)\\]\\([^)]*\\)"; "\(.label)")
    | gsub("`|\\*\\*|__"; "") | clean;
  . as $input
  | ($input.cwd // "" | split("/") | map(select(length > 0)) | last // "Claude Code" | clean) as $project
  | (if $kind == "done" then "Claude finished"
      elif $kind == "fail" then "Claude stopped with an error"
      else "Claude needs you" end) as $status
  | (if $kind == "done" then "Turn finished"
      elif $kind == "fail" then "Check Claude for error details"
      else "Needs your attention" end) as $fallback
  | (if $kind == "done" then $input.last_assistant_message
      elif $kind == "fail" then $input.error_details // $input.last_assistant_message // $input.error
      else $input.message end // "" | preview) as $excerpt
  | (if $excerpt == "" then $fallback else $excerpt end) as $body
  | {terminalSequence: ("\u001b]777;notify;" + $status + " · " + $project + ";"
      + (if ($body | length) > 240 then $body[:239] + "…" else $body end) + "\u0007")}
' <<<"$input"
