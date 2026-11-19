# Standalone ports of the oh-my-zsh functions worth having, rewritten for this
# setup (macOS, pbcopy, zsh globbing) so nothing here depends on omz's lib/.
# Sourced after plugins.zsh and before keys.zsh — the ZLE widgets defined at the
# bottom are registered and bound in keys.zsh, which owns all key bindings.

# ===== GIT =====
# Required by the omz git plugin's ggl/ggp/ggpull/ggpush, which call it but
# don't ship it — upstream keeps it in lib/git.zsh, which we deliberately don't
# load. Prints the current branch, or the short SHA when HEAD is detached.
# GIT_OPTIONAL_LOCKS=0 keeps the call from touching the index lock.
git_current_branch() {
  local ref ret
  ref=$(GIT_OPTIONAL_LOCKS=0 command git symbolic-ref --quiet HEAD 2>/dev/null)
  ret=$?
  if (( ret )); then
    (( ret == 128 )) && return   # not a git repo
    ref=$(GIT_OPTIONAL_LOCKS=0 command git rev-parse --short HEAD 2>/dev/null) || return
  fi
  print -r -- "${ref#refs/heads/}"
}

# ===== DIRECTORIES =====
# take — mkdir -p every argument, then cd into the last one.
take() {
  mkdir -p -- "$@" && cd -- "${@[-1]}"
}

# ===== ARCHIVES =====
# extract / x — unpack any archive into ./<name>/ instead of the current
# directory, so a tarbomb can't scatter files over $PWD. A pre-existing
# destination is never overwritten; the extract goes to <name>-2, <name>-3, ...
extract() {
  (( $# )) || { print -u2 'usage: extract <archive>...'; return 1 }

  local archive full name dest out ret
  local -i n failed=0
  for archive in "$@"; do
    if [[ ! -f $archive ]]; then
      print -u2 "extract: '$archive' is not a file"
      failed=1
      continue
    fi

    full=${archive:A}

    # Single-file compressors hold no directory structure, so they decompress
    # straight into $PWD — a wrapper directory would only nest one lone file.
    case ${archive:l} in
      *.tar.gz|*.tgz|*.tar.bz2|*.tbz|*.tbz2|*.tar.xz|*.txz|*.tar.zst|*.tzst) ;;
      *.gz|*.bz2|*.xz|*.zst|*.Z)
        out=${${archive:t}%.*}
        if [[ -e $out ]]; then
          print -u2 "extract: '$out' already exists"
          failed=1
          continue
        fi
        case ${archive:l} in
          *.gz)  gunzip -c "$full" > "$out" ;;
          *.bz2) bunzip2 -c "$full" > "$out" ;;
          *.xz)  unxz -c "$full" > "$out" ;;
          *.zst) unzstd -c "$full" > "$out" ;;
          *.Z)   uncompress -c "$full" > "$out" ;;
        esac
        if (( $? )); then
          rm -f -- "$out"
          print -u2 "extract: failed to decompress '$archive'"
          failed=1
        else
          print -r -- "extract: '$archive' -> $out"
        fi
        continue
        ;;
    esac

    # foo.tar.gz -> foo | foo.tgz -> foo | foo.zip -> foo | v1.2.zip -> v1.2
    name=${${${archive:t}%.*}%.tar}
    dest=$name n=1
    while [[ -e $dest ]]; do dest="$name-$(( ++n ))"; done
    mkdir -p -- "$dest" || return 1

    (
      cd -- "$dest" || exit 1
      case ${archive:l} in
        *.tar)                    tar -xf "$full" ;;
        *.tar.gz|*.tgz)           tar -xzf "$full" ;;
        *.tar.bz2|*.tbz|*.tbz2)   tar -xjf "$full" ;;
        *.tar.xz|*.txz)           tar -xJf "$full" ;;
        *.tar.zst|*.tzst)         tar --zstd -xf "$full" ;;
        *.zip|*.jar|*.war|*.whl|*.xpi|*.apk)
                                  unzip -q "$full" ;;
        *.7z)                     7z x "$full" ;;
        *.rar)                    unrar x "$full" ;;
        *) print -u2 "extract: don't know how to unpack '$archive'"; exit 2 ;;
      esac
    )
    ret=$?

    if (( ret )); then
      rmdir -- "$dest" 2>/dev/null                 # only succeeds if nothing was written
      (( ret != 2 )) &&                            # 2 = unknown format, already reported
        print -u2 "extract: failed to unpack '$archive'"
      failed=1
      continue
    fi
    print -r -- "extract: '$archive' -> $dest/"
  done

  return $failed
}
alias x=extract

