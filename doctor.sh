#!/usr/bin/env bash
# Report drift between this repo and the live machine. Read-only — makes no
# changes. Exits 1 if anything has drifted.
#
#   ./doctor.sh

set -uo pipefail  # deliberately no -e: every check runs even if one fails

# shellcheck source=lib.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

drift=0
section() { echo ""; echo "== $1"; }
ok()   { echo "  ✓ $*"; }
bad()  { drift=1; echo "  ✗ $*"; }
hint() { echo "      → $*"; }
# detail — indent a captured block of command output under its ✗ line.
detail() { grep . | sed 's/^/      /'; }

# Tier comes from the file, never from an inherited PERSONAL in the environment.
PERSONAL=no
# shellcheck source=/dev/null
[[ -f "$MACHINE_FILE" ]] && source "$MACHINE_FILE"
PERSONAL="${PERSONAL:-no}"

tier="core only"
[[ "$PERSONAL" == yes ]] && tier="core + personal"

# ---------------------------------------------------------------------------
section "Packages (tier: $tier)"
# ---------------------------------------------------------------------------
# A non-login shell may not have run .zprofile's `brew shellenv`.
if ! command -v brew &>/dev/null && [[ -x "$BREW_BIN" ]]; then
  eval "$("$BREW_BIN" shellenv)"
fi

if ! command -v brew &>/dev/null; then
  bad "Homebrew not installed"
  hint "./bootstrap.sh"
else
  BREWFILES=("$DOTFILES_DIR/Brewfile")
  [[ "$PERSONAL" == yes ]] && BREWFILES+=("$DOTFILES_DIR/Brewfile.personal")

  for bf in "${BREWFILES[@]}"; do
    missing="$(brew bundle check --file="$bf" --verbose 2>&1 | grep '^→' || true)"
    if [[ -n "$missing" ]]; then
      bad "${bf##*/}: missing entries"
      detail <<<"$missing"
      hint "brew bundle install --file=$bf"
    else
      ok "${bf##*/}: all entries installed"
    fi
  done

  # `brew bundle` accepts a single --file, so feed it the in-scope Brewfiles
  # concatenated to check the reverse direction. cleanup without --force only
  # lists; it removes nothing.
  #
  # Keep only the "Would uninstall …" sections; the trailing `brew cleanup`
  # section is about stale download caches, not package drift.
  extras="$(brew bundle cleanup --file=<(cat "${BREWFILES[@]}") 2>/dev/null |
    awk '/^Would uninstall/ {f=1; print; next} /^Would `brew cleanup`/ {f=0} f && NF' || true)"
  if [[ -n "$extras" ]]; then
    bad "installed but not listed in any in-scope Brewfile"
    detail <<<"$extras"
    hint "add them to Brewfile / Brewfile.personal, or uninstall them"
  else
    ok "no unlisted packages"
  fi
fi

# ---------------------------------------------------------------------------
section "Stow links"
# ---------------------------------------------------------------------------
if ! command -v stow &>/dev/null; then
  bad "stow not installed"
else
  # ~/.ssh must be a real directory. As a folded symlink into the repo, any
  # key or known_hosts written there lands in the git working tree.
  # Tildes below are display text, not paths.
  # shellcheck disable=SC2088
  if [[ -L "$HOME/.ssh" ]]; then
    bad "~/.ssh is a symlink into the repo (stow folded it)"
    hint "./bootstrap.sh  — unfolds it and restows with --no-folding"
  else
    ok "~/.ssh is a real directory"
    # GNU stat first (Linux); BSD stat (macOS) rejects -c and falls through.
    perms="$(stat -c '%a' "$HOME/.ssh" 2>/dev/null || stat -f '%Lp' "$HOME/.ssh" 2>/dev/null || echo "?")"
    if [[ "$perms" == "700" ]]; then
      ok "~/.ssh permissions are 700"
    else
      bad "~/.ssh permissions are $perms, want 700"
      hint "chmod 700 ~/.ssh"
    fi
  fi

  for pkg in "${STOW_PACKAGES[@]}" ssh; do
    args=(--dir="$DOTFILES_DIR" --no --restow --target="$HOME" "$pkg")
    [[ "$pkg" == ssh ]] && args+=("${SSH_STOW_OPTS[@]}")
    # stow always emits a simulation-mode banner under --no; drop it so only
    # real conflicts and pending link changes remain.
    out="$(stow "${args[@]}" 2>&1 | grep -v '^WARNING: in simulation mode' || true)"
    if [[ -z "$out" ]]; then
      ok "$pkg"
    else
      bad "$pkg is not fully stowed"
      detail <<<"$out"
      hint "./bootstrap.sh, or stow --adopt --target=\"\$HOME\" $pkg"
    fi
  done
