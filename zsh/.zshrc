# ---- PATH dedupe ----
typeset -U path PATH

# ---- prezto ----
if [[ -s "${ZDOTDIR:-$HOME}/.zprezto/init.zsh" ]]; then
  source "${ZDOTDIR:-$HOME}/.zprezto/init.zsh"
fi

# ---- prompt / Pure tweaks ----
prompt_newline='%667v '
PROMPT=" $PROMPT"

# Suppress Pure's empty pre-prompt newline so the blank line above the prompt isn't eaten.
# https://github.com/sindresorhus/pure/issues/509#issuecomment-641001782
print() {
  [ 0 -eq $# -a "prompt_pure_precmd" = "${funcstack[-1]}" ] || builtin print "$@";
}

# ---- base16 palette outside Ghostty ----
# tmux styles with ANSI slots 16-21 (base16's extra neutrals), which Ghostty
# pins in ghostty/config. Other terminals (Windows Terminal under WSL) leave
# those slots at xterm's defaults, where colour20 is dark blue, so set them
# with OSC 4 from the same palette lines. Skipped inside tmux: the outer
# terminal's palette is what renders there.
if [[ $TERM_PROGRAM != ghostty && -z $TMUX && -t 1 && -r ~/.config/ghostty/config ]]; then
  for line in ${(M)${(f)"$(<~/.config/ghostty/config)"}:#palette = <16-21>=*}; do
    line=${line#palette = }   # "20=#a7adba"
    printf '\e]4;%s;rgb:%s/%s/%s\e\\' ${line%%=*} ${line:4:2} ${line:6:2} ${line:8:2}
  done
  unset line
fi

# ---- environment ----
export COLORTERM=truecolor
export EDITOR=nvim
export VISUAL=nvim
# -F: quit if one screen, -R: pass raw color, -X: don't clear screen on exit
export PAGER='less -FRX'
# man pages in nvim: base16 colours, K / Ctrl-] follow references
export MANPAGER='nvim +Man!'
export CLAUDE_CODE_NO_FLICKER=1

# ---- aliases / wrappers ----
# Attach to or create the 'main' session when invoked bare; pass through otherwise.
# -D detaches any other client first: with window-size latest, a stale smaller
# client (old tab/split) would otherwise pin windows to its size.
tmux() {
  if (( $# == 0 )); then
    command tmux new-session -A -D -s main
  else
    command tmux "$@"
  fi
}

# Resume the most recent Claude Code session for the current directory when
# invoked bare, falling back to a fresh session if none exists.
# Claude Code stores sessions under ~/.claude/projects/<pwd>/ with every
# non-alphanumeric character (/, ., space, ...) replaced by '-', which
# ${PWD//[^a-zA-Z0-9]/-} reproduces ([[:alnum:]] would also keep non-ASCII
# letters); (N) suppresses the glob error on no match.
# --continue ignores non-interactive sessions (claude -p, SDK), so only count
# files with an interactive "cli" entrypoint; /dev/null keeps grep off stdin
# when the glob is empty.
# If a claude is already running in this directory, start fresh instead:
# --continue would attach a second client to that same session.
claude() {
  (( $# )) && { command claude "$@"; return }
  local pids=$(pgrep -a -d, -x claude)
  if [[ -n $pids ]] && lsof -a -d cwd -p "$pids" -Fn 2>/dev/null | grep -qxF "n${PWD:A}"; then
    command claude
  elif grep -qs '"entrypoint":"cli"' \
      "$HOME/.claude/projects/${PWD//[^a-zA-Z0-9]/-}"/*.jsonl(N) /dev/null; then
    command claude --continue
  else
    command claude
  fi
}
[ -f "$HOME/.aliases" ] && source "$HOME/.aliases"

# ---- fzf ----
# Ctrl-R history, Ctrl-T files, Alt-C cd (Alt needs Ghostty's
# macos-option-as-alt). Sourced after prezto so its Ctrl-R binding wins.
# fd honours .gitignore; --tmux opens pickers in a tmux popup (ignored outside
# tmux); --color=16 uses the ANSI palette, like tmux's styling.
export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_DEFAULT_OPTS='--tmux 80%,60% --color=16'
(( $+commands[fzf] )) && source <(fzf --zsh)

# ---- Go ----
export GOPATH="${HOME}/Development/go"
path=("${GOPATH}/bin" $path)

# ---- Python ----
path=("${HOME}/.local/bin" $path)

# ---- Bun ----
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"
export BUN_INSTALL="$HOME/.bun"
path=("$BUN_INSTALL/bin" $path)
