"""Plan を実際に適用する実行ロジック."""

from __future__ import annotations

import os
from dataclasses import dataclass

from ..backup_store import BackupManager
from ..logger import ColoredLogger
from ..ui import UserInterface
from .model import ActionType, Plan, PlanEntry


@dataclass
class ExecutionReport:
    """実行結果の簡易統計."""

    applied: int = 0
    skipped: int = 0
    errors: int = 0


class PlanExecutor:
    """Plan をもとにファイル操作を行う."""

    def __init__(
        self, ui: UserInterface, logger: ColoredLogger, backup_manager: BackupManager
    ) -> None:
        self.ui = ui
        self.logger = logger
        self.backup_manager = backup_manager

    def execute(self, plan: Plan, *, dry_run: bool = False) -> ExecutionReport:
        report = ExecutionReport()

        for entry in plan.entries:
            try:
                handled = self._handle_entry(entry, dry_run=dry_run)
            except Exception as error:
                # バックアップの失敗もここに来る. そのエントリだけ諦めて残りを続ける
                self.logger.error(f"処理中にエラー: {entry.spec.relative_path} - {error}")
                report.errors += 1
                continue

            if handled:
                report.applied += 1
            else:
                report.skipped += 1

        return report

    def _handle_entry(self, entry: PlanEntry, *, dry_run: bool) -> bool:
        action = entry.action

        if action is ActionType.ERROR:
            self.logger.warning(entry.describe())
            return False

        if action is ActionType.ENSURE_DIR:
            return self._ensure_directory(entry, dry_run=dry_run)

        if action is ActionType.SKIP:
            self.logger.info(entry.describe())
            return False

        if action in {ActionType.CREATE, ActionType.UPDATE}:
            return self._process_file(entry, dry_run=dry_run)

        if action is ActionType.PRUNE:
            return self._prune_link(entry, dry_run=dry_run)

        self.logger.warning(f"未対応のアクション種別: {action}")
        return False

    def _ensure_directory(self, entry: PlanEntry, *, dry_run: bool) -> bool:
        dest_dir = entry.spec.dest
        if dry_run:
            self.logger.info(f"[DRY-RUN] mkdir -p {entry.spec.relative_path}")
            return False

        if dest_dir.exists():
            return False

        dest_dir.mkdir(parents=True, exist_ok=True)
        self.logger.success(f"ディレクトリ作成: {entry.spec.relative_path}")
        return True

    def _process_file(self, entry: PlanEntry, *, dry_run: bool) -> bool:
        dest_path = entry.spec.dest
        source_path = entry.spec.source

        if dry_run:
            self.logger.info(f"[DRY-RUN] {entry.describe()}")
            return False

        if entry.needs_confirmation and not self.ui.confirm(
            f"{entry.spec.relative_path} を処理しますか?", default_yes=True
        ):
            self.logger.info(f"スキップ: {entry.spec.relative_path}")
            return False

        relative = entry.spec.relative_path
        existed = dest_path.exists() or dest_path.is_symlink()
        if existed:
            if entry.needs_backup:
                # バックアップに失敗したら例外をそのまま上に投げ、元のファイルを消さずに残す
                self.backup_manager.backup(dest_path, relative)
                self.logger.info(f"バックアップ: {relative}")
            dest_path.unlink()
        else:
            # リンクを張る前に記録する. 記録だけ残ってリンクがない状態はロールバック側で無視できる
            self.backup_manager.record_created(relative)

        dest_path.parent.mkdir(parents=True, exist_ok=True)

        if source_path.is_symlink():
            link_target = os.readlink(source_path)
            dest_path.symlink_to(link_target)
        else:
            # 絶対パスでシンボリックリンクを作成
            dest_path.symlink_to(source_path.resolve())

        self.logger.success(f"適用: {entry.spec.relative_path}")
        return True

    def _prune_link(self, entry: PlanEntry, *, dry_run: bool) -> bool:
        dest_path = entry.spec.dest
        relative = entry.spec.relative_path

        if dry_run:
            self.logger.info(f"[DRY-RUN] {entry.describe()}")
            return False

        if entry.needs_confirmation and not self.ui.confirm(
            f"{relative} のリンクを削除しますか?", default_yes=True
        ):
            self.logger.info(f"スキップ: {relative}")
            return False

        if entry.needs_backup:
            self.backup_manager.backup(dest_path, relative)
        dest_path.unlink()
        self.logger.success(f"削除: {relative}")

        # リンクを消して空になったディレクトリも片付ける (例: ~/.claude/skills/<name>/)
        dest_root = dest_path.parents[len(relative.parts) - 1]
        parent = dest_path.parent
        while parent != dest_root and parent.is_dir() and not any(parent.iterdir()):
            parent.rmdir()
            self.logger.info(f"空ディレクトリを削除: {parent.relative_to(dest_root)}")
            parent = parent.parent
        return True
