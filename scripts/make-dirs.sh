#!/bin/zsh
# Create the standard directory structure and give every folder an mi6 layer.
# Idempotent: mkdir -p, and `mi6 init` never overwrites a file it finds.
set -euo pipefail

source "${0:A:h}/lib.sh"

# git repos, organized one folder per owner/org (plus sub-groupings)
# "feature | folder": made only on a Mac whose profile has the feature.
# core/ holds the repos every Mac needs, this one included.
GIT_ROOT="${GIT_ROOT:-$HOME/Documents/git}"
DIRS=(
  "core|core"
  "personal|personal"
  "making|westbound-workshop"
  "astronomer|astronomer"
  "astronomer|astronomer/customers"
  "astronomer|astronomer/examples"
  "astronomer|astronomer/internal"
  "astronomer|astronomer/tools"
  "personal|apache"
  "making|arch-reactor"
  "personal|openstl"
)

# mi6 (https://github.com/jonathanleek/mi6) is a Go module; `go` comes from
# the Brewfile. `go install` puts the binary in $GOBIN, or $GOPATH/bin, or
# ~/go/bin. Put that on the PATH for this script; setup.sh adds it to
# ~/.zprofile for later shells.
export PATH="${GOBIN:-$(go env GOPATH 2>/dev/null || print "$HOME/go")/bin}:$PATH"
if ! command -v mi6 >/dev/null 2>&1; then
  print "Installing mi6..."
  go install github.com/jonathanleek/mi6/cmd/mi6@latest
fi
command -v mi6 >/dev/null 2>&1 || { print "mi6 not on PATH after go install" >&2; exit 1; }

# Every folder is an mi6 layer: a .mi6/ that holds the agent config for the
# repos below it. `mi6 init` creates one with every file mi6 reads, empty but
# valid, and never overwrites.
# One-off exceptions: a folder listed in ~/.config/dotfiles/skip (relative to
# $HOME, e.g. Documents/git/openstl) is skipped on this Mac, with everything
# under it.
mkdir -p "$GIT_ROOT"
mi6 init "$GIT_ROOT" >/dev/null
for entry in $DIRS; do
  feature="${entry%%|*}"
  dir="${entry#*|}"
  if ! enabled "$feature"; then
    print "skipped $GIT_ROOT/$dir (not in this Mac's profile: $feature)"
    continue
  fi
  if skipped "$GIT_ROOT/$dir"; then
    print "skipped $GIT_ROOT/$dir (listed in ~/.config/dotfiles/skip)"
    continue
  fi
  mkdir -p "$GIT_ROOT/$dir"
  mi6 init "$GIT_ROOT/$dir" >/dev/null
  print "created $GIT_ROOT/$dir (with .mi6/)"
done

print "Directory structure ready under $GIT_ROOT"
