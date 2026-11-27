"""マシンごとの設定ファイルを用意する.

~/.gitconfig_local は source/ で管理せず、マシンごとに手で作る。
ないと git は個人用の名前とアドレスを黙って使うので、会社のマシンで作り忘れても気づけない。
そのためインストールの最後に、ないときだけ作るかどうかを聞く。
"""

from __future__ import annotations

from pathlib import Path
from typing import Any

GITCONFIG_LOCAL = ".gitconfig_local"

# 断ったときに作るファイルの中身. 次回のインストールで同じことを聞かないために置く
_PERSONAL_CONTENT = """\
# このマシンは個人用の名前とアドレス (~/.gitconfig_private) をそのまま使う。
# 会社のマシンなどで変えたい場合は、ここに [user] を書く。
"""

_WORK_TEMPLATE = """\
# このマシンだけの git の設定。~/.gitconfig から include される
[user]
\tname = {name}
\temail = {email}
"""


def ensure_gitconfig_local(dest_dir: Path, ui: Any, logger: Any, *, interactive: bool) -> None:
    """~/.gitconfig_local がなければ、作るかどうかを聞いて作る.

    interactive が False (--force やドライラン) のときは、ないことを知らせるだけにする。
    """
    path = dest_dir / GITCONFIG_LOCAL
    if path.exists() or path.is_symlink():
        return

    if not interactive:
        logger.warning(
            f"~/{GITCONFIG_LOCAL} がありません。git は個人用の名前とアドレスを使います。"
            "会社のマシンなら、確認ありで install.py を実行して作ってください"
        )
        return

    print()
    print(f"~/{GITCONFIG_LOCAL} がありません。")
    print("このままだと、git はどのリポジトリでも個人用の名前とアドレスでコミットします。")
    if not ui.confirm(
        "このマシンでは別の名前とアドレス (会社用など) を使いますか?", default_yes=False
    ):
        path.write_text(_PERSONAL_CONTENT, encoding="utf-8")
        logger.info(f"~/{GITCONFIG_LOCAL} を個人用のデフォルトのまま作成しました")
        return

    name = ui.ask("user.name")
    email = ui.ask("user.email")
    if not name or not email or "@" not in email:
        # 中途半端な内容で作ると次回から聞かれなくなるので、何も作らずに終える
        logger.warning(f"入力が不足しているため ~/{GITCONFIG_LOCAL} は作成しませんでした")
        return

    path.write_text(_WORK_TEMPLATE.format(name=name, email=email), encoding="utf-8")
    logger.success(
        f"~/{GITCONFIG_LOCAL} を作成しました。社内ホストの pushInsteadOf などは手で追記してください"
    )
