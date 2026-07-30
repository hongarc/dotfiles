#!/usr/bin/env bash
#
# Claude Code status line. Reads the status JSON on stdin and prints one line:
#
#   <model> (name tinted by effort) │ <ctx>% (used/total) │ <cache> │ <cost> │
#   +lines -lines │ <5h>% (reset) │ <week>% (reset) │ <branch> +staged !mod ?untracked ⇡ahead
#
# Colors are Catppuccin frappe to match starship + tmux. Visual hierarchy:
#   colored = act on it (usage %, git flags, line churn) · dim = context detail.

set -euo pipefail

input=$(cat)

# ---------- Catppuccin frappe palette (real escape bytes) ----------
# Honor the NO_COLOR convention (https://no-color.org): render plain text.

if [[ -n ${NO_COLOR:-} ]]; then
  RESET='' GREEN='' YELLOW='' RED='' BLUE='' DIM='' MAUVE='' LAVENDER='' SKY='' PEACH='' GITB=''
  SEP=" │ "
else
  RESET=$'\033[0m'
  # threshold colors (green<70 / yellow<90 / red) — for meters that fill up
  GREEN=$'\033[38;2;166;209;137m'  # #a6d189
  YELLOW=$'\033[38;2;229;200;144m' # #e5c890
  RED=$'\033[38;2;231;130;132m'    # #e78284
  # fixed accents — for identity/info that is never "urgent"
  LAVENDER=$'\033[38;2;186;187;241m' # #babbf1 model (distinct from every effort color)
  MAUVE=$'\033[38;2;202;158;230m'  # #ca9ee6  effort xhigh
  SKY=$'\033[38;2;153;209;219m'    # #99d1db  cache
  PEACH=$'\033[38;2;239;159;118m'  # #ef9f76  cost
  BLUE=$'\033[38;2;140;170;238m'   # #8caaee  git ahead/behind
  GITB=$'\033[38;2;229;141;93m'    # #e58d5d  git branch (matches starship)
  DIM=$'\033[38;2;131;139;167m'    # overlay1 #838ba7
  SEP=" "$'\033[38;2;98;104;128m'"│${RESET} " # surface2 divider, space-padded
fi

# ---------- Icons (Nerd Font; \x = raw UTF-8 bytes, works on bash 3.2+) --------
# Swap any that render as tofu (□) for a codepoint your Nerd Font ships.
ICON_MODEL=$'\xf3\xb0\xa7\x91' # U+F09D1 nf-md-robot (model)
ICON_BRANCH=$'\xef\x90\x98' # U+F418 nf-oct-git_branch
ICON_CACHE=$'\xef\x87\x80'  # U+F1C0 nf-fa-database
ICON_COST=$'\xef\x85\x95'   # U+F155 nf-fa-dollar-sign
ICON_LINES=$'\xf3\xb0\xa6\x93' # U+F0993 nf-md-plus-minus-variant (± diff churn)
ICON_FIVE=$'\xef\x83\xa7'   # U+F0E7 nf-fa-bolt

# Context fill gauge: a pie that fills as usage rises (nf-md circle-slice,
# empty -> full). Conveys "how full" at a glance better than a static icon.
CTX_GAUGE=(
  $'\xf3\xb0\x9d\xa5'  # U+F0765 circle_outline (empty)
  $'\xf3\xb0\xaa\x9e'  # U+F0A9E circle_slice_1
  $'\xf3\xb0\xaa\x9f'  # U+F0A9F circle_slice_2
  $'\xf3\xb0\xaa\xa0'  # U+F0AA0 circle_slice_3
  $'\xf3\xb0\xaa\xa1'  # U+F0AA1 circle_slice_4
  $'\xf3\xb0\xaa\xa2'  # U+F0AA2 circle_slice_5
  $'\xf3\xb0\xaa\xa3'  # U+F0AA3 circle_slice_6
  $'\xf3\xb0\xaa\xa4'  # U+F0AA4 circle_slice_7
  $'\xf3\xb0\xaa\xa5'  # U+F0AA5 circle_slice_8 (full)
)

