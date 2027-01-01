#!/usr/bin/env python3
"""The command and the integration scripts, in throwaway folders."""
import fcntl
import importlib.machinery
import importlib.util
import json
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest import mock

REPO = Path(__file__).resolve().parent.parent
COMMAND = REPO / "bin/kuickshell-widgets"
loader = importlib.machinery.SourceFileLoader("command", str(COMMAND))
command = importlib.util.module_from_spec(importlib.util.spec_from_loader("command", loader))
loader.exec_module(command)


class Base(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.root)
        self.home = self.root / "home/sam"
        self.home.mkdir(parents=True)
        self.base = self.home / ".local/share/kuickshell"

    def run_it(self, *arguments, source=REPO, repo=None):
        where = ["--repo", repo] if repo else ["--source", source]
        return subprocess.run([COMMAND, "--root", self.root, "--home", "/home/sam", *where, *arguments], capture_output=True, text=True)

    def ids(self):
        return sorted(p.name for p in (self.base / "widgets").iterdir() if not p.name.startswith(".") and p.is_dir())


class Installing(Base):
    def test_all_default_none_and_remove(self):
        self.assertEqual(self.run_it("install", "--default").returncode, 0)
        self.assertEqual(len(self.ids()), 19)
        record = json.loads((self.base / "widgets/installed.json").read_text())
        self.assertEqual(len(record["widgets"]), 19)
        self.assertTrue((self.home / ".local/bin/kuickshell-widgets").exists())
        self.assertEqual(self.run_it("remove", "--all").returncode, 0)
        self.assertEqual(self.ids(), [])
        self.assertEqual(self.run_it("install", "--none").returncode, 0)
        self.assertEqual(self.ids(), [])

    def test_a_bad_id_changes_nothing(self):
        for bad in ("nope", "../clock", "", "clock/../notes"):
            self.assertEqual(self.run_it("install", "clock", bad).returncode, 2, bad)
        self.assertFalse(self.base.exists())
        self.assertEqual(self.run_it("install").returncode, 2)
        self.assertEqual(self.run_it("install", "clock", "--all").returncode, 2)

    def test_user_data_stays(self):
        self.run_it("install", "notes")
        data = self.base / "data/notes.json"
        data.parent.mkdir()
        data.write_text("mine")
        self.run_it("update")
        self.run_it("remove", "notes")
        self.assertEqual(data.read_text(), "mine")

    def test_an_interrupted_swap_is_repaired(self):
        self.run_it("install", "clock", "notes")
        widgets = self.base / "widgets"
        # Killed between the two renames, and while copying
        (widgets / "clock").rename(widgets / ".old-clock")
        (widgets / ".new-notes").mkdir()
        self.assertEqual(self.run_it("install", "uptime").returncode, 0)
        self.assertEqual(self.ids(), ["clock", "notes", "uptime"])
        self.assertEqual(list(widgets.glob(".old-*")) + list(widgets.glob(".new-*")), [])

    def test_killed_at_every_rename(self):
        real = Path.rename
        for stop in (1, 2):
            self.run_it("install", "clock")
            count = 0

            def rename(path, target):
                nonlocal count
                count += 1
                if count == stop:
                    raise KeyboardInterrupt
                return real(path, target)

            store = command.Store(self.root, "/home/sam")
            store.open()
            with mock.patch.object(Path, "rename", rename), self.assertRaises(KeyboardInterrupt):
                store.put(REPO / "widgets/clock")
            store.lock.close()
            self.assertEqual(self.run_it("update").returncode, 0)
            self.assertEqual(self.ids(), ["clock"])
            self.assertTrue((self.base / "widgets/clock/Widget.qml").is_file())

    def test_one_run_at_a_time(self):
        self.run_it("install", "clock")
        with open(self.base / "widgets/.lock", "w") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            self.assertEqual(self.run_it("install", "notes").returncode, 6)

    def test_bad_sources(self):
        copy = self.root / "copy"
        shutil.copytree(REPO / "widgets", copy / "widgets")
        shutil.copytree(REPO / "bin", copy / "bin")
        self.assertEqual(self.run_it("install", "clock", source=copy).returncode, 4)
        shutil.copy(REPO / "widgets.json", copy)
        (copy / "widgets/clock/link").symlink_to("/etc/passwd")
        self.assertEqual(self.run_it("install", "clock", source=copy).returncode, 4)
        self.assertEqual(self.run_it("install", "clock", repo=self.root / "nowhere").returncode, 3)
        self.assertFalse((self.base / "widgets/clock").exists())

    def test_missing_home(self):
        shutil.rmtree(self.home)
        self.assertEqual(self.run_it("install", "clock").returncode, 5)

    def test_releases_only(self):
        remote = self.root / "remote"
        remote.mkdir()
        for name in ("bin", "widgets"):
            shutil.copytree(REPO / name, remote / name)
        shutil.copy(REPO / "widgets.json", remote)

        def git(*a):
            return subprocess.run(["git", "-C", remote, "-c", "user.name=t", "-c", "user.email=t@example.org", *a], check=True, capture_output=True, text=True).stdout.strip()

        git("init", "-qb", "main")
        git("add", "-A")
        git("commit", "-qm", "a")
        self.assertEqual(self.run_it("install", "clock", repo=remote).returncode, 3)
        git("tag", "v1.9.0")
        git("commit", "-qm", "b", "--allow-empty")
        git("tag", "v1.10.0")
        git("tag", "v2.0.0-beta")
        git("commit", "-qm", "c", "--allow-empty")
        self.assertEqual(self.run_it("install", "clock", repo=remote).returncode, 0)
        origin = json.loads((self.base / "widgets/installed.json").read_text())["origin"]
        self.assertEqual((origin["ref"], origin["commit"]), ("v1.10.0", git("rev-parse", "v1.10.0")))
        head = git("rev-parse", "HEAD")
        self.assertEqual(self.run_it("--ref", head, "update", repo=remote).returncode, 0)
        self.assertEqual(json.loads((self.base / "widgets/installed.json").read_text())["origin"]["commit"], head)


