"""バックアップアーカイブからの復元処理を提供."""

from __future__ import annotations

import shutil
from collections.abc import Iterable, Iterator
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from .backup_store import CREATED_LINKS_FILE


@dataclass
class RollbackManager:
    """ロールバックアーカイブの適用を管理."""

    target_root: Path
    ui: Any

    @staticmethod
    def list_archives(rollbacks_dir: Path) -> list[Path]:
        """利用可能なアーカイブを新しい順に返す."""
        if not rollbacks_dir.exists():
            return []
        return sorted((p for p in rollbacks_dir.iterdir() if p.is_dir()), reverse=True)

    def restore_archive(
        self,
        archive: Path,
        *,
        restore_all: bool = False,
        selected: Iterable[Path] | None = None,
    ) -> None:
        if not archive.exists():
            raise FileNotFoundError(f"バックアップが見つかりません: {archive}")

        selected_set = set(selected) if selected else None

        for relative_path, info in self.iter_backup_entries(archive):
            if selected_set is not None and relative_path not in selected_set:
                continue

            target = self.target_root / relative_path

            if not restore_all:
                if not self.ui.confirm(f"{relative_path} を復元しますか?", default_yes=False):
                    continue

            target.parent.mkdir(parents=True, exist_ok=True)

            if info == "symlink":
                link_target = self._read_link_target(archive, relative_path)
                target.unlink(missing_ok=True)
                target.symlink_to(link_target)
            else:
                source = archive / relative_path
                if target.exists() or target.is_symlink():
                    target.unlink()
                shutil.copy2(source, target)

        # インストール時に新しく作ったリンクは、インストール前には存在しなかったので消す
        for relative_path in self.iter_created_links(archive):
            if selected_set is not None and relative_path not in selected_set:
                continue

            target = self.target_root / relative_path
            # ユーザーが後から実ファイルに置き換えた場合は触らない
            if not target.is_symlink():
                continue

            if not restore_all:
                if not self.ui.confirm(
                    f"{relative_path} のリンクを削除しますか?", default_yes=False
                ):
                    continue

            target.unlink()

    def preview(self, archive: Path) -> list[str]:
        """ロールバックで何が変わるかを人間向けの行で返す."""
        lines: list[str] = []
        for relative_path, info in self.iter_backup_entries(archive):
            current = self.target_root / relative_path
            if current.is_symlink():
                if info == "symlink":
                    backup_target = self._read_link_target(archive, relative_path)
                    lines.append(f"{relative_path}: {current.readlink()} → {backup_target}")
                else:
                    lines.append(f"{relative_path}: symlink → file")
            elif current.exists():
                lines.append(f"{relative_path}: file → {info}")
            else:
                lines.append(f"{relative_path}: (新規作成) ← {info}")

        for relative_path in self.iter_created_links(archive):
            if (self.target_root / relative_path).is_symlink():
                lines.append(f"{relative_path}: リンクを削除")
        return lines

    def iter_backup_entries(self, archive: Path) -> Iterator[tuple[Path, str]]:
        """アーカイブ内のバックアップを (相対パス, "symlink" | "file") で列挙する."""
        for path in sorted(archive.rglob("*")):
            if path.is_dir():
                continue
            relative = path.relative_to(archive)
            if relative == Path(CREATED_LINKS_FILE):
                continue
            if path.name.endswith(".link"):
                yield relative.with_suffix(""), "symlink"
            else:
                # `.link` とは別に同名ファイルが存在する可能性があるため
                if (archive / f"{relative}.link").exists():
                    continue
                yield relative, "file"

    @staticmethod
    def iter_created_links(archive: Path) -> Iterator[Path]:
        """インストール時に新しく作ったリンクの相対パスを列挙する."""
        record = archive / CREATED_LINKS_FILE
        if not record.exists():
            return
        for line in record.read_text(encoding="utf-8").splitlines():
            if line.strip():
                yield Path(line.strip())

    @staticmethod
    def _read_link_target(archive: Path, relative_path: Path) -> Path:
        link_file = archive / f"{relative_path}.link"
        return Path(link_file.read_text().strip())
