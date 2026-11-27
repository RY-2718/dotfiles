"""バックアップ（ロールバック用アーカイブ）管理モジュール."""

from __future__ import annotations

import shutil
from dataclasses import dataclass
from datetime import datetime
from pathlib import Path

# 新しく作ったリンクの一覧を置くファイル名。アーカイブ直下に置く。
# ホーム側のファイル名と衝突しないよう、dotfile としてはありえない名前にしている。
CREATED_LINKS_FILE = "__created_links__.txt"


@dataclass
class BackupManager:
    """1回のインストール実行で生成するバックアップを管理.

    アーカイブのディレクトリは、最初にバックアップか作成記録が発生した時点で作る。
    全エントリをスキップした実行で空のアーカイブが残らないようにするため。
    """

    rollbacks_root: Path

    current_dir: Path | None = None

    def start(self) -> Path:
        """新しいバックアップディレクトリを作成してパスを返す."""

        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        self.rollbacks_root.mkdir(parents=True, exist_ok=True)
        archive = self.rollbacks_root / timestamp
        # 同じ秒に続けて実行した場合は連番を付ける. 名前順で新しい方が後ろに来る
        suffix = 0
        while True:
            try:
                archive.mkdir()
                break
            except FileExistsError:
                suffix += 1
                archive = self.rollbacks_root / f"{timestamp}_{suffix}"
        self.current_dir = archive
        return archive

    def is_active(self) -> bool:
        return self.current_dir is not None

    def _ensure_started(self) -> Path:
        if self.current_dir is None:
            return self.start()
        return self.current_dir

    def backup(self, source: Path, relative_path: Path) -> None:
        """対象ファイル/リンクをバックアップする."""

        archive = self._ensure_started()
        destination = archive / relative_path
        destination.parent.mkdir(parents=True, exist_ok=True)

        # symlink の場合はリンク先情報を .link ファイルに保存
        if source.is_symlink():
            link_target = source.readlink()
            info_path = destination.with_name(destination.name + ".link")
            info_path.write_text(str(link_target))
        else:
            shutil.copy2(source, destination)

    def record_created(self, relative_path: Path) -> None:
        """新しく作るリンクを記録する. ロールバック時にこの一覧のリンクを消す."""

        archive = self._ensure_started()
        with (archive / CREATED_LINKS_FILE).open("a", encoding="utf-8") as f:
            f.write(f"{relative_path}\n")