# ===== CLIPBOARD =====
# copypath — copy the absolute path of a file/dir (default: the current dir).
copypath() {
  local target=${1:-.}
  [[ -e $target ]] || { print -u2 "copypath: '$target' does not exist"; return 1 }
  print -rn -- "${target:A}" | pbcopy
  print -r -- "copypath: ${target:A}"
}

# copyfile — copy a file's *contents* to the clipboard.
copyfile() {
  [[ -f $1 ]] || { print -u2 "copyfile: '${1:-}' is not a file"; return 1 }
  pbcopy < "$1" && print -r -- "copyfile: copied contents of $1"
}

# ===== HISTORY =====
# zsh_stats — the 25 commands you run most, with share of total.
zsh_stats() {
  # `fc` reads this shell's in-memory history, which is empty in a shell started
  # with `zsh -c` — report that rather than leaking a raw fc error.
  fc -l 1 >/dev/null 2>&1 || { print -u2 'zsh_stats: no history in this shell'; return 1 }
  fc -l 1 \
    | awk '{ CMD[$2]++; count++ } END { for (a in CMD) printf "%d %.2f%% %s\n", CMD[a], CMD[a]*100/count, a }' \
    | sort -nr | head -25 | column -t | nl
}

# ===== ZLE WIDGETS (registered and bound in keys.zsh) =====
# copybuffer — put the command line you're typing on the clipboard.
copybuffer() {
  if (( $+commands[pbcopy] )); then
    print -rn -- "$BUFFER" | pbcopy
  else
    zle -M 'copybuffer: pbcopy not found'
  fi
}

# sudo-command-line — toggle a `sudo` prefix on the current line. On an empty
# line it pulls in the previous command first, so Esc Esc re-runs it with sudo.
sudo-command-line() {
  [[ -z $BUFFER ]] && LBUFFER="$(fc -ln -1)"
  if [[ $BUFFER == 'sudo '* ]]; then
    BUFFER=${BUFFER#sudo }
    (( CURSOR -= 5 ))
  else
    BUFFER="sudo $BUFFER"
    (( CURSOR += 5 ))
  fi
  (( CURSOR < 0 )) && CURSOR=0
}

# cme — Claude Code on a second account; `claude` keeps the main one. A separate config dir gives a separate login (its own Keychain entry
# and .claude.json), while the setup is shared: each entry below is a symlink
# into ~/.claude, so agents, skills, settings, memory and history are the same.
# Login, org policy, caches and runtime state stay per account.
cme() {
  local main="$HOME/.claude" dir="$HOME/.claude-personal" name
  mkdir -p "$dir"
  for name in CLAUDE.md settings.json settings.local.json rules agents \
              agent-memory agents-memory commands skills hooks scripts plugins \
              output-styles themes reference plans projects history.jsonl \
              statusline.sh ak-engineer-statusline.cjs; do
    [[ -e "$main/$name" && ! -e "$dir/$name" && ! -L "$dir/$name" ]] &&
      ln -s "$main/$name" "$dir/$name"
  done
  # Claude Code names the Keychain item "Claude Code-credentials-<first 8 hex of
  # sha256(dir)>" when the config dir is not the default; pinning the
  # secure-storage dir too means a stray inherited value cannot point the
  # personal login at the work account's item.
  CLAUDE_CONFIG_DIR="$dir" CLAUDE_SECURESTORAGE_CONFIG_DIR="$dir" \
    command claude "$@"
}
