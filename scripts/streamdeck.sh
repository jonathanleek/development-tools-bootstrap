#!/bin/zsh
# Set up the Stream Deck +: link the plugins into the Elgato app, generate the
# layout from disk, make it the device default. Re-runnable.
#
# Part of the desk feature (hardware on the KVM/dock): does nothing on a Mac
# whose profile lacks it. Which layout the deck gets depends on the Mac's other
# features: see LAYOUTS below.
#
# What this can't do (see README "Stream Deck"): install the Zoom plugin
# (Marketplace needs your Elgato login) or save camera presets.
set -euo pipefail

source "${0:A:h}/lib.sh"
if ! enabled desk; then
  print "streamdeck.sh: the desk feature isn't in this Mac's profile; skipping"
  exit 0
fi

REPO="${0:A:h:h}"

# Deck layouts: "feature | generator, relative to the repo". The deck gets the
# first layout whose feature is in this Mac's profile, so order is priority.
# A generator is run with `uv run <generator> --install --restart --set-default`.
# To give another kind of Mac its own layout, add a generator and a line here.
LAYOUTS=(
  "astronomer|streamdeck/generate.py"
)

SD_SUPPORT="$HOME/Library/Application Support/com.elgato.StreamDeck"
PLUGINS="$SD_SUPPORT/Plugins"
KIOSK="${KIOSK_REPO:-$HOME/Documents/git/westbound-workshop/inventory-kiosk}"
LINK_CONTROLLER="/Applications/Insta360 Link Controller.app"

if [[ ! -d "/Applications/Elgato Stream Deck.app" ]]; then
  print "streamdeck.sh: Elgato Stream Deck app not installed (brew bundle first); skipping" >&2
  exit 0
fi
command -v uv >/dev/null || { print "streamdeck.sh: uv not on PATH (brew install uv)" >&2; exit 1; }
mkdir -p "$PLUGINS"

link_plugin() {  # <source .sdPlugin dir>
  local src="$1" dest="$PLUGINS/${1:t}"
  if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then
    print "ok:     plugin ${1:t}"
  elif [[ -e "$dest" || -L "$dest" ]]; then
    mv "$dest" "$dest.bak-$(date +%Y%m%d%H%M%S)"
    ln -s "$src" "$dest"; print "linked: plugin ${1:t} (old copy moved aside)"
  else
    ln -s "$src" "$dest"; print "linked: plugin ${1:t}"
  fi
}

# 1. Launch plugin (this repo; stdlib Python, nothing to install)
link_plugin "$REPO/streamdeck/plugins/com.jonathanleek.launch.sdPlugin"

# 2. Gridfinity plugin (inventory-kiosk repo; needs its CAD virtualenv)
if [[ -d "$KIOSK/streamdeck-plugin/com.westboundworkshop.gridfinity.sdPlugin" ]]; then
  if [[ ! -x "$KIOSK/.venv/bin/python" ]]; then
    print "Gridfinity: creating the kiosk virtualenv (uv sync --extra cad --extra deck)..."
    (cd "$KIOSK" && uv sync --extra cad --extra deck)
  fi
  link_plugin "$KIOSK/streamdeck-plugin/com.westboundworkshop.gridfinity.sdPlugin"
else
  print "Gridfinity: $KIOSK not cloned; skipping that plugin (re-run after cloning)"
fi

# 3. Whiteboard Snap.app: takes the deck's whiteboard stills (needs swiftc,
#    from the Xcode command line tools)
if command -v swiftc >/dev/null; then
  "$REPO/streamdeck/snap-app/build.sh"
else
  print "Whiteboard Snap: swiftc not found (xcode-select --install); the Snap key won't work" >&2
fi

# 4. Link Controller: the deck's camera shortcuts (streamdeck/
#    link-controller-hotkeys.ini), and it runs at login so they work. The
#    app rewrites its settings when it quits, so it's quit to apply them.
if [[ -d "$LINK_CONTROLLER" ]]; then
  if /usr/bin/python3 "$REPO/streamdeck/link-hotkeys.py" --check; then
    print "ok:     Link Controller shortcuts"
  else
    if pgrep -xq "Insta360 Link Controller"; then
      osascript -e 'quit app "Insta360 Link Controller"'
      while pgrep -xq "Insta360 Link Controller"; do sleep 0.5; done
    fi
    /usr/bin/python3 "$REPO/streamdeck/link-hotkeys.py" >/dev/null
    print "set:    Link Controller shortcuts"
  fi
  # The deck's camera keys only work while Link Controller is running; the
  # login item covers later logins, this covers now.
  pgrep -xq "Insta360 Link Controller" || open -g -j "$LINK_CONTROLLER"
  if ! osascript -e 'tell application "System Events" to get the name of every login item' | grep -q "Insta360 Link Controller"; then
    osascript -e "tell application \"System Events\" to make login item at end with properties {path:\"$LINK_CONTROLLER\", hidden:true}" >/dev/null
    print "added:  Insta360 Link Controller to login items"
  else
    print "ok:     Insta360 Link Controller login item"
  fi
fi

# 5. Generate and install this Mac's layout. Needs the device to have been
#    seen by the app once (its UUID comes from the app's preferences).
generator=""
for entry in $LAYOUTS; do
  if enabled "${entry%%|*}"; then generator="${entry#*|}"; break; fi
done
if [[ -z "$generator" ]]; then
  print "Stream Deck +: no layout for this Mac's profile (layouts: ${(j:, :)LAYOUTS%%|*}); app and plugins are set up, the deck keeps its current profile"
elif defaults read com.elgato.StreamDeck Devices 2>/dev/null | grep -q 'DeviceName = "Stream Deck +"'; then
  uv run --quiet "$REPO/$generator" --install --restart --set-default
else
  print "Stream Deck +: not seen by the app yet. Plug it in, open the Stream Deck app once, then re-run scripts/streamdeck.sh"
fi
