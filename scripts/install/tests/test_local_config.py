"""ensure_gitconfig_local のテスト."""

from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

from scripts.install.pkg.local_config import GITCONFIG_LOCAL, ensure_gitconfig_local
from scripts.install.pkg.logger import ColoredLogger


class ScriptedUI:
    """confirm と ask に、決めておいた答えを返すテスト用の UI."""

    def __init__(self, confirm: bool, answers: list[str | None] | None = None):
        self._confirm = confirm
        self._answers = list(answers or [])
        self.asked = False

    def confirm(self, message: str, default_yes: bool = True) -> bool:
        self.asked = True
        return self._confirm

    def ask(self, message: str) -> str | None:
        return self._answers.pop(0)


class TestEnsureGitconfigLocal(unittest.TestCase):
    def setUp(self):
        self.test_dir = tempfile.TemporaryDirectory()
        self.home = Path(self.test_dir.name)
        self.path = self.home / GITCONFIG_LOCAL
        self.logger = ColoredLogger(name="test")

    def tearDown(self):
        self.test_dir.cleanup()

    def test_existing_file_is_untouched(self):
        """既にあれば何も聞かず、中身も変えない."""
        self.path.write_text("mine\n")
        ui = ScriptedUI(confirm=True)
        ensure_gitconfig_local(self.home, ui, self.logger, interactive=True)
        self.assertFalse(ui.asked)
        self.assertEqual(self.path.read_text(), "mine\n")

    def test_non_interactive_only_warns(self):
        """--force やドライランでは作らない. 次の対話的な実行で聞けるようにするため."""
        ui = ScriptedUI(confirm=True)
        ensure_gitconfig_local(self.home, ui, self.logger, interactive=False)
        self.assertFalse(ui.asked)
        self.assertFalse(self.path.exists())

    def test_decline_creates_comment_only_file(self):
        """断ったら、次回から聞かないようにコメントだけのファイルを作る."""
        ensure_gitconfig_local(self.home, ScriptedUI(confirm=False), self.logger, interactive=True)
        content = self.path.read_text()
        self.assertTrue(all(line.startswith("#") for line in content.splitlines()))

    def test_accept_writes_user(self):
        ui = ScriptedUI(confirm=True, answers=["Work Name", "me@example.com"])
        ensure_gitconfig_local(self.home, ui, self.logger, interactive=True)
        content = self.path.read_text()
        self.assertIn("name = Work Name", content)
        self.assertIn("email = me@example.com", content)

    def test_invalid_input_creates_nothing(self):
        """入力が不足していたら作らない. 作ると次回から聞かれなくなるため."""
        ui = ScriptedUI(confirm=True, answers=["Work Name", "not-an-email"])
        ensure_gitconfig_local(self.home, ui, self.logger, interactive=True)
        self.assertFalse(self.path.exists())


if __name__ == "__main__":
    unittest.main()
