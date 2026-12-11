# どのマシンでも入れるもの。`make brew` で入れる。
# 会社の tap や社内ツールなど、マシンごとに違うものは ~/.Brewfile_local に書く (make brew が一緒に読む)。
# ライブラリ (依存で入るもの) は書かない。ここには自分で使うコマンドとアプリだけを書く。
# VS Code の拡張機能は VS Code の Settings Sync で同期しているので、ここには書かない。

# ----------------------------------------------------------------------------
# シェル
# ----------------------------------------------------------------------------
brew "zsh"
brew "zinit"          # zsh のプラグイン管理。本体は ~/.zshrc_local で読む
brew "pure"           # プロンプト
brew "fzf"            # Ctrl+R / Ctrl+T / Ctrl+G
brew "tmux"

# ----------------------------------------------------------------------------
# 言語とバージョン管理
# ----------------------------------------------------------------------------
# node, uv, kubectl や、npm で配られている CLI (devcontainer など) は mise で入れる
# (どのマシンでも使うものは source/.config/mise/config.toml、マシンごとのものは
# ~/.config/mise/conf.d/local.toml、プロジェクトごとのものは mise.toml か .tool-versions)
brew "mise"
brew "python"         # dotfiles のインストーラーなど、mise の外で使う Python
brew "go"
brew "golangci-lint"
brew "ruff"

# ----------------------------------------------------------------------------
# 定番の CLI を置き換えるもの
# ----------------------------------------------------------------------------
brew "ripgrep"        # grep。設定は ~/.config/ripgrep/config
brew "fd"             # find。fzf の候補の列挙にも使う
brew "bat"            # cat (色付き)。fzf のプレビューにも使う
brew "eza"            # ls。.aliases で ls を置き換える
brew "git-delta"      # git diff の表示 (colordiff の代わり)

# ----------------------------------------------------------------------------
# Git
# ----------------------------------------------------------------------------
brew "git"
brew "git-lfs"
brew "gh"
brew "ghq"
brew "gibo"
brew "tig"

# ----------------------------------------------------------------------------
# その他の CLI
# ----------------------------------------------------------------------------
brew "coreutils"
brew "jq"
brew "just"
brew "make"           # GNU make (gmake)
brew "neovim"
brew "tree"
brew "watch"
brew "telnet"
brew "rclone"
brew "graphviz"
brew "clang-format"

# ----------------------------------------------------------------------------
# アプリ
# ----------------------------------------------------------------------------
cask "ghostty"
cask "visual-studio-code"
# AI エージェント (Claude Code など) を worktree ごとに並べて動かす IDE。
# 素の "orca" は別物 (plotly のツール) なので、tap 付きの名前で書く。
# tap 全体ではなく、この cask だけを信頼する
tap "stablyai/orca"
cask "stablyai/orca/orca", trusted: true
cask "karabiner-elements"
cask "orbstack"       # Docker Desktop の代わり
cask "clipy"
cask "font-plemol-jp"   # Ghostty で使うフォント
# Retina ではない外部ディスプレイを HiDPI (2 倍) で描かせ、文字のにじみをなくす
cask "betterdisplay"

# ----------------------------------------------------------------------------
# Go のツール
# ----------------------------------------------------------------------------
go "github.com/go-delve/delve/cmd/dlv"
go "golang.org/x/tools/cmd/goimports"
go "golang.org/x/tools/cmd/gonew"
go "golang.org/x/tools/gopls"
go "honnef.co/go/tools/cmd/staticcheck"