class Repository(unittest.TestCase):
    def test_manifests_and_list(self):
        subprocess.run([REPO / "tools/index.py", "--check"], check=True)
        shell = (REPO / "integration/files/services/DesktopWidgetsService.qml").read_text()
        for entry in json.loads((REPO / "widgets.json").read_text())["widgets"]:
            folder = REPO / "widgets" / entry["id"]
            self.assertTrue((folder / "Widget.qml").is_file())
            self.assertEqual((folder / "Service.qml").is_file(), entry.get("service", False), entry["id"])
            self.assertIn(entry["side"], ("left", "right"))
            self.assertIn(entry["id"], (REPO / "CREDITS.md").read_text())
        self.assertIn("kuickshell-widgets", shell)

    def test_no_colors_of_their_own(self):
        import re
        for file in [*REPO.glob("widgets/*/*.qml"), *REPO.glob("integration/files/**/*.qml")]:
            self.assertEqual(re.findall(r'"#[0-9a-fA-F]{3,8}"', file.read_text()), [], file)

    def test_strings_are_translated(self):
        import re
        for folder in (REPO / "widgets").iterdir():
            code = "".join(f.read_text() for f in folder.glob("*.qml"))
            used = set(re.findall(r'(?<=root\.tr\()"((?:[^"\\]|\\.)*)"', code))
            manifest = json.loads((folder / "manifest.json").read_text())
            used |= {manifest[k] for k in ("name", "description", "privacy") if manifest[k]}
            for option in manifest.get("options", []):
                used |= {option["label"], *(c["label"] for c in option.get("choices", []))}
            have = manifest.get("i18n", {}).get("pt_BR", {})
            self.assertEqual(used - set(have), set(), folder.name)


@unittest.skipUnless(os.environ.get("DOTS"), "DOTS: a copy of lyne-dots to patch")
class Integration(Base):
    def setUp(self):
        super().setUp()
        self.dots = self.root / "dots"
        ignore = shutil.ignore_patterns(".git", "wallpapers", "state.json")
        shutil.copytree(os.environ["DOTS"], self.dots, symlinks=True, ignore=ignore)
        self.script("uninstall")
        shutil.rmtree(self.dots / ".data/kuickshell-widgets", ignore_errors=True)

    def script(self, name, *more):
        return subprocess.run([REPO / f"integration/{name}.sh", "--dots", self.dots, *more], capture_output=True, text=True)

    def files(self):
        return {p.relative_to(self.dots): p.read_bytes() for p in self.dots.rglob("*") if p.is_file() and "kuickshell-widgets" not in p.parts}

    def test_in_and_out_again(self):
        before = self.files()
        self.assertEqual(self.script("install", "--check").returncode, 0)
        self.assertEqual(self.files(), before)
        done = self.script("install")
        self.assertEqual(done.returncode, 0, done.stderr)
        installed = self.files()
        self.assertNotEqual(installed, before)
        if shutil.which("node"):
            for action in ("check", "lint"):
                done = subprocess.run(["node", self.dots / "tools/i18n.js", action], capture_output=True, text=True)
                self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("already", self.script("install").stdout)
        self.assertEqual(self.files(), installed)
        self.assertEqual(self.script("uninstall").returncode, 0)
        self.assertEqual(self.files(), before)

    def other_page(self):
        """What the Backups page adds: the same files, near the same places."""
        shell = self.dots / "quickshell/.config/quickshell"
        window = shell / "modules/settings/SettingsWindow.qml"
        window.write_text(window.read_text()
            .replace("            profile: profilePage,\n", "            backups: backupsPage,\n            profile: profilePage,\n")
            .replace("    Component {\n        id: profilePage\n", "    Component {\n        id: backupsPage\n        BackupsPage {}\n    }\n\n    Component {\n        id: profilePage\n"))
        service = shell / "services/SettingsService.qml"
        service.write_text(service.read_text().replace('        {\n            id: "profile",\n', '        {\n            id: "backups",\n            label: I18n.noop("Backups")\n        },\n        {\n            id: "profile",\n'))
        words = shell / "i18n/pt_BR.json"
        words.write_text(words.read_text().rstrip()[:-1].rstrip() + ',\n    "Backups": "Cópias"\n}\n')

    def test_beside_another_page_in_either_order(self):
        self.other_page()
        theirs = self.files()
        self.assertEqual(self.script("install").returncode, 0)
        self.assertEqual(self.script("uninstall").returncode, 0)
        self.assertEqual(self.files(), theirs)

    def test_another_page_added_afterwards_stays(self):
        plain = self.files()
        self.assertEqual(self.script("install").returncode, 0)
        self.other_page()
        json.loads((self.dots / "quickshell/.config/quickshell/i18n/pt_BR.json").read_text())
        self.assertEqual(self.script("uninstall").returncode, 0)
        after = self.files()
        for path, data in after.items():
            if data != plain.get(path):
                self.assertIn(b"ackups", data)
        json.loads((self.dots / "quickshell/.config/quickshell/i18n/pt_BR.json").read_text())

    def test_refuses_what_it_does_not_know(self):
        shell = self.dots / "quickshell/.config/quickshell/shell.qml"
        shell.write_text(shell.read_text().replace('import "./modules/osd/"', 'import "./modules/screen/"'))
        before = self.files()
        self.assertEqual(self.script("install").returncode, 4)
        self.assertEqual(self.files(), before)


if __name__ == "__main__":
    unittest.main()
