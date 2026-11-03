# Core install list — every machine gets these, work or personal.
# Applied by `brew bundle` from bootstrap.sh.
# Re-run any time: `brew bundle --file=~/Development/dotfiles/Brewfile`
#
# Optional media/games/creative apps live in Brewfile.personal; bootstrap.sh
# asks once whether to include them and records the answer in .machine.
#
# `mas` entries require the App Store to be signed in first — `brew bundle`
# cannot sign in for you.
#
# Linux (WSL 2) runs Homebrew too, for current releases that apt doesn't ship
# (Ubuntu 24.04 has tmux 3.4; .tmux.conf needs 3.7). Entries that only exist
# on macOS sit inside `if OS.mac?` blocks.

# Adopt apps already present at the install destination instead of erroring.
# Adoption needs the on-disk version to match the cask exactly; where it
# does not, the entry still fails and `brew bundle` reports it.
cask_args adopt: true

# ---- Shell & dotfile plumbing ----
brew "stow"    # symlink manager — deploys dotfiles packages into $HOME
brew "zsh"     # Homebrew zsh for a current release independent of macOS
brew "tmux"    # terminal multiplexer
brew "git"     # .gitconfig needs >= 2.38 (rebase.updateRefs, zdiff3); macOS ships Xcode's git
brew "fzf"     # zsh Ctrl-R/Ctrl-T/Alt-C pickers (zsh/.zshrc)

# ---- Editor & search ----
brew "neovim"          # editor (configured via nvim/ package)
brew "ripgrep"         # kickstart.nvim live-grep
brew "fd"              # kickstart.nvim file finder
brew "tree-sitter-cli" # nvim treesitter parser builds
brew "tree"            # directory listing

# ---- Dev tooling ----
brew "gh"              # GitHub CLI — auth, PRs, issues
# Homebrew won't load third-party tap formulae until trusted; trust only bun.
tap "oven-sh/bun", trusted: { formulae: ["bun"] }
brew "oven-sh/bun/bun"  # JS runtime for ig-hush
brew "node"             # Node 26 LTS; Claude Code plugin hooks, julianmontez.com, cf
brew "go"              # also needed for nvim's gopls (Mason installs it via `go install`)
brew "python@3.14"
brew "uv"               # Python package/project manager
brew "shellcheck"      # lints this repo's scripts (also run in CI)
brew "xcodegen" if OS.mac?  # generate .xcodeproj from a spec
brew "helm"
brew "k9s"
brew "kubernetes-cli"

# ---- Casks that also install on Linux ----
brew "unzip" if OS.linux?  # Linux casks (e.g. 1password-cli) ship as zips; stock Ubuntu lacks unzip
cask "claude-code@latest"
cask "1password-cli"      # `op`

if OS.mac?
# ---- macOS setup helpers ----
brew "dockutil"          # CLI for managing Dock icons (used by macos/defaults.sh)
brew "mas"               # Mac App Store CLI (used by the mas entries below)

# ---- GUI apps ----
cask "ghostty"            # GPU-accelerated terminal emulator
cask "font-meslo-lg-nerd-font"  # Ghostty's configured font — falls back silently if absent
cask "claude"             # Claude desktop app
cask "google-chrome"
cask "orbstack"           # Docker engine, Linux VMs, and a local Kubernetes cluster
cask "1password"
cask "rectangle"          # keyboard-driven window manager
cask "clipy"              # clipboard manager with history
cask "thaw"               # menu bar manager — succeeded Ice
cask "keyboardcleantool"  # blocks input for keyboard cleaning
cask "hhkb"               # Happy Hacking Keyboard configurator
cask "logi-options+"      # Logitech input device config
cask "mullvad-vpn"        # privacy VPN
cask "pearcleaner"        # app uninstaller
cask "onyx"               # macOS maintenance and cleanup utility
cask "grandperspective"   # disk usage visualiser
cask "xcodes-app"         # Xcode version manager
cask "zoom"

# ---- Mac App Store ----
mas "Amphetamine",               id: 937984704   # prevent sleep / screen saver
mas "Balance Lock",              id: 1019371109  # keep audio balance centred
mas "Little Snitch Mini",        id: 1629008763  # outbound connection monitor
mas "Pages",                     id: 361309726

# Safari extensions
mas "1Password for Safari",      id: 1569813296
mas "Wipr",                      id: 1662217862
mas "uBlock Origin Lite",        id: 6745342698
mas "Dark Reader for Safari",    id: 1438243180
mas "UnTrap",                    id: 1637438059
mas "SponsorBlock",              id: 1573461917
mas "Control Panel for Twitter", id: 1668516167
mas "Userscripts-Mac-App",       id: 1463298887
end
