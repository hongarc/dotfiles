# ===== KEY BINDINGS =====
# History substring search (zsh-users/zsh-history-substring-search plugin)
bindkey '^[[A' history-substring-search-up      # Up arrow
bindkey '^[[B' history-substring-search-down    # Down arrow

# Colemak vi-mode: e/n for up/down
bindkey -M vicmd 'e' history-substring-search-up
bindkey -M vicmd 'n' history-substring-search-down

# Alt+E / Alt+N — Colemak-mapped up/down through history
bindkey '^[e' up-line-or-search
bindkey '^[n' down-line-or-search

# Alt+I — accept autosuggestion (Colemak position for "right")
bindkey '^[i' autosuggest-accept

# ===== WIDGETS FROM functions.zsh =====
# Ctrl-O — copy the command line being typed to the clipboard
zle -N copybuffer
bindkey -M emacs '^O' copybuffer
bindkey -M viins '^O' copybuffer
bindkey -M vicmd '^O' copybuffer

# Esc Esc — toggle a `sudo` prefix on the current line (empty line reuses the
# previous command). Safe alongside the Alt+E/N/I bindings above: those are
# Esc followed by a letter, this is Esc followed by Esc.
zle -N sudo-command-line
bindkey -M emacs '\e\e' sudo-command-line
bindkey -M viins '\e\e' sudo-command-line
bindkey -M vicmd '\e\e' sudo-command-line

# ===== HISTORY-SUBSTRING-SEARCH OPTIONS =====
HISTORY_SUBSTRING_SEARCH_ENSURE_UNIQUE=1
HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_FOUND=''
HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_NOT_FOUND=''
HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_TIMEOUT=0
HISTORY_SUBSTRING_SEARCH_PREFIXED='^'
