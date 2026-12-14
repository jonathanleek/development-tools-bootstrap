# development-tools-bootstrap
---

Bootstrap a brand-new **Apple Silicon Mac** (arm64, macOS 15+/26) into a working
development environment. Assumes `zsh`. **Idempotent** — safe to re-run.

## Layout

| Path | Purpose |
|------|---------|
| `setup.sh` | Top-level bootstrap — runs everything below in order |
| `Brewfile` | All CLI tools, apps, fonts, and App Store apps (`brew bundle`); names listed in `~/.config/dotfiles/brew-skip` are left out on that Mac |
| `scripts/macos.sh` | Sensible macOS system defaults (`defaults write`) |
| `scripts/bootstrap-keys.sh` | Generates an SSH key and registers it with GitHub |
| `scripts/secrets-manifest.sh` | The list of secrets kept in Bitwarden (name, path, mode, note vs. attachment) |
| `scripts/backup-secrets-to-bw.sh` / `scripts/restore-secrets-from-bw.sh` | Back up / restore everything in the manifest |
| `scripts/make-dirs.sh` | Creates the `~/Documents/git/<org>/` directory structure, installs `mi6`, and gives every folder a `.mi6/` layer |
| `scripts/vaults.sh` | Clones the Obsidian/data vaults and registers them with Obsidian (skips any listed in `~/.config/dotfiles/skip`) |
| `scripts/claude-env.sh` | Reproduces the Claude Code environment (plugins, config) |
| `scripts/streamdeck.sh` + `streamdeck/` | Stream Deck +: links the plugins, generates the profile from disk (see below) |
| `dotfiles/` + `scripts/dotfiles.sh` | Shell dotfiles, symlinked into `$HOME` (see below) |
| `claude-config/` | Canonical Claude config: `CLAUDE.md`, `statusline.sh`, `settings.json`, hook patch |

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
`~/Documents/git/personal/development-tools-bootstrap` (setup.sh clones it there
if you ran it from a download); anything already in the way is moved to
`<file>.bak-<timestamp>`, never deleted. The `.mi6/` links are only made for
org folders that exist on the Mac, and any target listed (one per line,
relative to `$HOME`) in `~/.config/dotfiles/skip` is left alone, for
per-Mac opt-outs such as the Fusion MCP server on a work Mac.

## What `setup.sh` does

1. Installs the Xcode Command Line Tools (and **waits** for them).
2. Installs Rosetta 2.
3. Installs Homebrew and wires it into the shell (`/opt/homebrew`).
4. Installs everything in [`Brewfile`](./Brewfile) via `brew bundle`.
5. Installs Oh My Zsh and links the dotfiles (shell config, powerlevel10k prompt).
6. Installs the latest stable Python via `pyenv` (global).
7. Installs the latest Terraform via `tfenv`.
8. Creates the `~/Documents/git/<org>/` directory structure and runs `mi6 init` on every folder (installing `mi6` with `go install` first).
9. Starts the `ollama` service.
10. Applies macOS defaults.
11. Restores secrets from Bitwarden (SSH keys, AWS/Docker config, homelab secrets and Terraform state) — interactive.
12. Generates an SSH key and adds it to GitHub (reuses a restored key if present; skipped on a Mac whose `~/.config/dotfiles/skip` lists `.ssh` or `.ssh/id_ed25519`).
13. Clones the Obsidian/data vaults and registers them with Obsidian.
14. Reproduces the Claude Code environment.
15. Sets up the Stream Deck + (plugins, generated profile, Link Controller login item).

### Secret restore (step 11)

Runs `scripts/restore-secrets-from-bw.sh`, which restores everything listed in
`scripts/secrets-manifest.sh` from the Bitwarden "Mac Migration" folder, with
correct permissions. It prompts for your Bitwarden login/unlock (never stored)
unless `BW_SESSION` is already set, and skips any file that already exists.
Skippable — Ctrl-C the prompt to defer. Paths listed in
`~/.config/dotfiles/skip` (relative to `$HOME`; a folder skips everything under
it) aren't restored on that Mac, and if every secret is listed the script exits
without asking for a Bitwarden login.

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

## Claude Code environment (`claude-config/` + `scripts/claude-env.sh`)

Reproduces the personal Claude setup:
- Adds the `astronomer/agents` and `anthropics/claude-plugins-official` marketplaces.
- Installs the `astronomer-data` plugin.
- Re-applies a **narrowed** `airflow-skill-suggester` hook (the shipped one matches
  the fragment `"af"` and generic words, firing on unrelated prompts).
- Installs `~/.claude/CLAUDE.md`, `~/.claude/statusline.sh`, and merges
  `~/.claude/settings.json` (statusline + read-only permission allowlist).

## Per-domain agent config (`scripts/make-dirs.sh`)

Agent configuration per folder comes from
[mi6](https://github.com/jonathanleek/mi6). `make-dirs.sh` installs `mi6`
(`go install`, so `go` is in the Brewfile) and runs `mi6 init` on
`~/Documents/git` and every folder it creates. Each `.mi6/` layer starts as
the stub set of files `mi6` reads; the instructions, permissions, and env
in each layer are filled by hand. Set `GIT_ROOT` to build the tree
somewhere else. A folder listed in `~/.config/dotfiles/skip` (relative to
`$HOME`, e.g. `Documents/git/openstl`) is skipped on that Mac, along with
everything under it.

## Stream Deck +

The deck's profile is **generated from what's on disk**, not hand-built.
`streamdeck/generate.py` (run with `uv`) writes it straight into the Stream
Deck app's profile folder; `scripts/streamdeck.sh` links the plugins and runs
it. Re-run either after adding a customer folder, a repo, or a client note,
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
