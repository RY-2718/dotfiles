"""インストール済みリンクの記録.

source/ から消えたファイルのリンクを、次回のインストールで見つけて削除するために使う。
ホーム全体を走査すると遅いので、前回張ったリンクの一覧をファイルに残しておく。
"""

from __future__ import annotations

import json
import os
from collections.abc import Iterable
from dataclasses import dataclass
from pathlib import Path

STATE_VERSION = 1


def link_points_into(link: Path, root: Path) -> bool:
    """link がシンボリックリンクで、リンク先が root 配下を指しているかを返す.

    リンク先が存在するかどうかは問わない。
    """
    if not link.is_symlink():
        return False
    target = Path(os.readlink(link))
    if not target.is_absolute():
        target = link.parent / target
    # リンク先が存在しなくても、途中のディレクトリのシンボリックリンクは解決して比べる
    # (macOS の /var → /private/var のように、同じ場所が別の表記になるため)
    return Path(os.path.realpath(target)).is_relative_to(root.resolve())


@dataclass
class InstallState:
    """前回のインストールで張ったリンクの一覧を読み書きする."""

    path: Path

    def load(self, dest_dir: Path) -> list[Path]:
        """dest_dir に対して記録されたリンクの相対パスを返す.

        記録がない、壊れている、別の dest_dir の記録である場合は空を返す。
        """
        try:
            data = json.loads(self.path.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            return []
        if data.get("version") != STATE_VERSION:
            return []
        if data.get("dest_dir") != str(dest_dir.resolve()):
            return []
        return [Path(p) for p in data.get("links", [])]

    def save(self, dest_dir: Path, source_dir: Path, candidates: Iterable[Path]) -> None:
        """candidates のうち、実際に source_dir を指しているリンクだけを記録する.

        削除を見送った古いリンクも source_dir を指したままなので記録に残り、
        次回また削除候補として表示される。
        """
        links = sorted({str(p) for p in candidates if link_points_into(dest_dir / p, source_dir)})
        data = {
            "version": STATE_VERSION,
            "dest_dir": str(dest_dir.resolve()),
            "links": links,
        }
        self.path.parent.mkdir(parents=True, exist_ok=True)
        self.path.write_text(
            json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
        )
