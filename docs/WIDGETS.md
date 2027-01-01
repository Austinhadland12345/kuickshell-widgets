# Writing a widget

A widget is a folder in `widgets/` with a `manifest.json` and a `Widget.qml`.

```qml
pragma ComponentBehavior: Bound
import QtQuick
import qs.config
import qs.modules.desktopWidgets

DesktopWidget {
    id: root

    Column {
        width: root.contentWidth

        WidgetText {
            text: root.tr("Hello")
            color: root.ink
        }
    }
}
```

`DesktopWidget` draws the card and gives you:

| Property | Use |
|---|---|
| `ink`, `inkMuted`, `accentInk`, `danger` | Text. Made readable on the card in any theme |
| `accent`, `success`, `warning`, `track` | Shapes, bars and icons |
| `live` | True while the widget can be seen. Timers, animations and `Watcher`s must wait for it |
| `contentWidth`, `cardWidth`, `inset`, `card` | Size. `card: false` draws straight on the wallpaper |
| `option(key)`, `setOption(key, value)` | The options in the manifest, which Settings shows |
| `tr(text, ...)` | Translations, from `i18n` in the manifest |
| `service` | The object in `Service.qml`, one for all screens, when the manifest has `"service": true` |

Rules:

- Take colours, fonts and radii from these and from `Config`, never fixed ones, so that
  every theme works, including those people make themselves. A test looks for this.
- Keep data with `JsonStore { name: "..." }`, in `~/.local/share/kuickshell/data`.
- Use the shell's services (`qs.services`) before starting programs or timers.
- Say in `privacy` what leaves the computer or is recorded.

Manifest keys: `id`, `order`, `name`, `description`, `category`, `default`, `starter`,
`side` (`left` or `right`, where it is first placed), `network`, `privacy`, `needs`,
`source`, and optionally `service`, `keyboard` (it has a text field), `options` and `i18n`.
An option has `key`, `label`, `default` and a `type`: `toggle`, `text`, `file` or `choice`
(with `choices`).

After changing a manifest, run `tools/index.py`.

## Tests

```bash
node --test tests/host.test.js
python3 tests/command.test.py
DOTS=/path/to/a/copy/of/lyne-dots python3 tests/command.test.py Integration
# The real shell in a hidden nested session, from a running Hyprland
DOTS=/path/to/a/patched/copy OUT=/tmp/shots tests/session.sh tests/widgets-steps.sh
```

## The README's pictures

Taken in the hidden test session, with made-up content:

```bash
THEMES="ember ocean forest paper" DOTS=copy OUT=dir tests/session.sh tests/readme-steps.sh
tests/readme-crop.sh dir
```
