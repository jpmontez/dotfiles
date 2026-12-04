#!/usr/bin/env bash
# Definitions shared by bootstrap.sh and doctor.sh — what this repo manages.
# Source this file; it defines things and runs nothing.
#
# Kept here so the two scripts can never disagree about the package set or
# where the machine tier is recorded.
#
# Every variable here is consumed by the sourcing script, which shellcheck
# can't see from this file — hence the file-wide SC2034 exemption.
# shellcheck disable=SC2034

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACHINE_FILE="$DOTFILES_DIR/.machine"

# Stow packages carrying no special options.
STOW_PACKAGES=(zsh git tmux ghostty nvim claude rex)

# ssh is stowed on its own: --no-folding keeps ~/.ssh a real directory holding a
# symlinked config. Folded, ~/.ssh would itself be a symlink into this repo, and
# every key or known_hosts file written there would land in the working tree.
SSH_STOW_OPTS=(--no-folding)

# Homebrew is used on both platforms; only its install prefix differs.
if [[ "$(uname)" == "Darwin" ]]; then
  PLATFORM="macos"
  BREW_BIN=/opt/homebrew/bin/brew
else
  PLATFORM="linux"
  BREW_BIN=/home/linuxbrew/.linuxbrew/bin/brew
fi
