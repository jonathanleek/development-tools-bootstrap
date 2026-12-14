#!/bin/zsh
# Symlink the dotfiles in ./dotfiles into $HOME. Re-runnable.
#
# Links point into this checkout, so edits to ~/.zshrc etc. are edits to the
# repo — commit them here. Links are only made from the permanent clone
# (CANONICAL below), never from a downloaded copy that may be deleted.
# Anything already at a target that is not our link is moved aside to
# <target>.bak-<timestamp> first, never deleted.
set -euo pipefail

REPO="${0:A:h:h}"
CANONICAL="$HOME/Documents/git/personal/development-tools-bootstrap"

if [[ "$REPO" != "$CANONICAL" ]]; then
  print "dotfiles.sh: run this from the permanent clone, $CANONICAL" >&2
  print "  (this copy is at $REPO; links into it would break if it moves)" >&2
  exit 1
fi

# "file in dotfiles/ | target relative to \$HOME"
LINKS=(
  "zshrc|.zshrc"
  "zprofile|.zprofile"
  "p10k.zsh|.p10k.zsh"
  "gitconfig|.gitconfig"
  "config/git/ignore|.config/git/ignore"
  "config/git/astronomer.gitconfig|.config/git/astronomer.gitconfig"
  "config/ghostty/config|.config/ghostty/config"
  # VS Code user settings (VS Code writes through the link, so UI changes land here)
  "vscode/settings.json|Library/Application Support/Code/User/settings.json"
  # mi6 layers. Only files checked to hold no secrets: env.json and mcp.json
  # are where tokens end up, and this repo is public.
  "mi6/git/AGENTS.md|Documents/git/.mi6/AGENTS.md"
  # Fusion's local MCP server (http://127.0.0.1:27182/mcp; no credentials)
  "mi6/git/personal/mcp.json|Documents/git/personal/.mi6/mcp.json"
  "mi6/git/westbound-workshop/mcp.json|Documents/git/westbound-workshop/.mi6/mcp.json"
  "mi6/git/arch-reactor/mcp.json|Documents/git/arch-reactor/.mi6/mcp.json"
)

# Per-Mac opt-outs: targets (relative to $HOME, as in LINKS) listed one per
# line in this file are left alone. Lives outside the repo, e.g. a work Mac
# skipping the Fusion MCP server.
SKIP_FILE="$HOME/.config/dotfiles/skip"
skip=()
[[ -r "$SKIP_FILE" ]] && skip=("${(@f)$(grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$SKIP_FILE" || true)}")

stamp="$(date +%Y%m%d%H%M%S)"
for entry in $LINKS; do
  rel="${entry#*|}"
  src="$REPO/dotfiles/${entry%%|*}"
  dest="$HOME/$rel"
  if (( ${skip[(Ie)$rel]} )); then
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
  if [[ -e "$dest" || -L "$dest" ]]; then
    mv "$dest" "$dest.bak-$stamp"
    print "moved:  ~/${dest#$HOME/} -> ~/${dest#$HOME/}.bak-$stamp"
  fi
  ln -s "$src" "$dest"
  print "linked: ~/${dest#$HOME/} -> ${src#$REPO/}"
done
