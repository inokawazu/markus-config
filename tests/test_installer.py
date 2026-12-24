"""Installer integration checks; no network or real home changes."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]


class InstallerTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(
            prefix="markus-config-",
            dir="/tmp/opencode" if Path("/tmp/opencode").is_dir() else None,
        )
        self.addCleanup(self.temp.cleanup)
        self.base = Path(self.temp.name)
        self.repo = self.base / "repo with spaces"
        self.repo.mkdir()
        shutil.copy2(ROOT / "setup.zsh", self.repo)
        shutil.copytree(ROOT / "install_scripts", self.repo / "install_scripts")
        self.home = self.base / "home with spaces"
        self.home.mkdir()
        self.bin = self.base / "bin"
        self.bin.mkdir()
        self.env = {
            **os.environ,
            "HOME": str(self.home),
            "ZDOTDIR": str(self.home),
            "XDG_CONFIG_HOME": str(self.home / "config"),
            "XDG_DATA_HOME": str(self.home / "data"),
            "PATH": f"{self.bin}:/usr/bin:/bin",
        }
        self.stub("git", "exit 0")
        self.stub("curl", "echo 'unexpected download' >&2; exit 99")

    def stub(self, name, body):
        target = self.bin / name
        target.write_text("#!/bin/sh\n" + body + "\n")
        target.chmod(0o755)

    def run_setup(self, *args):
        return subprocess.run(
            ["zsh", str(self.repo / "setup.zsh"), *args],
            env=self.env, text=True, capture_output=True,
        )

    def helper(self, script):
        return subprocess.run(
            ["zsh", "-c", 'source "$1/install_scripts/common.zsh"\n' + script,
             "test", str(self.repo)],
            env=self.env, text=True, capture_output=True,
        )

    def test_repeated_components_preserve_content_and_backups(self):
        (self.home / ".antigen.zsh").write_text("# preinstalled\n")
        (self.home / ".zsh.d").mkdir()
        (self.home / ".zsh.d/_cht").write_text("# completion\n")
        (self.home / ".local/bin").mkdir(parents=True)
        client = self.home / ".local/bin/cht.sh"
        client.write_text("#!/bin/sh\n")
        client.chmod(0o755)
        config = self.home / ".zshrc"
        config.write_text("# personal config\nexport CUSTOM=yes\n")
        first = self.run_setup("--yes", "zsh", "cheat")
        self.assertEqual(first.returncode, 0, first.stderr)
        contents = config.read_text()
        backups = sorted(self.home.glob(".zshrc.backup.*"))
        second = self.run_setup("--yes", "zsh", "cheat")
        self.assertEqual(second.returncode, 0, second.stderr)
        self.assertEqual(contents, config.read_text())
        self.assertEqual(backups, sorted(self.home.glob(".zshrc.backup.*")))
        self.assertIn("export CUSTOM=yes", contents)
        self.assertEqual(contents.count("# >>> markus-config:zsh >>>"), 1)
        self.assertIn(r"repo\ with\ spaces", contents)

    def test_dry_run_has_no_writes_or_downloads(self):
        result = self.run_setup("--dry-run", "--install", "zsh", "cheat")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(list(self.home.iterdir()), [])
        self.assertNotIn("unexpected download", result.stderr)

    def test_failed_download_preserves_destination_and_cleans_temp(self):
        destination = self.home / "download"
        destination.write_text("original")
        result = self.helper('download https://example.invalid "$HOME/download"')
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(destination.read_text(), "original")
        self.assertEqual(list(self.home.glob("download.tmp.*")), [])

    def test_malformed_block_is_not_overwritten(self):
        config = self.home / ".example"
        original = "# personal\n# >>> markus-config:test >>>\nunfinished\n"
        config.write_text(original)
        result = self.helper('managed_block "$HOME/.example" "#" test "new"')
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(config.read_text(), original)

    def test_missing_dependency_skips_before_writing(self):
        result = self.helper(
            'require markus_nonexistent_dependency\n'
            'managed_block "$HOME/.example" "#" test "new"'
        )
        self.assertEqual(result.returncode, 77)
        self.assertIn("Missing prerequisite", result.stderr)
        self.assertFalse((self.home / ".example").exists())

    def test_symlink_and_legacy_migration(self):
        target = self.home / "actual config"
        target.write_text("# personal\nold-source\nold-source\n")
        link = self.home / ".example"
        link.symlink_to(target)
        script = 'managed_block "$HOME/.example" "#" test "new-source" "old-source"'
        result = self.helper(script)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue(link.is_symlink())
        self.assertNotIn("old-source", target.read_text())
        self.assertIn("# personal", target.read_text())
        self.assertEqual(self.helper(script).returncode, 0)
        self.assertEqual(len(list(self.home.glob("actual config.backup.*"))), 1)

    def test_component_failure_does_not_stop_later_components(self):
        self.stub("tmux", "exit 0")
        result = self.run_setup("--yes", "--install", "zsh", "tmux")
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertTrue((self.home / ".tmux.conf").is_file())

    def test_invalid_component(self):
        result = self.run_setup("--yes", "unknown")
        self.assertEqual(result.returncode, 2)
        self.assertEqual(list(self.home.iterdir()), [])


if __name__ == "__main__":
    unittest.main()
