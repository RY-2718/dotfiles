# Python 3.10 以降を探して使う。
# 初期化直後の Mac では brew shellenv が効く前で、PATH の先頭が macOS の Python 3.9 (/usr/bin/python3) になるため、
# PATH の python3 だけでなく Homebrew の Python も候補にする。PYTHON=... で上書きもできる。
PYTHON ?= $(shell for p in python3 /opt/homebrew/bin/python3 /usr/local/bin/python3; do \
	if command -v $$p >/dev/null 2>&1 && $$p -c 'import sys; sys.exit(sys.version_info < (3, 10))' 2>/dev/null; then \
		command -v $$p; break; \
	fi; done)

.PHONY: check-python help test test-verbose install dry-run rollback clean lint format check claude-plugins brew karabiner

# デフォルトターゲット: ヘルプを表示
help:
	@echo "利用可能なコマンド:"
	@echo "  make test          - テストを実行"
	@echo "  make test-v        - 詳細表示でテストを実行"
	@echo "  make install       - dotfilesをインストール"
	@echo "  make brew          - Brewfile (と ~/.Brewfile_local) のパッケージを入れる"
	@echo "  make karabiner     - ~/.config/karabiner を dotfiles の karabiner/ にリンクする"
	@echo "  make dry-run       - インストールのプレビュー"
	@echo "  make rollback      - 最新のバックアップからロールバック"
	@echo "  make claude-plugins - Claude Code のプラグインをインストール"
	@echo "  make lint          - コードの静的解析（ruff）"
	@echo "  make format        - コードフォーマット（ruff）"
	@echo "  make check         - lint + format確認"
	@echo "  make clean         - 一時ファイルを削除"

# テスト実行
test: check-python
	@$(PYTHON) -m unittest discover -s scripts/install/tests

# 詳細表示でテスト実行
test-v: check-python
	@$(PYTHON) -m unittest discover -s scripts/install/tests -v

# dotfilesインストール
# Karabiner の設定はディレクトリごとリンクする必要があり install.py では扱えないので、続けて make karabiner を実行する。
# Karabiner-Elements が入っていないマシン (Linux など) では飛ばす
install: check-python
	@$(PYTHON) install.py
	@if [ -d /Applications/Karabiner-Elements.app ]; then \
		$(MAKE) --no-print-directory karabiner; \
	fi

# Homebrew のパッケージを入れる
# 共通の Brewfile と、マシンごとの ~/.Brewfile_local (あれば) の両方を入れる
brew:
	@if ! command -v brew >/dev/null 2>&1; then \
		echo "brew がありません。https://brew.sh の手順で入れてください。"; \
		exit 1; \
	fi
	brew bundle --file=Brewfile
	@if [ -f "$$HOME/.Brewfile_local" ]; then \
		brew bundle --file="$$HOME/.Brewfile_local"; \
	fi

# Karabiner-Elements の設定を dotfiles の karabiner/ にリンクする。
# karabiner.json だけをリンクすると、Karabiner が変更を検知できず設定を読み直さないので、ディレクトリごとリンクする
# (https://karabiner-elements.pqrs.org/docs/manual/misc/configuration-file-path/)。
# install.py はファイル単位でリンクを張るので、ここで別に扱う。
# 既に実ディレクトリがあれば、消さずに karabiner.bak-<日時> へ移してからリンクする。
# リンクした後は、Karabiner が新しい場所の karabiner.json を見張るよう再起動する。
# サービス名はバージョンで変わる (Karabiner-Elements 17 では末尾に -v3 が付く) ので、決め打ちせずに探す
karabiner:
	@if [ -L "$(HOME)/.config/karabiner" ]; then \
		echo "~/.config/karabiner は既にリンクです"; \
	else \
		if [ -e "$(HOME)/.config/karabiner" ]; then \
			mv "$(HOME)/.config/karabiner" "$(HOME)/.config/karabiner.bak-$$(date +%Y%m%d%H%M%S)"; \
		fi; \
		mkdir -p "$(HOME)/.config"; \
		ln -s "$(CURDIR)/karabiner" "$(HOME)/.config/karabiner"; \
		service=$$(launchctl list | awk '/org\.pqrs\.service\.agent\.Karabiner-Console-User-Server/ {print $$3; exit}'); \
		if [ -n "$$service" ]; then \
			launchctl kickstart -k gui/$$(id -u)/$$service; \
		else \
			echo "Karabiner のサービスが見つかりません。Karabiner-Elements を起動し直してください"; \
		fi; \
		echo "~/.config/karabiner をリンクしました"; \
	fi

# ドライラン
dry-run: check-python
	@$(PYTHON) install.py --dry-run

# ロールバック
rollback: check-python
	@$(PYTHON) install.py --rollback

# Claude Code のプラグインをインストール
# CLAUDE.md が参照している skill を提供するプラグインを入れる。インストール済みなら何もしない。
# install.py に含めないのは、claude が入っていないマシンでも make install を通すため。
claude-plugins:
	@if ! command -v claude >/dev/null 2>&1; then \
		echo "claude がインストールされていません。"; \
		exit 1; \
	fi
	claude plugin marketplace add RY-2718/claude-code-plugins
	claude plugin install workflow-kit@ry2718-plugins

# コードの静的解析
lint:
	@if command -v ruff >/dev/null 2>&1; then \
		ruff check scripts/ install.py; \
	else \
		echo "ruffがインストールされていません。"; \
		echo "インストール: pipx install ruff または pip3 install ruff"; \
	fi

# コードフォーマット
format:
	@if command -v ruff >/dev/null 2>&1; then \
		ruff check --fix scripts/ install.py && \
		ruff format scripts/ install.py; \
	else \
		echo "ruffがインストールされていません。"; \
		echo "インストール: pipx install ruff または pip3 install ruff"; \
	fi

# コードフォーマット確認（変更なし）
format-check:
	@if command -v ruff >/dev/null 2>&1; then \
		ruff format --check scripts/ install.py; \
	else \
		echo "ruffがインストールされていません。"; \
	fi

# lint + format確認
check: lint format-check
	@echo "✓ コードチェック完了"

# 一時ファイルを削除
clean:
	@find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
	@find . -type f -name "*.pyc" -delete 2>/dev/null || true
	@find . -type f -name "*.pyo" -delete 2>/dev/null || true
	@find . -type d -name "*.egg-info" -exec rm -rf {} + 2>/dev/null || true
	@rm -f install.log 2>/dev/null || true
	@echo "✓ クリーンアップ完了"

# Python 3.10 以降が見つからなければ、入れ方を示して止める
check-python:
	@if [ -z "$(PYTHON)" ]; then \
		echo "Python 3.10 以降が見つかりません。brew install python を実行してください。"; \
		exit 1; \
	fi
