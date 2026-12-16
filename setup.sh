#!/bin/zsh
# Development environment bootstrap
# Target: brand-new Apple Silicon Mac (arm64), macOS 15+/26
# Jonathan Leek
#
# Idempotent: safe to re-run. Package list lives in ./Brewfile,
# helper scripts in ./scripts.
#
# Not every Mac gets everything. The optional pieces are grouped into features
# (astronomer, desk, homelab, making, personal); a profile in ./profiles lists
# the features for one kind of Mac, and ~/.config/dotfiles/profile names this
# Mac's profile. Step 0 asks on the first run.
#
# Shell dotfiles (.zshrc, .zprofile, .p10k.zsh, ...) live in ./dotfiles and are
# symlinked into $HOME from the permanent clone at
# ~/Documents/git/core/development-tools-bootstrap (step 5).

set -euo pipefail

SCRIPT_DIR="${0:A:h}"

log() { print -P "%F{cyan}==>%f $*"; }

# ---------------------------------------------------------------------------
# 0. Which profile is this Mac? (decides the optional features below)
# ---------------------------------------------------------------------------
PROFILE_FILE="$HOME/.config/dotfiles/profile"
if [[ ! -s "$PROFILE_FILE" && -t 0 ]]; then
  profiles=("$SCRIPT_DIR"/profiles/*(N.:t))
  profiles=(${profiles:#README.md})
  print "This Mac has no profile yet. Profiles: ${(j:, :)profiles}"
  choice=""
  vared -p "Profile for this Mac (empty = every feature): " choice
  if [[ -n "$choice" ]]; then
    [[ -r "$SCRIPT_DIR/profiles/$choice" ]] || { print "No profile '$choice' in $SCRIPT_DIR/profiles" >&2; exit 1; }
    mkdir -p "${PROFILE_FILE:h}"
    print -r -- "$choice" > "$PROFILE_FILE"
  fi
fi
source "$SCRIPT_DIR/scripts/lib.sh"
if (( FEATURES_ALL )); then
  log "No profile set: installing every feature"
else
  log "Profile $(profile_name): core ${FEATURES[*]}"
fi

# ---------------------------------------------------------------------------
# 1. Xcode Command Line Tools (blocking — homebrew needs these)
# ---------------------------------------------------------------------------
if ! xcode-select -p >/dev/null 2>&1; then
  log "Installing Xcode Command Line Tools (a GUI dialog will appear)..."
  xcode-select --install || true
  log "Waiting for Xcode Command Line Tools to finish installing..."
  until xcode-select -p >/dev/null 2>&1; do
    sleep 15
  done
else
  log "Xcode Command Line Tools already installed"
fi

# ---------------------------------------------------------------------------
# 2. Rosetta 2 (some casks are still x86-only)
# ---------------------------------------------------------------------------
if [[ "$(uname -m)" == "arm64" ]] && ! /usr/bin/pgrep -q oahd; then
  log "Installing Rosetta 2..."
  softwareupdate --install-rosetta --agree-to-license || true
fi

# ---------------------------------------------------------------------------
# 3. Homebrew
# ---------------------------------------------------------------------------
if ! command -v brew >/dev/null 2>&1; then
  log "Installing Homebrew..."
  NONINTERACTIVE=1 /bin/bash -c \
    "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

# Load brew into the current shell (Apple Silicon lives in /opt/homebrew)
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

log "Updating Homebrew..."
brew update
brew upgrade

# ---------------------------------------------------------------------------
# 4. Install the Brewfile entries for this Mac's features (idempotent)
# ---------------------------------------------------------------------------
log "Installing packages from Brewfile..."
brew bundle --file "$SCRIPT_DIR/Brewfile" || \
  log "Some Brewfile items failed (App Store items need you signed into the App Store first) — continuing"

brew cleanup

# ---------------------------------------------------------------------------
# 5. Oh My Zsh + dotfiles (.zshrc, .zprofile, powerlevel10k prompt, ...)
# ---------------------------------------------------------------------------
if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
  log "Installing Oh My Zsh..."
  RUNZSH=no KEEP_ZSHRC=yes sh -c \
    "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi

# The dotfiles are symlinks into the permanent clone, so make sure it exists
# (this script may be running from a downloaded copy). The repo is public, so
# HTTPS works before any GitHub auth is set up.
BOOTSTRAP="$HOME/Documents/git/core/development-tools-bootstrap"
if [[ ! -d "$BOOTSTRAP/.git" ]]; then
  log "Cloning development-tools-bootstrap to $BOOTSTRAP..."
  mkdir -p "${BOOTSTRAP:h}"
  git clone https://github.com/jonathanleek/development-tools-bootstrap.git "$BOOTSTRAP"
fi
log "Linking dotfiles..."
"$BOOTSTRAP/scripts/dotfiles.sh"

# ---------------------------------------------------------------------------
# 6. Python via pyenv (latest stable release)
# ---------------------------------------------------------------------------
# (.zshrc from ./dotfiles sets this up for later shells; this is for this run)
export PYENV_ROOT="$HOME/.pyenv"
export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init -)"

PY_LATEST="$(pyenv install --list | grep -E '^[[:space:]]*3\.[0-9]+\.[0-9]+$' | tail -1 | tr -d '[:space:]')"
if [[ -n "$PY_LATEST" ]]; then
  log "Installing Python $PY_LATEST via pyenv..."
  pyenv install -s "$PY_LATEST"
  pyenv global "$PY_LATEST"
  pyenv rehash
  python -m pip install --upgrade pip
fi

# ---------------------------------------------------------------------------
# 7. Terraform via tfenv (latest stable)
# ---------------------------------------------------------------------------
log "Installing latest Terraform via tfenv..."
tfenv install latest
tfenv use latest

# ---------------------------------------------------------------------------
# 8. Create directory structure
# ---------------------------------------------------------------------------
log "Creating directory structure..."
"$SCRIPT_DIR/scripts/make-dirs.sh"
# (~/go/bin, where mi6 lands, is on PATH for later shells via dotfiles/zprofile)

# ---------------------------------------------------------------------------
# 9. macOS system defaults
# ---------------------------------------------------------------------------
log "Applying macOS defaults..."
"$SCRIPT_DIR/scripts/macos.sh"

# ---------------------------------------------------------------------------
# 10. Restore secrets from Bitwarden (SSH keys, gh token, homelab secrets)
#     Runs before key/vault steps so restored GitHub auth is available.
# ---------------------------------------------------------------------------
log "Restoring secrets from Bitwarden..."
"$SCRIPT_DIR/scripts/restore-secrets-from-bw.sh" || \
  log "Secret restore skipped — run scripts/restore-secrets-from-bw.sh later"

# ---------------------------------------------------------------------------
# 11. SSH key + GitHub (reuses a restored key if present; else generates one)
# ---------------------------------------------------------------------------
log "Bootstrapping SSH key..."
"$SCRIPT_DIR/scripts/bootstrap-keys.sh" || \
  log "Key bootstrap skipped/failed — run scripts/bootstrap-keys.sh later"

# ---------------------------------------------------------------------------
# 12. Clone Obsidian/data vaults (needs GitHub auth from steps 10-11)
# ---------------------------------------------------------------------------
log "Setting up vaults..."
"$SCRIPT_DIR/scripts/vaults.sh" || \
  log "Vault setup incomplete (GitHub auth?) — run scripts/vaults.sh later"

# ---------------------------------------------------------------------------
# 13. Reproduce the Claude Code environment (plugins, config)
# ---------------------------------------------------------------------------
# Install the CLI with the native installer (NOT the Homebrew cask — a second
# `claude` in /opt/homebrew/bin wins PATH precedence and pins you to a stale
# version). The installer lands in ~/.local/bin and self-updates.
if [[ ! -x "$HOME/.local/bin/claude" ]]; then
  log "Installing Claude Code (native installer)..."
  curl -fsSL https://claude.ai/install.sh | bash || log "Claude Code install failed — run it manually later"
fi
# ~/.local/bin is on PATH for later login shells via dotfiles/zprofile (GUI
# apps that spawn agents, e.g. Termic, read .zprofile but never .zshrc).
export PATH="$HOME/.local/bin:$PATH"

log "Setting up Claude Code environment..."
"$SCRIPT_DIR/scripts/claude-env.sh" || \
  log "Claude env setup incomplete — run scripts/claude-env.sh later"

# ---------------------------------------------------------------------------
# 14. Desk hardware: Stream Deck + (plugins, generated layout, Link Controller
#     login item). Only on a Mac whose profile has the desk feature.
# ---------------------------------------------------------------------------
if enabled desk; then
  log "Setting up the Stream Deck..."
  "$SCRIPT_DIR/scripts/streamdeck.sh" || \
    log "Stream Deck setup incomplete — run scripts/streamdeck.sh later"
fi

# ---------------------------------------------------------------------------
# Done
# ---------------------------------------------------------------------------
log "Setup complete."
print -P "%F{yellow}Next steps:%f"
print "  - Open a NEW terminal window (so brew/pyenv/prompt load)."
print "  - Add any API keys (not in Bitwarden: the Anthropic key, WireGuard)."
print "  - Sign into the App Store, then re-run: brew bundle   (Bitwarden / Fantastical / Magnet / etc.)"
print "  - Bitwarden, Ente Auth and AutoFill settings: follow README, \"Passwords and 2FA\"."
if enabled desk; then
  print "  - Stream Deck: install the Zoom plugin from Marketplace, save camera presets and"
  print "    assign the Link Controller shortcuts (README, Stream Deck section)."
fi
print "  - Manual installs (no cask): MakeMKV (cask disabled), Meshmixer, RevoScan5,"
print "    Blueprint Studio, TeamSpeak 5, Reolink, Microsoft Defender, UniFi Protect."
