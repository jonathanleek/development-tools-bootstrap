#!/bin/zsh
# Symlink the dotfiles in ./dotfiles into $HOME. Re-runnable.
#
# Links point into this checkout, so edits to ~/.zshrc etc. are edits to the
# repo — commit them here. Links are only made from the permanent clone
# (CANONICAL below), never from a downloaded copy that may be deleted.
# Anything already at a target that is not our link is moved aside to
# <target>.bak-<timestamp> first, never deleted.
set -euo pipefail

source "${0:A:h}/lib.sh"

REPO="${0:A:h:h}"
CANONICAL="$HOME/Documents/git/core/development-tools-bootstrap"
OLD_CANONICAL="$HOME/Documents/git/personal/development-tools-bootstrap"

if [[ "$REPO" != "$CANONICAL" ]]; then
  print "dotfiles.sh: run this from the permanent clone, $CANONICAL" >&2
  print "  (this copy is at $REPO; links into it would break if it moves)" >&2
  if [[ "$REPO" == "$OLD_CANONICAL" ]]; then
    print "  The clone used to live here. Move it, then run this again:" >&2
    print "    mkdir -p ${CANONICAL:h} && mv $OLD_CANONICAL $CANONICAL" >&2
  fi
  exit 1
fi

# "feature | file in dotfiles/ | target relative to \$HOME"
# A link is made only on a Mac whose profile has the feature (scripts/lib.sh).
LINKS=(
  "core|zshrc|.zshrc"
  "core|zprofile|.zprofile"
  "core|p10k.zsh|.p10k.zsh"
  "core|gitconfig|.gitconfig"
  "core|config/git/ignore|.config/git/ignore"
  "astronomer|config/git/astronomer.gitconfig|.config/git/astronomer.gitconfig"
  "core|config/ghostty/config|.config/ghostty/config"
  # VS Code user settings (VS Code writes through the link, so UI changes land here)
  "core|vscode/settings.json|Library/Application Support/Code/User/settings.json"
  # mi6 layers. Only files checked to hold no secrets: env.json and mcp.json
  # are where tokens end up, and this repo is public.
  "core|mi6/git/AGENTS.md|Documents/git/.mi6/AGENTS.md"
  # Fusion's local MCP server (http://127.0.0.1:27182/mcp; no credentials)
  "making|mi6/git/personal/mcp.json|Documents/git/personal/.mi6/mcp.json"
  "making|mi6/git/westbound-workshop/mcp.json|Documents/git/westbound-workshop/.mi6/mcp.json"
  "making|mi6/git/arch-reactor/mcp.json|Documents/git/arch-reactor/.mi6/mcp.json"
)

stamp="$(date +%Y%m%d%H%M%S)"
for entry in $LINKS; do
  parts=("${(@s:|:)entry}")
  feature="$parts[1]"
  rel="$parts[3]"
  src="$REPO/dotfiles/$parts[2]"
  dest="$HOME/$rel"
  if ! enabled "$feature"; then
    print "skip:   ~/$rel (not in this Mac's profile: $feature)"
    continue
  fi
  # One-off exceptions: a target, or a folder above it, listed in
  # ~/.config/dotfiles/skip is left alone on this Mac.
  if skipped "$rel"; then
    print "skip:   ~/$rel (listed in ~/.config/dotfiles/skip)"
    continue
  fi
  # mi6 layers only for org folders this Mac has; don't create empty ones
  if [[ "$rel" == Documents/git/*/.mi6/* && ! -d "$HOME/${rel%%/.mi6/*}" ]]; then
    print "skip:   ~/$rel (no ~/${rel%%/.mi6/*} on this Mac)"
    continue
  fi
  [[ -e "$src" ]] || { print "missing in repo, skip: ${src#$REPO/}"; continue; }
  if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then
    print "ok:     ~/${dest#$HOME/}"
    continue
  fi
  mkdir -p "${dest:h}"
  # A link into this repo's clone at another path (it used to live in
  # personal/) is only a pointer: replace it, no backup needed.
  if [[ -L "$dest" && "$(readlink "$dest")" == */development-tools-bootstrap/dotfiles/$parts[2] ]]; then
    rm "$dest"
  fi
  if [[ -e "$dest" || -L "$dest" ]]; then
    mv "$dest" "$dest.bak-$stamp"
    print "moved:  ~/${dest#$HOME/} -> ~/${dest#$HOME/}.bak-$stamp"
  fi
  ln -s "$src" "$dest"
  print "linked: ~/${dest#$HOME/} -> ${src#$REPO/}"
done
