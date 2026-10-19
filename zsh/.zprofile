# https://github.com/openai/codex/issues/6960#issuecomment-3556921714
for brew_bin in /opt/homebrew/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
  [[ -x $brew_bin ]] && eval "$($brew_bin shellenv zsh)" && break
done
unset brew_bin
