#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Adds the widget host to a lyne-dots checkout, or takes it out again.

New files are copied. In the files that exist, lines are added next to known
ones, so other local changes in them stay. Everything is worked out before
anything is written. Use install.sh and uninstall.sh."""

import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
SHELL = Path("quickshell/.config/quickshell")
RECORD = Path(".data/kuickshell-widgets/installed.json")

# file, the line to find (once), what goes after it ("before": in front)
EDITS = [
    ("shell.qml", 'import "./modules/osd/"\n', 'import "./modules/desktopWidgets/"\n', "after"),
    ("shell.qml", "    KeepAliveLoader {\n        shown: LauncherService.visible\n",
     "    DesktopWidgets {}\n\n", "before"),
    ("modules/settings/SettingsWindow.qml", "            dashboard: dashboardPage,\n",
     "            widgets: widgetsPage,\n", "after"),
    ("modules/settings/SettingsWindow.qml", "    Component {\n        id: aboutPage\n",
     "    Component {\n        id: widgetsPage\n        WidgetsPage {}\n    }\n\n", "before"),
    ("services/SettingsService.qml",
     '            description: I18n.noop("The panel under the bar clock: overview, system and more"),\n'
     '            category: "Shell"\n        },\n',
     '        {\n            id: "widgets",\n            label: I18n.noop("Widgets"),\n'
     '            icon: "\\u{f072c}",\n'
     '            description: I18n.noop("Clock, weather, music and more on the desktop"),\n'
     '            category: "Shell"\n        },\n', "after"),
]


class Refused(Exception):
    pass


def digest(data):
    return hashlib.sha256(data).hexdigest()


def write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    mode = path.stat().st_mode & 0o777 if path.exists() else 0o644
    handle, temporary = tempfile.mkstemp(dir=path.parent, prefix=".kuickshell-")
    try:
        with os.fdopen(handle, "wb") as file:
            file.write(data)
        os.chmod(temporary, mode)
        os.replace(temporary, path)
    except BaseException:
        Path(temporary).unlink(missing_ok=True)
        raise


def new_files():
    base = HERE / "files"
    return {SHELL / p.relative_to(base): p.read_bytes() for p in sorted(base.rglob("*")) if p.is_file()}


def add_lines(text, anchor, lines, where, name):
    if lines in text:
        return text
    if text.count(anchor) != 1:
        raise Refused(f"{name} is not as expected near: {anchor.strip().splitlines()[0]}")
    return text.replace(anchor, lines + anchor if where == "before" else anchor + lines)


def translations(text, strings):
    """Adds strings at the end, keeping the file's own formatting."""
    have = json.loads(text)
    missing = {k: v for k, v in strings.items() if k not in have}
    if not missing:
        return text, []
    body = text.rstrip()
    if not body.endswith("}"):
        raise Refused("a language file is not as expected")
    lines = ",\n".join(f"    {json.dumps(k, ensure_ascii=False)}: {json.dumps(v, ensure_ascii=False)}" for k, v in missing.items())
    return body[:-1].rstrip() + ",\n" + lines + "\n}\n", list(missing)


def plan(dots):
    """Path -> new content, for everything that has to change."""
    if not (dots / SHELL / "shell.qml").is_file():
        raise Refused(f"{dots} is not a lyne-dots checkout")
    record = json.loads((dots / RECORD).read_text()) if (dots / RECORD).is_file() else {"new": {}, "strings": {}}
    changes, strings = {}, dict(record["strings"])
    for path, data in new_files().items():
        target = dots / path
        if target.exists() and target.read_bytes() != data:
            if digest(target.read_bytes()) != record["new"].get(str(path)):
                raise Refused(f"{path} exists and has changes of its own")
        if not target.exists() or target.read_bytes() != data:
            changes[path] = data
    texts = {}
    for name, anchor, lines, where in EDITS:
        path = SHELL / name
        if not (dots / path).is_file():
            raise Refused(f"{path} is missing")
        text = texts.get(path) or (dots / path).read_text(encoding="utf-8")
        texts[path] = add_lines(text, anchor, lines, where, name)
    for file in sorted((HERE / "i18n").glob("*.json")):
        path = SHELL / "i18n" / file.name
        if (dots / path).is_file():
            text, added = translations((dots / path).read_text(encoding="utf-8"), json.loads(file.read_text(encoding="utf-8")))
            texts[path] = text
            strings[file.name] = sorted(set(strings.get(file.name, [])) | set(added))
    for path, text in texts.items():
        if text != (dots / path).read_text(encoding="utf-8"):
            changes[path] = text.encode()
    new = {str(p): digest(d) for p, d in new_files().items()}
    return changes, {"new": new, "strings": strings}


