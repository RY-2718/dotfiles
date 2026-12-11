# Dotfiles

個人的な開発環境設定ファイル（dotfiles）の管理リポジトリ

## クイックスタート

```bash
# インストール
make install

# プレビュー（実際には変更しない）
make dry-run

# テスト実行
make test
```

### 新しい Mac に入れる

初期化した直後は `brew shellenv` が効いておらず、`python3` が macOS の Python 3.9 になる。
`make` は Homebrew の Python を探して使うので、Homebrew さえ入っていればこの順で進められる。

```bash
# 1. Homebrew を入れる (https://brew.sh)
# 2. マシンごとの設定 (~/.zshrc_local, ~/.zprofile_local, ~/.gitconfig_local, ~/.Brewfile_local,
#    ~/.config/mise/conf.d/local.toml) を置く
make brew       # Brewfile と ~/.Brewfile_local のパッケージを入れる (python もここで入る)
make install    # source/ をホームディレクトリにリンクする
                # Karabiner-Elements が入っていれば ~/.config/karabiner も karabiner/ にリンクする
mise install    # ~/.config/mise/config.toml (source/ からリンクしたもの) と conf.d/local.toml のツールを入れる
```

### すべてのコマンド

```bash
make help           # 利用可能なコマンドを表示
make install        # dotfilesをインストール
make brew           # Brewfile のパッケージを入れる
make karabiner      # Karabiner-Elements の設定をリンクする
make dry-run        # 変更内容をプレビュー
make rollback       # バックアップから復元
make claude-plugins # Claude Code のプラグインをインストール（make install の後に実行）
make test           # テストを実行
make test-v         # 詳細表示でテストを実行
make coverage       # カバレッジ測定
make clean          # 一時ファイルを削除
```

### 直接実行する場合

```bash
python3 install.py              # インストール
python3 install.py --dry-run    # 変更内容をプレビュー
python3 install.py --force      # 確認なしで実行
python3 install.py --rollback   # バックアップから復元
python3 install.py --help       # ヘルプ表示
```

## 前提条件

### Python 3.10+

このプロジェクトはPython 3.10以降を必要とします。

**推奨**: Homebrew経由でPythonをインストール

```bash
# Python 3をインストール（最新版）
brew install python3

# またはバージョン指定
brew install python@3.13

# リンクを作成
brew link python@3.13

# 確認
python3 --version  # Python 3.13.x になること
which python3      # /opt/homebrew/bin/python3 になること
```

⚠️ macOSシステムのPython (`/usr/bin/python3`) はPython 3.9で古いため非推奨

### zsh のプラグイン

`.zshrc` は [Zinit](https://github.com/zdharma-continuum/zinit) でプラグインを読み込みます。
Zinit 本体の読み込み（`source /opt/homebrew/opt/zinit/zinit.zsh` など）は、マシンごとに `~/.zshrc_local` に書きます。

```bash
brew install zinit fzf
```

### git の名前とアドレス

`source/.gitconfig` は、デフォルトで個人用の名前とアドレス（`source/.gitconfig_private`）を使います。
会社のマシンでは `~/.gitconfig_local` に会社用の `[user]` と社内ホスト向けの設定を書きます。
`~/.gitconfig_local` がなければ、`make install` の最後に作るかどうかを聞かれます。

## 開発

### 必要なツール（オプション）

すべて標準ライブラリのみで動作します。コードフォーマット・リントには：

```bash
# ruff（推奨）
pipx install ruff
```

### テスト実行

```bash
make test           # 簡易表示
make test-v         # 詳細表示
```

### コードフォーマットとリント

ruffがインストールされている場合：

```bash
make format         # ruffでフォーマット
make lint           # ruffでチェック
make check          # lint + format確認
```

## 構成

- `source/` - ホームディレクトリにシンボリックリンクされる設定ファイル
- `scripts/` - インストールスクリプトとテスト
- `rollbacks/` - バックアップ。上書き・削除したファイルと、新しく作ったリンクの一覧を実行ごとに残す
- `.install-state.json` - 前回のインストールで張ったリンクの一覧。source/ から消えたファイルのリンクを、次回のインストールで削除候補として見つけるのに使う
- `vscode/` - プロジェクトごとにコピーして使う VS Code 用のファイル。インストールでは配置されない
  - `markdown-light.css`：Markdown プレビューの見た目。`markdown.styles` はワークスペースからの相対パスしか効かないので、使いたいプロジェクトにコピーし、ワークスペースの設定の `markdown.styles` でそのパスを指定する
