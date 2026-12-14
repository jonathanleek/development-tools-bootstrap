# Brewfile — declarative, idempotent package list for `brew bundle`
# Target: Apple Silicon Mac Studio (arm64), macOS 15+/26
# Re-run any time with: brew bundle
#
# NOTE: A few apps in use have no Homebrew cask and must be installed by hand:
#   Meshmixer, RevoScan5 (Revopoint), Blueprint Studio, TeamSpeak 5,
#   Reolink, Microsoft Defender,
#   UniFi Protect (direct download from ui.com, or use the web console)

# ===========================================================================
# Per-Mac opt-outs
# ===========================================================================
# Names listed one per line in ~/.config/dotfiles/brew-skip (outside the repo)
# are left out on that Mac: a formula, cask, tap, VS Code extension id, or App
# Store app name. A cask from a tap matches by its short name too. `#` starts
# a comment. Example for a work Mac:  ollama
@brew_skip =
  begin
    File.readlines(File.expand_path("~/.config/dotfiles/brew-skip"), chomp: true)
        .map { |line| line.sub(/#.*/, "").strip }
        .reject(&:empty?)
  rescue Errno::ENOENT
    []
  end

def skipped?(name)
  @brew_skip.include?(name) || @brew_skip.include?(name.split("/").last)
end

def tap(name, *args, **kw)    = skipped?(name) ? nil : super
def brew(name, *args, **kw)   = skipped?(name) ? nil : super
def cask(name, *args, **kw)   = skipped?(name) ? nil : super
def mas(name, *args, **kw)    = skipped?(name) ? nil : super
def vscode(name, *args, **kw) = skipped?(name) ? nil : super

# ===========================================================================
# Third-party taps
# ===========================================================================
tap "simion/tap"                                  # Termic (upstream author's tap; simion/termic is the old name)

# ===========================================================================
# CLI tools (formulae)
# ===========================================================================
brew "git"
brew "gh"                                         # GitHub CLI
brew "jq"                                         # JSON processor (used by the Claude statusline)
brew "mas"                                        # Mac App Store CLI
brew "bitwarden-cli"                               # `bw` — secret backup/restore
brew "node"
brew "go"                                         # needed for `go install` of mi6 (scripts/make-dirs.sh)
brew "uv"                                         # Python runner; streamdeck/generate.py and the kiosk plugin env
brew "just"                                       # command runner
brew "pre-commit"                                 # git hook framework
brew "ansible"
brew "openbao"                                    # `bao` CLI — homelab secrets (OpenBao)
brew "astro"                                      # Astronomer / Airflow CLI (pulls in podman + krunkit as deps; unused with OrbStack)
brew "awscli"
brew "ollama"                                     # run local LLMs (CLI + server)
brew "pyenv"                                      # Python version manager
brew "tfenv"                                      # Terraform version manager
brew "powerlevel10k"                               # zsh prompt theme
brew "mdbtools"                                   # read MS Access .mdb files
brew "pigz"                                       # parallel gzip
brew "speedtest-cli"
brew "iperf3"

# ===========================================================================
# Fonts
# ===========================================================================
cask "font-hack-nerd-font"                        # glyphs for powerlevel10k

# ===========================================================================
# Dev & terminal apps
# ===========================================================================
cask "ghostty"                                    # terminal (GPU, native); config in dotfiles/config/ghostty
cask "sublime-text"
cask "obsidian"
cask "visual-studio-code"                         # VS Code; cask links the `code` CLI into Homebrew's bin
cask "orbstack"                                   # Docker runtime + Linux VMs (Docker Desktop replacement)
cask "claude"                                     # Claude desktop app
# NOTE: do NOT install the claude-code cask. It puts a second `claude` at
# /opt/homebrew/bin, which wins in PATH over the self-updating native install
# at ~/.local/bin and silently pins you to an old CLI. Install it with:
#   curl -fsSL https://claude.ai/install.sh | bash
cask "simion/tap/termic"                          # Termic — run coding agents in parallel git worktrees
cask "lm-studio"                                  # LM Studio — run local LLMs

# ===========================================================================
# VS Code extensions (installed with `code --install-extension`)
# ===========================================================================
vscode "anthropic.claude-code"                    # Claude Code in the editor
vscode "astronomer.astronomer-vscode"             # Astronomer / Airflow
vscode "ms-python.python"                         # interpreter selection, tests, environments
vscode "ms-python.vscode-pylance"                 # type checking + completion (Python dependency)
vscode "ms-python.debugpy"                        # debugger (Python dependency)
vscode "ms-python.vscode-python-envs"             # environment manager (Python dependency)
vscode "charliermarsh.ruff"                       # lint + format
vscode "mtxr.sqltools"                            # SQL client; needs a driver extension per database
vscode "mtxr.sqltools-driver-pg"                  # SQLTools driver: PostgreSQL
vscode "mtxr.sqltools-driver-sqlite"              # SQLTools driver: SQLite
vscode "timonwong.shellcheck"                     # shell script linting (bundles the shellcheck binary)
vscode "foxundermoon.shell-format"                # shell script formatting
vscode "redhat.vscode-yaml"                       # YAML schemas + validation
vscode "tamasfe.even-better-toml"                 # TOML syntax + validation
vscode "github.vscode-pull-request-github"        # review and check out PRs
vscode "ms-azuretools.vscode-containers"          # containers, images, logs (works with OrbStack)
vscode "skttl.vsc-project-lobby"                  # project picker over ~/Documents/git (configured in dotfiles/vscode/settings.json)

# ===========================================================================
# Browsers & communication
# ===========================================================================
# cask "brave-origin"                             # installed outside brew on this Mac (self-updates)
cask "slack"
cask "discord"
cask "signal"
cask "zoom"

# ===========================================================================
# Utilities
# ===========================================================================
# cask "bitwarden"                                # password manager (also TOTP) — installed outside brew on this Mac (self-updates)
cask "ente-auth"                                  # 2FA authenticator
cask "stats"                                      # free system monitor
cask "appcleaner"

# ===========================================================================
# Microsoft
# ===========================================================================
cask "microsoft-office"                           # Word, Excel, PowerPoint, Outlook, OneNote

# ===========================================================================
# Media
# ===========================================================================
cask "vlc"
cask "plex"

# ===========================================================================
# 3D printing / making
# ===========================================================================
cask "bambu-studio"                               # Bambu Lab slicer
cask "openscad@snapshot"                          # parametric CAD
cask "autodesk-fusion"                             # CAD/CAM
cask "lightburn"                                  # laser control
cask "raspberry-pi-imager"
cask "balenaetcher"

# ===========================================================================
# Desk hardware
# ===========================================================================
cask "elgato-stream-deck"                         # Stream Deck +; profile generated by scripts/streamdeck.sh
cask "insta360-link-controller"                   # webcam app; the deck's camera keys send its global shortcuts

# Personal / misc
# ===========================================================================
cask "hovrly"                                     # menu-bar world clock
cask "amazon-workspaces"                          # remote desktop

# ===========================================================================
# Mac App Store — essentials (requires being signed into the App Store)
# Find IDs with: mas search "<name>"
# ===========================================================================
mas "Fantastical",  id: 975937182
mas "Magnet",       id: 441258766
mas "Okta Verify",  id: 490179405

# ---- Mac App Store — optional / personal ----
mas "Kindle",               id: 302584613
mas "Copilot",              id: 1447330651
mas "iMovie",               id: 408981434
mas "Simple Mouse Locator", id: 946676425