# Weekly fill gauge: a speedometer/gauge (Nerd Font md-gauge) — a bordered dial
# that fills empty->full. A "gauge" is literally a usage meter, so it reads
# sensibly for a rate limit, and its shape is distinct from the context pie and
# the 5h bolt. Only 4 source glyphs, so it steps coarsely (the % number is
# exact anyway); repeated across the 9 fill levels.
GAU_GAUGE=(
  $'\xf3\xb0\xa1\xb3'  # U+F0873 gauge-empty
  $'\xf3\xb0\xa1\xb3'  # U+F0873 gauge-empty
  $'\xf3\xb0\xa1\xb3'  # U+F0873 gauge-empty
  $'\xf3\xb0\xa1\xb5'  # U+F0875 gauge-low
  $'\xf3\xb0\xa1\xb5'  # U+F0875 gauge-low
  $'\xf3\xb0\x8a\x9a'  # U+F029A gauge (mid)
  $'\xf3\xb0\x8a\x9a'  # U+F029A gauge (mid)
  $'\xf3\xb0\xa1\xb4'  # U+F0874 gauge-full
  $'\xf3\xb0\xa1\xb4'  # U+F0874 gauge-full
)

# Fail-safe: a statusline must never render nothing. If any command trips the
# strict-mode guards below, emit a minimal line and exit clean instead of
# blanking. MODEL may be unset here, hence the default.
trap 'printf "%s%s %s%s\n" "$LAVENDER" "$ICON_MODEL" "${MODEL:-Claude}" "$RESET"; exit 0' ERR

# ---------- Formatters ----------

# 12345 -> 12k, 1500000 -> 1.5M (pure bash, no subprocess)
fmt_tokens() {
  local n=${1:-0}
  if ((n >= 1000000)); then
    printf '%d.%dM' $((n / 1000000)) $(((n % 1000000) / 100000))
  elif ((n >= 1000)); then
    printf '%dk' $(((n + 500) / 1000))
  else
    printf '%d' "$n"
  fi
}

# seconds -> 1d05h / 4h40m / 25m
fmt_duration() {
  local s=$1
  if ((s >= 86400)); then
    printf "%dd%02dh" $((s / 86400)) $(((s % 86400) / 3600))
  elif ((s >= 3600)); then
    printf "%dh%02dm" $((s / 3600)) $(((s % 3600) / 60))
  else
    printf "%dm" $((s / 60))
  fi
}

# usage-percentage color: green <70, yellow <90, red otherwise
pct_color() {
  local p=$1
  if ((p >= 90)); then
    printf '%s' "$RED"
  elif ((p >= 70)); then
    printf '%s' "$YELLOW"
  else
    printf '%s' "$GREEN"
  fi
}

# reasoning-effort color: matches Claude Code's own effort-level colors.
# Unknown/future level falls back to dim so a new level never breaks rendering.
effort_color() { # level
  case $1 in
    low)    printf '%s' "$YELLOW" ;;
    medium) printf '%s' "$GREEN" ;;
    high)   printf '%s' "$BLUE" ;;
    xhigh)  printf '%s' "$MAUVE" ;;
    max)    printf '%s' "$RED" ;;
    *)      printf '%s' "$DIM" ;;
  esac
}

# pct -> gauge array index: 0 = empty, then 8 fill levels (~12.5% each)
gauge_idx() { # pct
  local p=$1 i=0
  ((p > 0)) && i=$((p / 12 + 1))
  ((i > 8)) && i=8
  printf '%d' "$i"
}
ctx_gauge() { printf '%s' "${CTX_GAUGE[$(gauge_idx "$1")]}"; } # circular pie
gau_gauge() { printf '%s' "${GAU_GAUGE[$(gauge_idx "$1")]}"; } # bordered gauge dial

# a "icon NN% (detail)" meter: colored icon + %, dimmed parenthetical detail
meter() { # icon pct detail
  printf '%s%s %d%%%s %s(%s)%s' \
    "$(pct_color "$2")" "$1" "$2" "$RESET" "$DIM" "$3" "$RESET"
}

