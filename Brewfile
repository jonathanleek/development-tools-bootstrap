# Brewfile — declarative, idempotent package list for `brew bundle`
# Target: Apple Silicon Macs (arm64), macOS 15+/26
# Re-run any time with: brew bundle
#
# NOTE: A few apps in use have no Homebrew cask and must be installed by hand:
#   Meshmixer, RevoScan5 (Revopoint), Blueprint Studio, TeamSpeak 5,
#   Reolink, Microsoft Defender,
#   UniFi Protect (direct download from ui.com, or use the web console)

# ===========================================================================
# Features and profiles
# ===========================================================================
# Everything outside a `feature "<name>" do ... end` block is core and goes on
# every Mac. A block is installed only where the Mac's profile lists that
# feature: ~/.config/dotfiles/profile names a file in ./profiles, which lists
# features one per line. A Mac with no profile file gets every feature.
# (scripts/lib.sh reads the same two files for the shell scripts.)
def list_file(path)
  File.readlines(File.expand_path(path), chomp: true)
      .map { |line| line.sub(/#.*/, "").strip }
      .reject(&:empty?)
rescue Errno::ENOENT
  []
end

@profile = list_file("~/.config/dotfiles/profile").first
@features =
  if @profile
    path = File.join(__dir__, "profiles", @profile)
    File.file?(path) or raise "No profile '#{@profile}' in #{File.dirname(path)} (named in ~/.config/dotfiles/profile)"
    list_file(path)
  end

def feature(name)
  yield if name == "core" || @features.nil? || @features.include?(name)
end

# One-off exceptions: names listed one per line in ~/.config/dotfiles/brew-skip
# (outside the repo) are left out on that Mac: a formula, cask, tap, VS Code
# extension id, or App Store app name. A cask from a tap matches by its short
# name too. `#` starts a comment.
@brew_skip = list_file("~/.config/dotfiles/brew-skip")

def skipped?(name)
  @brew_skip.include?(name) || @brew_skip.include?(name.split("/").last)
end

def tap(name, *args, **kw)    = skipped?(name) ? nil : super
def brew(name, *args, **kw)   = skipped?(name) ? nil : super
def cask(name, *args, **kw)   = skipped?(name) ? nil : super
def mas(name, *args, **kw)    = skipped?(name) ? nil : super
def vscode(name, *args, **kw) = skipped?(name) ? nil : super

# ===========================================================================
# core — every Mac
# ===========================================================================
tap "simion/tap"                                  # Termic (upstream author's tap; simion/termic is the old name)

# ---- CLI tools ----
brew "git"
brew "gh"                                         # GitHub CLI
brew "jq"                                         # JSON processor (used by the Claude statusline)
brew "mas"                                        # Mac App Store CLI
brew "bitwarden-cli"                               # `bw` — secret backup/restore, vault scripts
brew "node"
brew "go"                                         # needed for `go install` of mi6 (scripts/make-dirs.sh)
brew "uv"                                         # Python runner (inline-dependency scripts, virtualenvs)
brew "just"                                       # command runner
brew "pre-commit"                                 # git hook framework
brew "awscli"
brew "pyenv"                                      # Python version manager
brew "tfenv"                                      # Terraform version manager
brew "powerlevel10k"                               # zsh prompt theme

# ---- Fonts ----
cask "font-hack-nerd-font"                        # glyphs for powerlevel10k

# ---- Dev & terminal apps ----
cask "ghostty"                                    # terminal (GPU, native); config in dotfiles/config/ghostty
cask "sublime-text"
cask "obsidian"
cask "visual-studio-code"                         # VS Code; cask links the `code` CLI into Homebrew's bin
cask "orbstack"                                   # Docker runtime + Linux VMs (used instead of Docker Desktop)
cask "claude"                                     # Claude desktop app
# NOTE: do NOT install the claude-code cask. It puts a second `claude` at
# /opt/homebrew/bin, which wins in PATH over the self-updating native install
# at ~/.local/bin and silently pins you to an old CLI. Install it with:
#   curl -fsSL https://claude.ai/install.sh | bash
cask "simion/tap/termic"                          # Termic — run coding agents in parallel git worktrees

# ---- VS Code extensions (installed with `code --install-extension`) ----
vscode "anthropic.claude-code"                    # Claude Code in the editor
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

# ---- Communication ----
# cask "brave-origin"                             # installed outside brew on this Mac (self-updates)
cask "slack"
cask "zoom"

# ---- Passwords & 2FA (settings to apply by hand: README, "Passwords and 2FA") ----
# Bitwarden desktop is the App Store build, in the Mac App Store list below.
# Do NOT add the `bitwarden` cask: only the App Store build has Touch ID
# unlock and browser integration.
cask "ente-auth"                                  # 2FA authenticator (TOTP codes). Not Authy.
cask "yubico-authenticator"                       # manage YubiKeys (FIDO2 PIN, passkeys, OATH)

# ---- Utilities ----
cask "stats"                                      # free system monitor
cask "appcleaner"
cask "microsoft-office"                           # Word, Excel, PowerPoint, Outlook, OneNote

# ---- Mac App Store (requires being signed into the App Store) ----
# Find IDs with: mas search "<name>"
mas "Bitwarden",    id: 1352778147                # password manager; App Store build on purpose (see above)
mas "Fantastical",  id: 975937182
mas "Magnet",       id: 441258766

# ===========================================================================
# astronomer — work
# ===========================================================================
feature "astronomer" do
  brew "astro"                                    # Astronomer / Airflow CLI (pulls in podman + krunkit as deps; unused with OrbStack)
  vscode "astronomer.astronomer-vscode"           # Astronomer / Airflow
  mas "Okta Verify", id: 490179405
end

# ===========================================================================
# desk — only matters when attached to the KVM/dock at the desk
# ===========================================================================
feature "desk" do
  cask "elgato-stream-deck"                       # Stream Deck +; set up by scripts/streamdeck.sh
  cask "insta360-link-controller"                 # webcam app; the deck's camera keys send its global shortcuts
end

# ===========================================================================
# homelab
# ===========================================================================
feature "homelab" do
  brew "ansible"
  brew "openbao"                                  # `bao` CLI — homelab secrets (OpenBao)
  brew "speedtest-cli"
  brew "iperf3"
end

# ===========================================================================
# making — 3D printing, CAD, laser, flashing boards
# ===========================================================================
feature "making" do
  cask "bambu-studio"                             # Bambu Lab slicer
  cask "openscad@snapshot"                        # parametric CAD
  cask "autodesk-fusion"                          # CAD/CAM
  cask "lightburn"                                # laser control
  cask "raspberry-pi-imager"
  cask "etcher"                                   # balenaEtcher (the cask was renamed from balenaetcher)
end

# ===========================================================================
# personal
# ===========================================================================
feature "personal" do
  brew "mdbtools"                                 # read MS Access .mdb files
  brew "pigz"                                     # parallel gzip

  cask "discord"
  cask "signal"
  cask "vlc"
  cask "plex"
  cask "hovrly"                                   # menu-bar world clock

  mas "Kindle",               id: 302584613
  mas "Copilot",              id: 1447330651
  mas "iMovie",               id: 408981434
  mas "Simple Mouse Locator", id: 946676425
end
