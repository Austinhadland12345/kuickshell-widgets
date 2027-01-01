# Interface for installers

This is the stable contract between this repository and the Kuickshell ISO
(interface version **1**). Nothing here asks questions or needs a display.

## Two parts

| Part | What it is | Where it goes |
|---|---|---|
| Host | The desktop layer, its Settings page and the shared components | The lyne-dots checkout, as a patch: `integration/install.sh` |
| Widgets | One folder per widget, loaded by the host | `<home>/.local/share/kuickshell/widgets/<id>/` |

The host works with no widgets installed, and widgets are harmless without the host.
Order does not matter. Both are needed to see anything.

## The list of widgets

`widgets.json` at the top of the repository:

```json
{
  "interface": 1,
  "version": "1.0.0",
  "widgets": [
    {
      "id": "clock",
      "name": "Clock and date",
      "description": "...",
      "category": "time",
      "default": true,
      "starter": true,
      "network": false,
      "privacy": "",
      "needs": []
    }
  ]
}
```

- `id`: `[a-z][a-z0-9-]*`. Use this on the command line.
- `default`: preselected in an installer. Every widget is.
- `starter`: placed on the desktop at first login. The others are installed and
  one click away in Settings, Widgets.
- `needs`: Arch packages used by that widget only (such as `cava`). The CLI does
  not install packages.
- `privacy`: a sentence to show beside the choice, or empty.

## The command

`bin/kuickshell-widgets` needs Python 3 (standard library only), and `git`
unless `--source` is given.

```
kuickshell-widgets [options] list [--json] [--installed]
kuickshell-widgets [options] install <id>... | --all | --default | --none
kuickshell-widgets [options] remove <id>... | --all
kuickshell-widgets [options] update
```

Options may come before or after the command:

| Option | Meaning |
|---|---|
| `--root DIR` | The target system's root, such as `/mnt`. Default `/` |
| `--home DIR` | The user's home as seen inside the target, such as `/home/sam`. Default `$HOME` |
| `--source DIR` | Use this local copy of the repository. No network is used |
| `--repo URL` | Repository to fetch. Default `https://github.com/Austinhadland12345/kuickshell-widgets` |
| `--ref REF` | Tag, branch or full commit to fetch. Default: the newest release, a tag such as `v1.2.3`. Branches are never followed unless named |

Typical calls from a live ISO:

```bash
# Fetch a pinned version
kuickshell-widgets --root /mnt --home /home/sam --ref v1.0.0 install --default
# Offline copy carried on the ISO
/opt/kuickshell-widgets/bin/kuickshell-widgets --source /opt/kuickshell-widgets \
    --root /mnt --home /home/sam install clock weather vitals
```

Behaviour that can be relied on:

- **What was installed is recorded.** `installed.json` has an `origin` with the
  repository, the ref and the exact commit.
- **Nothing changes unless every id is valid.** An unknown id fails before writing.
- **`install` adds.** It replaces the named widgets with the fetched version and
  leaves other installed widgets alone. `install --none` installs no widgets, but
  still puts the command and list in place so they can be added later.
- **Each widget is swapped in whole.** After an interruption, the next run
  restores or finishes the swap. The host never loads a half-written folder.
- **Run as root, files are given to the owner of the home folder.** The home
  folder must already exist.
- **User data is never touched.** Notes, tasks, screen time and positions live
  elsewhere (below), and `remove` keeps them.
- A copy of the command is kept at `<home>/.local/share/kuickshell/bin/`, with a
  link in `<home>/.local/bin/` unless something else already has that name.

Exit codes:

| Code | Meaning |
|---|---|
| 0 | Done |
| 2 | Wrong usage, or an unknown or invalid id |
| 3 | The repository could not be fetched, or has no release yet |
| 4 | The fetched or local copy is not a valid widget repository |
| 5 | Files could not be written, or the home folder is missing |
| 6 | Another run is in progress |

Messages go to stderr. `list` writes to stdout: tab-separated
`id, installed|available, name`, or with `--json` the `widgets` array of
`widgets.json` with an added `installed` boolean. `list` uses the saved list if
there is one, and the network otherwise; `--source` always wins.

An installer should treat codes 3 to 6 as "widgets skipped": the desktop works
without them, and the user can install them later from Settings or the command.

## The host

```
integration/install.sh [--dots DIR] [--check]
integration/uninstall.sh [--dots DIR]
```

- `--dots`: the lyne-dots checkout to change. Default `$LYNE_DOTS`, then `~/.lyne-dots`.
  For an ISO, run it on the dotfiles snapshot while building, as the user who owns it.
- `--check` only reports whether it would apply. Exit 0: it applies or is already in place.
- It refuses, changing nothing, if the patch does not fit the checkout (exit 4).
- It backs up every file it changes, and the uninstaller puts back only what it changed.

## Files

| Path under the home folder | Owner |
|---|---|
| `.local/share/kuickshell/widgets/<id>/` | this command |
| `.local/share/kuickshell/widgets/installed.json` | this command |
| `.local/share/kuickshell/widgets.json` | this command (saved list) |
| `.local/share/kuickshell/bin/kuickshell-widgets` | this command |
| `.local/share/kuickshell/data/` | the widgets: notes, tasks, screen time |
| `.config/quickshell/state.json`, key `desktopWidgets` | the host: what is shown, and where |