fi

# ---------------------------------------------------------------------------
section "macOS defaults"
# ---------------------------------------------------------------------------
if [[ "$PLATFORM" != "macos" ]]; then
  ok "skipped (not macOS)"
else
  # Capture first: defaults.sh --check exits 1 on drift, and under pipefail a
  # `... | grep` test would read that as "no drift found".
  defaults_out="$(bash "$DOTFILES_DIR/macos/defaults.sh" --check 2>&1 | grep '✗' || true)"
  if [[ -n "$defaults_out" ]]; then
    drift=1
    while IFS= read -r line; do echo "  ${line#"${line%%[![:space:]]*}"}"; done <<<"$defaults_out"
    hint "bash macos/defaults.sh"
  else
    ok "all settings match"
  fi
fi

# ---------------------------------------------------------------------------
section "Repo"
# ---------------------------------------------------------------------------
sub_status="$(cd "$DOTFILES_DIR" && git submodule status 2>/dev/null)"
if grep -qE '^[+-]' <<<"$sub_status"; then
  bad "submodules out of sync"
  grep -E '^[+-]' <<<"$sub_status" | detail
  hint "git submodule update --init --recursive"
else
  ok "submodules at recorded commits"
fi

if [[ -n "$(cd "$DOTFILES_DIR" && git status --porcelain 2>/dev/null)" ]]; then
  bad "working tree is dirty"
  hint "git -C $DOTFILES_DIR status"
else
  ok "working tree clean"
fi

# ---------------------------------------------------------------------------
section "Environment"
# ---------------------------------------------------------------------------
zsh_path="$(command -v zsh || true)"
if [[ "$SHELL" == "$zsh_path" ]]; then
  ok "default shell is $SHELL"
else
  bad "default shell is $SHELL, want $zsh_path"
  hint "chsh -s $zsh_path"
fi

# Claude Code comes from the Brewfile cask. A second copy elsewhere on PATH
# (e.g. the native installer's ~/.local/bin/claude, which .zshrc puts first)
# shadows it, so `brew upgrade` never reaches the binary you actually run.
# No mapfile: macOS ships bash 3.2.
claude_bins=()
while IFS= read -r bin; do claude_bins+=("$bin"); done < <(type -ap claude)
if (( ${#claude_bins[@]} > 1 )); then
  bad "multiple claude binaries on PATH; the first one wins"
  printf '%s\n' "${claude_bins[@]}" | detail
  hint "keep the Homebrew one; remove the others (native install: rm ~/.local/bin/claude; rm -rf ~/.local/share/claude)"
fi

if [[ "$PLATFORM" == "macos" ]]; then
  if xcode-select -p &>/dev/null; then
    ok "Xcode Command Line Tools at $(xcode-select -p)"
  else
    bad "Xcode Command Line Tools not installed"
    hint "xcode-select --install"
  fi

  if fdesetup status 2>/dev/null | grep -q "FileVault is On"; then
    ok "FileVault is on"
  else
    bad "FileVault is off"
    hint "System Settings → Privacy & Security → FileVault"
  fi
fi

# ---------------------------------------------------------------------------
echo ""
if (( drift )); then
  echo "✗ Drift detected — see above."
  exit 1
fi
echo "✓ Machine matches the repo."
