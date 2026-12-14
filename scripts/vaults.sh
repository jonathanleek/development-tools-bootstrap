#!/bin/zsh
# Clone all Obsidian/data vaults and register them with Obsidian.
# Idempotent: existing repos are pulled (--ff-only); existing Obsidian entries kept.
# Needs GitHub auth (gh logged in, or an SSH key registered) for private repos.
set -euo pipefail

print -P "%F{cyan}==>%f Setting up vaults..."

# "clone_path|github_slug"  (dir name == repo name, kebab-case)
VAULTS=(
  "$HOME/Documents/git/astronomer/astronomer-vault|jonathanleek/astronomer-vault"
  "$HOME/Documents/git/personal/education-vault|jonathanleek/education-vault"
  "$HOME/Documents/git/personal/home-maintenance-vault|jonathanleek/home-maintenance-vault"
  "$HOME/Documents/git/westbound-workshop/westbound-workshop-vault|jonathanleek/westbound-workshop-vault"
)

clone_one() {
  local dest="$1" slug="$2"   # not `path`: in zsh that is tied to $PATH
  if [[ -d "$dest/.git" ]]; then
    print "exists: $dest (pull --ff-only)"
    git -C "$dest" pull --ff-only 2>/dev/null || print "  (skipped pull)"
    return 0
  fi
  mkdir -p "${dest:h}"
  if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    gh repo clone "$slug" "$dest"
  else
    git clone "git@github.com:$slug.git" "$dest" \
      || git clone "https://github.com/$slug.git" "$dest"
  fi
}

# Per-Mac opt-outs: the same ~/.config/dotfiles/skip file the other scripts
# read. A vault path listed there (relative to $HOME), or a folder above it
# (e.g. Documents/git/westbound-workshop), is neither cloned nor registered.
SKIP_FILE="$HOME/.config/dotfiles/skip"
skip=()
[[ -r "$SKIP_FILE" ]] && skip=("${(@f)$(grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$SKIP_FILE" || true)}")
skipped() {
  local rel="${1#$HOME/}" s
  for s in $skip; do
    [[ -n "$s" && ( "$rel" == "$s" || "$rel" == "$s"/* ) ]] && return 0
  done
  return 1
}

present=()
for entry in $VAULTS; do
  dest="${entry%%|*}"
  if skipped "$dest"; then
    print "skipped: ${dest/#$HOME/~} (listed in ~/.config/dotfiles/skip)"
    continue
  fi
  clone_one "$dest" "${entry##*|}" \
    || print "  ⚠ could not clone ${entry##*|} (check gh auth / SSH key, then re-run)"
  [[ -d "$dest/.git" ]] && present+=("$dest")
done

# Register the vaults that are actually on disk with Obsidian (Obsidian should
# be closed while this runs). Failed or skipped clones aren't registered.
OBSIDIAN_JSON="$HOME/Library/Application Support/obsidian/obsidian.json"
python3 - "$OBSIDIAN_JSON" $present <<'PY'
import json, os, sys, time, secrets
cfg_path, *vaults = sys.argv[1:]
os.makedirs(os.path.dirname(cfg_path), exist_ok=True)
try:
    with open(cfg_path) as f:
        cfg = json.load(f)
except (FileNotFoundError, json.JSONDecodeError):
    cfg = {}
cfg.setdefault("vaults", {})
existing = {v.get("path") for v in cfg["vaults"].values()}
added = 0
for p in vaults:
    if p in existing:
        continue
    cfg["vaults"][secrets.token_hex(8)] = {"path": p, "ts": int(time.time() * 1000)}
    added += 1
with open(cfg_path, "w") as f:
    json.dump(cfg, f, indent=2)
print(f"Obsidian: registered {added} new vault(s); {len(existing)} already present")
PY

print "Vaults ready."