# git branch + working-tree flags (starship-style, only nonzero shown).
# Prints nothing when $1 is not inside a git repo.
git_segment() { # workdir
  local gs branch flags="" line xy
  local ahead=0 behind=0 staged=0 mod=0 unt=0 conf=0

  # In a huge repo the untracked-file walk dominates render time; set
  # STATUSLINE_GIT_UNTRACKED=no to skip it (drops the ?N count). --no-renames
  # skips the rename-detection pass, another cost when many files changed.
  local untracked=${STATUSLINE_GIT_UNTRACKED:-normal}
  gs=$(GIT_OPTIONAL_LOCKS=0 git -C "$1" status --porcelain=v2 --branch \
    --no-renames --untracked-files="$untracked" 2>/dev/null) || return 0
  [[ -n $gs ]] || return 0

  # branch name from the "# branch.head NAME" header (parameter expansion, no
  # subprocess; command-substitution-free so no eval on a hostile branch name)
  branch=${gs#*# branch.head }
  branch=${branch%%$'\n'*}
  [[ $branch == "(detached)" ]] && branch=$(git -C "$1" rev-parse --short HEAD 2>/dev/null)

  # Truncate a long branch name so it doesn't blow out the bar (env-tunable).
  local maxlen=${STATUSLINE_BRANCH_MAXLEN:-24}
  ((${#branch} > maxlen)) && branch="${branch:0:maxlen-1}…"

  # Parse porcelain v2 in pure bash (no awk, no eval). if-form (not `&&`) so a
  # false test can't return non-zero as the case's last command under set -e.
  while IFS= read -r line; do
    case $line in
      '# branch.ab '*)
        line=${line#\# branch.ab }             # "+A -B"
        ahead=${line%% *}; ahead=${ahead#+}
        behind=${line#*-}; behind=${behind%%[!0-9]*}
        ;;
      '1 '* | '2 '*)
        xy=${line:2:2}                         # staged char + worktree char
        if [[ ${xy:0:1} != . ]]; then staged=$((staged + 1)); fi
        if [[ ${xy:1:1} != . ]]; then mod=$((mod + 1)); fi
        ;;
      'u '*) conf=$((conf + 1)) ;;             # unmerged / conflicts
      '? '*) unt=$((unt + 1)) ;;               # untracked
    esac
  done <<<"$gs"

  ((conf > 0))   && flags+=" ${RED}✖${conf}${RESET}"
  ((staged > 0)) && flags+=" ${GREEN}+${staged}${RESET}"
  ((mod > 0))    && flags+=" ${YELLOW}!${mod}${RESET}"
  ((unt > 0))    && flags+=" ${DIM}?${unt}${RESET}"
  ((ahead > 0))  && flags+=" ${BLUE}⇡${ahead}${RESET}"
  ((behind > 0)) && flags+=" ${BLUE}⇣${behind}${RESET}"

  # Order: icon, flags, then branch LAST — so if the bar clips at the end, the
  # long (already-truncated) branch name goes first and the flags survive.
  printf '%s%s%s %s%s%s' "$GITB" "$ICON_BRANCH" "$flags" "$GITB" "$branch" "$RESET"
}

# ---------- Read input ----------

# One jq pass extracts every field as a tab-separated row (15 spawns -> 1).
# Fed to `read` via a here-string, not `< <(...)` — process substitution is a
# parse error under /bin/sh (bash 3.2 POSIX mode). resets_at is coerced to an
# epoch int here (floor floats; parse ISO-8601 strings) so bash arithmetic below
# can't choke on an unexpected shape.
ROW=$(jq -r '[
    .model.display_name // "?",
    .workspace.current_dir // .cwd // "",
    (.context_window.used_percentage // 0 | floor),
    .context_window.total_input_tokens // 0,
    .context_window.context_window_size // 0,
    .context_window.current_usage.cache_creation_input_tokens // 0,
    .context_window.current_usage.cache_read_input_tokens // 0,
    .cost.total_cost_usd // 0,
    .cost.total_lines_added // 0,
    .cost.total_lines_removed // 0,
    (.rate_limits.five_hour.used_percentage // 0 | floor),
    ((.rate_limits.five_hour.resets_at // 0) | if type == "string" then (fromdateiso8601? // 0) else floor end),
    (.rate_limits.seven_day.used_percentage // 0 | floor),
    ((.rate_limits.seven_day.resets_at // 0) | if type == "string" then (fromdateiso8601? // 0) else floor end),
    (.effort.level // ""),
    (.session_name // "")
  ] | @tsv' <<<"$input")

IFS=$'\t' read -r \
  MODEL WORKDIR \
  CTX_PCT CTX_USED CTX_TOTAL CACHE_WRITE CACHE_READ \
  COST LINES_ADDED LINES_REMOVED \
  FIVE_PCT FIVE_RESET WEEK_PCT WEEK_RESET \
  EFFORT SESSION_NAME \
  <<<"$ROW"

# Belt-and-suspenders: anything non-numeric would break the arithmetic below.
[[ $FIVE_RESET == *[!0-9]* ]] && FIVE_RESET=0 || true
[[ $WEEK_RESET == *[!0-9]* ]] && WEEK_RESET=0 || true

# $EPOCHSECONDS is a bash 5+ builtin (no fork); fall back to date(1) otherwise.
NOW=${EPOCHSECONDS:-$(date +%s)}
FIVE_LEFT=$((FIVE_RESET > NOW ? FIVE_RESET - NOW : 0))
WEEK_LEFT=$((WEEK_RESET > NOW ? WEEK_RESET - NOW : 0))

# ---------- Assemble segments, join with the separator ----------

# model — the model NAME is colored by reasoning effort (see effort_color): the
# color itself is the effort indicator, no separate text. Falls back to lavender
# when .effort is absent (models without the param).
model_color=$LAVENDER
[[ -n $EFFORT ]] && model_color=$(effort_color "$EFFORT")
model_seg="${model_color}${ICON_MODEL} ${MODEL}${RESET}"
segments=("$model_seg")

segments+=(
  # context — pie gauge fills with usage; color also shifts green->red
  "$(meter "$(ctx_gauge "$CTX_PCT")" "$CTX_PCT" "$(fmt_tokens "$CTX_USED")/$(fmt_tokens "$CTX_TOTAL")")"
  # cache — sky accent, dimmed values (low-priority info)
  "${SKY}${ICON_CACHE}${RESET} ${DIM}↑$(fmt_tokens "$CACHE_WRITE") ↓$(fmt_tokens "$CACHE_READ")${RESET}"
  # cost — peach accent (money); icon already implies $, so no literal $ prefix
  "${PEACH}${ICON_COST}$(printf '%.2f' "$COST")${RESET}"
  # lines — dim pencil, green/red churn
  "${DIM}${ICON_LINES}${RESET} ${GREEN}+${LINES_ADDED}${RESET} ${RED}-${LINES_REMOVED}${RESET}"
  "$(meter "$ICON_FIVE" "$FIVE_PCT" "$(fmt_duration "$FIVE_LEFT")")"
  # weekly — bordered gauge dial (fills empty->full); a distinct shape from the
  # context pie so the glyph shows fill without being mistaken for it
  "$(meter "$(gau_gauge "$WEEK_PCT")" "$WEEK_PCT" "$(fmt_duration "$WEEK_LEFT")")"
)

# git last — a long branch name trails at the end of the bar instead of shoving
# the fixed-position meters around (and it's truncated in git_segment anyway).
git_seg=$(git_segment "$WORKDIR")
[[ -n $git_seg ]] && segments+=("$git_seg")

out=""
for s in "${segments[@]}"; do
  out+=${out:+$SEP}$s
done
printf '%s\n' "$out"

# ---------- tmux window name follows /rename ----------
# `/rename <name>` in Claude lands here as .session_name; mirror it onto the tmux
# window so the tab reads the session name instead of the cwd basename. Nothing
# happens outside tmux, or in a session that was never renamed.
#
# rename-window also turns automatic-rename off for that window (tmux(1)), so the
# name sticks — the SessionEnd hook in settings.json unsets it to restore
# automatic-rename-format.
#
# ponytail: one tmux fork per statusline render, only for renamed sessions. Cache
# the last-applied name if that ever shows up in a profile.
if [[ -n ${TMUX:-} && -n $SESSION_NAME ]]; then
  tmux rename-window -t "${TMUX_PANE:-}" "$SESSION_NAME" 2>/dev/null || true
fi