def unplan(dots):
    record = json.loads((dots / RECORD).read_text()) if (dots / RECORD).is_file() else None
    if record is None:
        return {}, []
    changes, gone = {}, []
    for name, known in record["new"].items():
        path = dots / name
        if path.is_file():
            if digest(path.read_bytes()) != known:
                print(f"kept, because it was changed: {name}", file=sys.stderr)
            else:
                gone.append(Path(name))
    texts = {}
    for name, _, lines, _ in EDITS:
        path = SHELL / name
        if (dots / path).is_file():
            text = texts.get(path) or (dots / path).read_text(encoding="utf-8")
            texts[path] = text.replace(lines, "", 1)
    for name, keys in record["strings"].items():
        path = SHELL / "i18n" / name
        if (dots / path).is_file() and keys:
            lines = (dots / path).read_text(encoding="utf-8").splitlines(keepends=True)
            ours = tuple(f"    {json.dumps(k, ensure_ascii=False)}: " for k in keys)
            text = "".join(l for l in lines if not l.startswith(ours))
            end = text.rstrip()
            text = end[:-1].rstrip().rstrip(",") + "\n}\n"
            json.loads(text)
            texts[path] = text
    for path, text in texts.items():
        if text != (dots / path).read_text(encoding="utf-8"):
            changes[path] = text.encode()
    return changes, gone


def strings_tool(dots, action):
    """lyne-dots' own tool keeps the language files in the code's order, and
    its tests want that. It is for developers: without node, ours still work."""
    tool = dots / "tools/i18n.js"
    if not tool.is_file() or not shutil.which("node"):
        return False
    environment = {**os.environ, "LYNE_I18N_SHELL": str(dots / SHELL)}
    return subprocess.run(["node", str(tool), action], env=environment, capture_output=True).returncode == 0


def back_up(dots, paths):
    folder = dots / RECORD.parent / "backups" / time.strftime("%Y%m%d-%H%M%S")
    while folder.exists():
        folder = folder.with_name(folder.name + "x")
    for path in paths:
        if (dots / path).is_file():
            (folder / path).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(dots / path, folder / path)
    return folder


def main():
    action, dots = sys.argv[1], Path(sys.argv[2]).resolve()
    try:
        if action == "remove":
            changes, gone = unplan(dots)
            if not (dots / RECORD).is_file():
                print("the widget host is not installed here")
                return 0
        else:
            (changes, record), gone = plan(dots), []
            if action == "check":
                print("already in place" if not changes else "fits: " + ", ".join(str(p) for p in changes))
                return 0
            if not changes:
                print("already in place")
                return 0
        # The copies stay out of git's sight
        write(dots / RECORD.parent / ".gitignore", b"/backups/\n")
        languages = [p.relative_to(dots) for p in (dots / SHELL / "i18n").glob("*.json")]
        folder = back_up(dots, [*changes, *gone, *languages])
        in_order = strings_tool(dots, "check")
        # New files first: what names them is only written once they exist
        for path in sorted(changes, key=lambda p: (dots / p).exists()):
            write(dots / path, changes[path])
        for path in gone:
            (dots / path).unlink()
        if in_order:
            strings_tool(dots, "extract")
        if action == "remove":
            (dots / RECORD).unlink()
            (dots / RECORD.parent / ".gitignore").unlink(missing_ok=True)
            stage = dots / SHELL / "modules/desktopWidgets"
            if stage.is_dir() and not any(stage.iterdir()):
                stage.rmdir()
        else:
            write(dots / RECORD, (json.dumps(record, indent=1) + "\n").encode())
        print(f"{'removed' if action == 'remove' else 'installed'}; the files as they were: {folder}")
        return 0
    except Refused as error:
        print(f"nothing changed: {error}", file=sys.stderr)
        return 4
    except (OSError, ValueError) as error:
        print(f"failed: {error}", file=sys.stderr)
        return 5


if __name__ == "__main__":
    sys.exit(main())
