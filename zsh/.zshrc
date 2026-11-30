# ---- starchip instant prompt: must stay first (see tools.zsh) ----
# Skipped where fastfetch draws its banner (Ghostty outside nvim and arcade), and with STARCHIP=0.
[[ $TERM_PROGRAM == ghostty && -z $NVIM && -z $ARCADE_PANE ]] && STARCHIP_INSTANT=0
[[ ${STARCHIP:-1} == 1 && -r ${XDG_CACHE_HOME:-$HOME/.cache}/starchip/instant.zsh ]] && source ${XDG_CACHE_HOME:-$HOME/.cache}/starchip/instant.zsh

export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
ZSH_CONFIG="$XDG_CONFIG_HOME/zsh"

# ---- Helpers used by config modules ----
run_if_exists() {
  command -v "$1" >/dev/null 2>&1 && "$@"
}

# Eval init script if command exists (avoids premature command substitution)
eval_init() {
  local cmd="$1"; shift
  command -v "$cmd" >/dev/null 2>&1 && eval "$("$cmd" "$@")"
}

# ---- Load config modules (order matters) ----
# completion must run before plugins (plugins call `compdef`, defined by compinit)
# starship/fastfetch in tools must run AFTER keys/plugins to be the last precmd hook
# functions must run before keys, which binds the ZLE widgets it defines
for f in options path completion plugins functions keys tools aliases doctor; do
  [[ -r "$ZSH_CONFIG/$f.zsh" ]] && source "$ZSH_CONFIG/$f.zsh"
done
