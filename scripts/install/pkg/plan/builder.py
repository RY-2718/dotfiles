"""Plan を生成するビルダー."""

from __future__ import annotations

from collections.abc import Iterable
from dataclasses import dataclass, field
from pathlib import Path

from ..state import link_points_into
from .model import ActionType, InstallSpec, Plan, PlanEntry


@dataclass
class PlanBuilder:
    """source directory の内容から Plan を生成するユーティリティ.

    known_links には前回のインストールで張ったリンクの相対パスを渡す。
    source/ から消えたファイルのリンクを PRUNE の対象として見つけるのに使う。
    """

    source_dir: Path
    dest_dir: Path
    known_links: Iterable[Path] = field(default_factory=tuple)

    def build(self) -> Plan:
        source_dir = self.source_dir
        # source directory がないときはどうしようもない
        if not source_dir.exists():
            return Plan(
                entries=[
                    PlanEntry(
                        spec=InstallSpec(source_dir, Path("."), source_dir),
                        action=ActionType.ERROR,
                        message="source directory が存在しません",
                        blocked_reason="source directoryを作成してください",
                    )
                ]
            )

        entries: list[PlanEntry] = []

        # 先にディレクトリを処理しておく（mkdir -p 相当）
        for directory in sorted(p for p in source_dir.rglob("*") if p.is_dir()):
            relative = directory.relative_to(source_dir)
            dest_dir = self.dest_dir / relative
            # 既にディレクトリが存在する場合はスキップ
            if dest_dir.exists() and dest_dir.is_dir():
                continue
            entries.append(
                self._plan_ensure_directory(
                    InstallSpec(
                        source=directory,
                        relative_path=relative,
                        dest=dest_dir,
                    )
                )
            )

        for source in sorted(source_dir.rglob("*")):
            if source.is_dir():
                continue

            # symlink は対応しない
            if source.is_symlink():
                entries.append(self._plan_unsupported_link(source_dir, source))
                continue

            relative = source.relative_to(source_dir)
            dest = self.dest_dir / relative
            spec = InstallSpec(source=source, relative_path=relative, dest=dest)
            entries.append(self._decide_action(spec))

        for relative in self._find_stale_links():
            entries.append(self._plan_prune(relative))

        return Plan(entries=entries)

    def _find_stale_links(self) -> list[Path]:
        """source/ 配下を指しているのにリンク先が消えたリンクを探す.

        前回の記録に加えて、source/ と同じ構成のディレクトリの直下も調べる。
        記録がない初回の実行でも、トップレベルの古いリンクは見つけられるようにするため。
        """
        candidates = {Path(p) for p in self.known_links}

        scan_dirs = [self.dest_dir]
        scan_dirs += [
            self.dest_dir / d.relative_to(self.source_dir)
            for d in self.source_dir.rglob("*")
            if d.is_dir()
        ]
        for directory in scan_dirs:
            if not directory.is_dir() or directory.is_symlink():
                continue
            for child in directory.iterdir():
                if child.is_symlink():
                    candidates.add(child.relative_to(self.dest_dir))

        stale = []
        for relative in sorted(candidates):
            dest = self.dest_dir / relative
            if dest.exists():
                continue
            if link_points_into(dest, self.source_dir):
                stale.append(relative)
        return stale

    def _plan_prune(self, relative: Path) -> PlanEntry:
        """source/ から消えたファイルを指すリンクの削除を計画する."""

        dest = self.dest_dir / relative
        return PlanEntry(
            spec=InstallSpec(source=self.source_dir / relative, relative_path=relative, dest=dest),
            action=ActionType.PRUNE,
            message=f"source/ から消えたファイルへのリンクを削除 (→ {dest.readlink()})",
            needs_confirmation=True,
            needs_backup=True,
        )

    @staticmethod
    def _plan_ensure_directory(spec: InstallSpec) -> PlanEntry:
        """ホーム側ディレクトリの作成を計画する."""

        return PlanEntry(
            spec=spec,
            action=ActionType.ENSURE_DIR,
            message="mkdir -p でディレクトリを作成予定",
        )

    @staticmethod
    def _plan_unsupported_link(source_dir: Path, source: Path) -> PlanEntry:
        """source/ 内のシンボリックリンクに対するエラーを生成."""

        spec = InstallSpec(
            source=source,
            relative_path=source.relative_to(source_dir),
            dest=Path("-"),
        )
        return PlanEntry(
            spec=spec,
            action=ActionType.ERROR,
            message="source/ 内のシンボリックリンクは未対応です",
            blocked_reason="通常ファイルを配置してください",
        )

    @staticmethod
    def _decide_action(spec: InstallSpec) -> PlanEntry:
        """InstallSpec のファイル種別を見て適切なアクションを決定する."""
        dest = spec.dest

        # ファイルもシンボリックリンクも存在しない場合は新規作成
        # exists() はリンク先の存在を見るため、壊れたリンクは exists()=False, is_symlink()=True となる
        if not (dest.exists() or dest.is_symlink()):
            return PlanEntry(
                spec=spec,
                action=ActionType.CREATE,
                message="新規リンクを作成予定",
            )

        if dest.is_symlink():
            try:
                current = dest.resolve()
            except OSError:
                return PlanEntry(
                    spec=spec,
                    action=ActionType.UPDATE,
                    message="壊れたリンクを置き換え",
                    needs_confirmation=True,
                    needs_backup=True,
                )
            if current == spec.source.resolve():
                return PlanEntry(
                    spec=spec,
                    action=ActionType.SKIP,
                    message="既に正しいリンクです",
                )
            return PlanEntry(
                spec=spec,
                action=ActionType.UPDATE,
                message=f"リンク先を {current} から置き換え",
                needs_confirmation=True,
                needs_backup=True,
            )

        if dest.is_file():
            return PlanEntry(
                spec=spec,
                action=ActionType.UPDATE,
                message="既存ファイルをバックアップして上書き",
                needs_confirmation=True,
                needs_backup=True,
            )

        if dest.is_dir():
            return PlanEntry(
                spec=spec,
                action=ActionType.ERROR,
                message="同名のディレクトリが存在するためリンク不可",
                blocked_reason="source/ 側のディレクトリ構成を見直してください",
            )

        return PlanEntry(
            spec=spec,
            action=ActionType.ERROR,
            message="想定外のファイル種別です",
        )
