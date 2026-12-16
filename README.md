# development-tools-bootstrap
---

Bootstrap a brand-new **Apple Silicon Mac** (arm64, macOS 15+/26) into a working
development environment. Assumes `zsh`. **Idempotent** — safe to re-run.

Not every Mac gets everything: the optional pieces are grouped into
**features**, and each Mac names a **profile** that lists the features it gets
(see [Features and profiles](#features-and-profiles)).

## Layout

| Path | Purpose |
|------|---------|
| `setup.sh` | Top-level bootstrap — runs everything below in order |
| `Brewfile` | All CLI tools, apps, fonts, and App Store apps (`brew bundle`), grouped by feature |
| `profiles/` | One file per kind of Mac, listing its features |
| `scripts/lib.sh` | Shared helpers the scripts source: `enabled <feature>`, `skipped <path>` |
| `scripts/macos.sh` | Sensible macOS system defaults (`defaults write`) |
| `scripts/bootstrap-keys.sh` | Generates an SSH key and registers it with GitHub |
| `scripts/secrets-manifest.sh` | The list of secrets kept in Bitwarden (name, path, mode, note vs. attachment) |
| `scripts/backup-secrets-to-bw.sh` / `scripts/restore-secrets-from-bw.sh` | Back up / restore everything in the manifest |
| `scripts/make-dirs.sh` | Creates the `~/Documents/git/<org>/` directory structure, installs `mi6`, and gives every folder a `.mi6/` layer |
| `scripts/vaults.sh` | Clones the Obsidian/data vaults and registers them with Obsidian |
| `scripts/claude-env.sh` | Reproduces the Claude Code environment (plugins, config) |
| `scripts/streamdeck.sh` + `streamdeck/` | Stream Deck + (`desk` feature): links the plugins, generates the deck layout from disk (see below) |
| `dotfiles/` + `scripts/dotfiles.sh` | Shell dotfiles, symlinked into `$HOME` (see below) |
| `claude-config/` | Canonical Claude config: `CLAUDE.md`, `statusline.sh`, `settings.json`, plus `settings.<feature>.json` per feature |

## Features and profiles

| Feature | What it covers |
|---------|----------------|
| `core` | Always on. Shell, git, dotfiles, language managers, editors, terminal, Claude, Slack, Zoom, Office, utilities, macOS defaults, the SSH key, `~/Documents/git/core/` |
| `astronomer` | Work: `astro` CLI, the `astronomer/` git folders and vault, work git identity, Claude plugin, Okta Verify, the Astronomer Stream Deck layout |
| `desk` | Hardware on the KVM/dock at the desk: Stream Deck, webcam controller |
| `homelab` | ansible, OpenBao, network tools, homelab secrets and SSH keys |
| `making` | Slicer, CAD, laser, board flashing; `westbound-workshop/` and `arch-reactor/` folders, the workshop vault, the Fusion MCP server |
| `personal` | Personal apps; `personal/`, `apache/` and `openstl/` folders; personal vaults; AWS config |

A **profile** is a file in [`profiles/`](./profiles) listing features, one per
line. A Mac names its profile, one word, in `~/.config/dotfiles/profile`
(outside the repo); `setup.sh` asks on the first run and writes it. A Mac
with no profile file gets every feature.

```sh
echo personal-laptop > ~/.config/dotfiles/profile   # change this Mac's profile
```

Changing a profile only stops things being added from then on: nothing
already installed, cloned or linked is removed.

Every list in the repo tags its entries with a feature, so
`grep -rn astronomer Brewfile scripts setup.sh claude-config` shows everything
a feature owns:

- `Brewfile`: `feature "<name>" do ... end` blocks; anything outside one is core.
- `scripts/*.sh`: the first column of each list entry, e.g.
  `"astronomer|astronomer/customers"`, and `enabled <feature>` guards.
- `claude-config/settings.<feature>.json`: merged only where the feature is on.

**To add a kind of Mac**, add a file to `profiles/`. **To add a feature**, tag
entries with a new name and list it in the profiles that want it.

**One-off exceptions** on a single Mac go in two files outside the repo, one
entry per line, `#` for comments:

- `~/.config/dotfiles/skip`: paths relative to `$HOME`. A link, git folder,
  vault or secret at that path, or anywhere under it, is left alone.
- `~/.config/dotfiles/brew-skip`: a formula, cask, tap, VS Code extension id
  or App Store app name to leave out of `brew bundle`.

## Dotfiles

`dotfiles/` holds the shell config (`.zshrc`, `.zprofile`, `.p10k.zsh`) and git
config (`.gitconfig`, global ignore, the work identity for `astronomer/`), plus the
mi6 layer files under `~/Documents/git` that hold no secrets (the folder-layout
`AGENTS.md`; the Fusion MCP server for `personal`, `westbound-workshop` and
`arch-reactor`), and the Ghostty
config (quick terminal on cmd+enter), and the VS Code user settings
(`dotfiles/vscode/settings.json`). `scripts/dotfiles.sh`
symlinks them into `$HOME`, so editing `~/.zshrc` edits the repo — commit the
change here. Links are only made from the permanent clone at
`~/Documents/git/core/development-tools-bootstrap` (setup.sh clones it there
if you ran it from a download); anything already in the way is moved to
`<file>.bak-<timestamp>`, never deleted. Each link belongs to a feature (the
work identity to `astronomer`, the Fusion MCP server to `making`) and is made
only where the profile has it; the `.mi6/` links also need their org folder to
exist on the Mac.

The clone used to live in `~/Documents/git/personal/`. On a Mac that still has
it there, move it and re-link (links pointing at the old path are replaced):

```sh
mkdir -p ~/Documents/git/core
mv ~/Documents/git/personal/development-tools-bootstrap ~/Documents/git/core/
~/Documents/git/core/development-tools-bootstrap/scripts/dotfiles.sh
```

## What `setup.sh` does

0. Asks which profile this Mac is, if it has none yet.
1. Installs the Xcode Command Line Tools (and **waits** for them).
2. Installs Rosetta 2.
3. Installs Homebrew and wires it into the shell (`/opt/homebrew`).
4. Installs the [`Brewfile`](./Brewfile) entries for this Mac's features via `brew bundle`.
5. Installs Oh My Zsh and links the dotfiles (shell config, powerlevel10k prompt).
6. Installs the latest stable Python via `pyenv` (global).
7. Installs the latest Terraform via `tfenv`.
8. Creates the `~/Documents/git/<org>/` directory structure and runs `mi6 init` on every folder (installing `mi6` with `go install` first).
9. Applies macOS defaults.
10. Restores secrets from Bitwarden (SSH keys, AWS config, homelab secrets and Terraform state) — interactive.
11. Generates an SSH key and adds it to GitHub (reuses a restored key if present; skipped on a Mac whose `~/.config/dotfiles/skip` lists `.ssh` or `.ssh/id_ed25519`).
12. Clones the Obsidian/data vaults and registers them with Obsidian.
13. Reproduces the Claude Code environment.
14. With the `desk` feature: sets up the Stream Deck + (plugins, generated layout, Link Controller login item).

Steps 4, 5, 8, 10, 12 and 13 each do only the parts that belong to this Mac's features.

### Secret restore (step 10)

Runs `scripts/restore-secrets-from-bw.sh`, which restores everything listed in
`scripts/secrets-manifest.sh` from the Bitwarden "Mac Migration" folder, with
correct permissions. It prompts for your Bitwarden login/unlock (never stored)
unless `BW_SESSION` is already set, and skips any file that already exists.
Skippable — Ctrl-C the prompt to defer. A secret is restored only where the
profile has its feature (first column of the manifest), and paths listed in
`~/.config/dotfiles/skip` aren't restored either; if nothing is left the
script exits without asking for a Bitwarden login.

Populate the vault first by running `scripts/backup-secrets-to-bw.sh` on the old
machine. Small files are stored as Secure Note bodies; large ones (Terraform
`.tfstate`, etc.) as attachments, which need Bitwarden Premium. Items are matched
by exact name inside the folder.

The backup only adds items that aren't in the vault yet. Run it with `--update`
after a `terraform apply` or after rotating a key: it compares each existing
item with the local file and replaces the ones that changed.

WireGuard tunnels, the Anthropic API key, and GitHub CLI auth (`gh auth login`)
are **not** covered (set those up manually).

## To run

```sh
chmod +x setup.sh
./setup.sh
```

Individual pieces can be run on their own, e.g. `./scripts/macos.sh`,
`./scripts/vaults.sh`, `./scripts/claude-env.sh`, or `brew bundle`.

## Passwords and 2FA

Part of `core`, so the same on every Mac. `brew bundle` installs the apps;
the settings can't be scripted (they sit behind a login or have no supported
command-line switch) and are applied by hand, once per Mac.

**Installed by the Brewfile**

| App | Source | Note |
|-----|--------|------|
| Bitwarden desktop | Mac App Store (`mas`) | Must be the App Store build: it has Touch ID unlock and browser integration. Not the `bitwarden` cask. |
| Bitwarden CLI (`bw`) | `bitwarden-cli` formula | Secret backup/restore and vault scripts (with `jq`) |
| Ente Auth | `ente-auth` cask | The authenticator. Authy is not installed. |
| Yubico Authenticator | `yubico-authenticator` cask | YubiKey management |

**Manual, once per Mac**

1. **First Bitwarden login.** Needs the master passphrase plus a YubiKey or an
   Ente Auth code. Touch ID only works after that first login. This can't be
   automated.
2. **Bitwarden desktop → Settings → Security.**
   - Unlock with Touch ID: on
   - Vault timeout: On system lock
   - Timeout action: Lock
3. **Bitwarden desktop → Settings → App settings (all accounts).**
   - Passkey provider: on (it links to the macOS setting in step 4)
   - Keep Bitwarden running in the background: on
   - Start automatically on login: on
   - Allow screen capture: off
   - Enable SSH agent: off (see the note below)
4. **System Settings → General → AutoFill & Passwords.**
   - AutoFill from: Passwords (Apple) off, Bitwarden on
   - Set Up Codes In: Ente Auth if it is offered; never Bitwarden, never Apple
     Passwords
   - Delete After Use (verification codes): on
5. **Brave Origin: Bitwarden extension.** Install it from the Chrome Web
   Store, log in, and set Settings → Account security → Timeout action to
   Lock. Leave "Unlock with biometrics" off: the desktop app doesn't register
   its connector for Brave Origin, so Touch ID unlock isn't available there.

**Rules**

- Never save the Bitwarden master passphrase in Apple Passwords or a browser
  password manager.
- When a browser asks where to save a passkey for a hardware key, choose
  **USB security key**.

**Later: SSH agent.** The SSH keys are planned to move into Bitwarden's SSH
agent. When they do, this repo also needs `SSH_AUTH_SOCK` in the shell
dotfiles and matching `~/.ssh/config` changes, and step 3's "Enable SSH
agent" flips to on. Nothing is set up for it yet.

## Claude Code environment (`claude-config/` + `scripts/claude-env.sh`)

Reproduces the personal Claude setup:
- Adds the `anthropics/claude-plugins-official` marketplace.
- With the `astronomer` feature: adds the `astronomer/agents` marketplace and
  installs the `astronomer-data` plugin.
- Installs `~/.claude/CLAUDE.md`, `~/.claude/statusline.sh`, and merges
  `~/.claude/settings.json` (statusline + read-only permission allowlist) from
  `claude-config/settings.json` plus `settings.<feature>.json` for each of the
  Mac's features. The merge only adds.

## Per-domain agent config (`scripts/make-dirs.sh`)

Agent configuration per folder comes from
[mi6](https://github.com/jonathanleek/mi6). `make-dirs.sh` installs `mi6`
(`go install`, so `go` is in the Brewfile) and runs `mi6 init` on
`~/Documents/git` and every folder it creates. Each `.mi6/` layer starts as
the stub set of files `mi6` reads; the instructions, permissions, and env
in each layer are filled by hand. Set `GIT_ROOT` to build the tree
somewhere else. Each folder belongs to a feature and is made only where the
profile has it; `core/`, which holds this repo, is on every Mac.

## Stream Deck +

Set up only on a Mac with the `desk` feature. `scripts/streamdeck.sh` links
the plugins, sets the camera shortcuts, and installs the deck layout for that
Mac: the first entry of its `LAYOUTS` table whose feature is in the profile.
There is one layout today, the Astronomer one described below, so a `desk` Mac
without `astronomer` gets the app and plugins and keeps whatever is on the
deck. Another kind of Mac gets its own layout by adding a generator script and
a line to that table.

The Astronomer layout is **generated from what's on disk**, not hand-built.
`streamdeck/generate.py` (run with `uv`) writes it straight into the Stream
Deck app's profile folder; `scripts/streamdeck.sh` runs it. Re-run either after adding a customer folder, a repo, or a client note,
or press **Rescan** on the deck (it restarts the app, ~5 s).

- **Home**: Astronomer, Meeting, Gridfinity (only on a Mac with the kiosk
  repo cloned), Rescan; **1:1** (creates or opens today's
  `YYYY.MM.DD.md` in the vault's `! Astronomer/1<>1s`, with a heading and the
  `SDM` row from Client Info for each active customer, then Internal);
  **Recent** (the last
  seven customer pages opened) and a live **containers** key (running
  OrbStack containers by project; press opens OrbStack, hold 1 s stops them
  all). Leftmost dial: CPU / GPU / memory, turn for the top CPU and memory
  processes, press for Activity Monitor. Rightmost dial: active customers,
  alphabetical from the most recent one; press opens that customer.
- **Astronomer** walks `~/Documents/git/astronomer` one page per folder down
  to each git repo: Ghostty here, VS Code, Finder. **Customers** is the union
  of `customers/` folders and the Astronomer vault's `! Clients` notes, and the
  vault's Active / Inactive folders decide where a customer shows: Active ones
  on the Customers pages, Inactive ones behind an **Inactive ▸** key placed
  last so it sits on the final page. Each customer page has Notes (Obsidian),
  Finder, Slack Internal / External, and its repos. Slack channels come from the client's `Client Info` note —
  rows `Slack (internal)` / `Slack (external)` holding `#channel-name` (looked
  up in `streamdeck/slack-channels.json`; add a line for a new name) or a
  channel link. Customer pages live in a second generated profile,
  **Customers** (page 0 Recent, then one page per customer), which the
  client keys switch to and Back returns from; on a customer page the
  rightmost dial turns to the next or previous active customer, and shows
  their local time when the note's `Time Zone` row is set (`America/Chicago`
  or `Eastern` / `Central` / `Mountain` / `Pacific`). **Call note** asks for
  a title (default *Sync*) and creates `YYYY.MM.DD - <Title>.md` in the
  client's `notes/` folder with Notes / Actions headings, or opens it if it
  exists. **Call ▸** is that customer's meeting page: Zoom keys, Call note,
  **Snap**, internal Slack, and a camera dial (turn for Meeting / Whiteboard
  framing, press to switch; the plugin posts Link Controller's shortcut).
  Snap turns the camera to Whiteboard framing (whiteboard mode), takes a
  still, turns back to Meeting, and puts the photo in the vault's `Images/`,
  on the clipboard, and at the end of the Notes section of today's call
  note (creating `YYYY.MM.DD - Sync.md` if there is none). The still is
  taken by `streamdeck/snap-app` ("Whiteboard Snap.app", built into
  `~/.local/share/streamdeck/` by `scripts/streamdeck.sh`): macOS denies the
  camera, without asking, to anything the plugin starts directly, but asks
  once for an app. It grabs a video frame because the Link fails macOS's
  still-photo capture.
- **Meeting**: Zoom plugin keys (mute, video, share the BenQ, leave) plus
  Meeting / Whiteboard / Desk and zoom / pan / tilt dials, which send Insta360
  Link Controller's global shortcuts. Deliberately a folder off Home rather
  than a Zoom-triggered profile, so the Astronomer pages stay reachable
  during calls. The Share Screen monitor is preserved across rescans.
- **Gridfinity** (optional; left out when the plugin isn't linked): dials set X / Y / height, keys toggle label shelf and
  scoop and generate a bin or baseplate (STL + STEP) onto the Workshop share.
  The plugin lives in `westbound-workshop/inventory-kiosk/streamdeck-plugin`
  and reuses the kiosk's CAD engine; `scripts/streamdeck.sh` creates its
  virtualenv (`uv sync --extra cad --extra deck`) and links it in.

`streamdeck/plugins/com.jonathanleek.launch.sdPlugin` is a small
standard-library plugin (system Python, no install). It runs the `argv`
stored in a key (the built-in Open action can't pass a working directory to
the IDE), draws the live keys and dials from the sources in `mac.py` and
`customers.py`, and switches to the Customers profile. A plugin can only
switch to a profile tagged as its own, so the generator writes that tag
(`InstalledByPluginUUID` / `PreconfiguredName`) into the Customers
manifest; folders can't be opened from a plugin at all, hence pages. The
customer index and visit history are in `~/.local/state/streamdeck-generator/`.
Its log is `~/Library/Logs/com.jonathanleek.launch.log`; commands' output
goes to `~/Library/Logs/com.jonathanleek.launch.commands.log`, which is
where to look if Rescan misbehaves. Tests:
`/usr/bin/python3 -m unittest discover -s streamdeck/tests`. Settings live in
`streamdeck/config.json`; the Astronomer logo and other icons in
`streamdeck/icons/`. Previous profiles are moved to
`~/.local/state/streamdeck-generator/backups/`, never deleted.

**Manual, once per Mac** (can't be scripted):
1. System Settings → Privacy & Security → **Device Control and Data Access** (called Accessibility before macOS 27): add `Elgato Stream Deck` with **+** and switch it on. Without it every hotkey key shows a yellow caution and sends nothing; the app never asks for it.
2. Stream Deck app → Marketplace → install **Zoom** by Elgato (needs an Elgato login).
3. Share Screen targets the BenQ by default (`zoom.share_monitor` in `streamdeck/config.json`; its `DeviceID` can differ on another Mac). If it shares the wrong screen, click the Share Screen key in the Stream Deck app, pick the monitor, and press Rescan: the choice is read back and applied to both Share keys.
4. Insta360 Link Controller: save your framings as scene presets, 1 = Meeting and 2 = Whiteboard (the numbering does not follow the thumbnail order; a camera that already has them keeps them). The global shortcuts themselves (all ctrl+option+cmd: Preset 1 `1`, Preset 2 `2`, DeskView `3`, Center gimbal `0`, Enlarge `=`, Zoom out `-`, Gimbal up/down/left/right `I`/`K`/`J`/`L`; letters, not arrows, because ctrl+option+cmd+arrows are Magnet's move-to-display shortcuts) are set by `scripts/streamdeck.sh` from `streamdeck/link-controller-hotkeys.ini`, merged into the app's `startup.ini` by `streamdeck/link-hotkeys.py`; only those sections are kept in git, since the rest of that file holds login tokens. They match `camera` in `streamdeck/config.json`. After changing them in the app, copy the `[HotKey]` / `[HotKeyEnabled]` sections back into the repo file.
5. First **Snap** press: allow **Whiteboard Snap** to use the camera.

The Advanced URI plugin, which the Client Info and Call note keys use to reveal the note in Obsidian's file explorer, is committed in the vault's `.obsidian/`, so cloning the vault brings it; Obsidian asks once whether to trust the vault's plugins (say yes).
