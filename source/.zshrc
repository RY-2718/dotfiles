# ============================================================================
# Zsh Configuration File
# ============================================================================
#
# 概要: 対話セッション開始時に実行される設定
#
# 主な機能:
#   - 高度な履歴管理 (50,000エントリ、重複除去、タイムスタンプ)
#   - fzf統合 (履歴・ファイル・ディレクトリ検索)
#   - 強化された補完システム (メニュー選択、色付き表示)
#   - Zinitによるプラグイン管理 (高速・軽量)
#
# インストール要件:
#   - fzf
#   - Zinit
#
# キーバインド:
#   Ctrl+R: 履歴検索 (fzf)
#   Ctrl+T: ファイル検索 (fzf)
#   Ctrl+G, Alt+C: ディレクトリ検索 + 移動 (fzf)
#   ↑/↓:   部分一致履歴検索 (zsh-history-substring-search)
#   →:     自動提案受け入れ (zsh-autosuggestions)
#
# Authors:
#   Sorin Ionescu <sorin.ionescu@gmail.com> (original template)
# ============================================================================

# History Configuration
export HISTFILE=${HOME}/.zsh_history
export HISTSIZE=50000
export SAVEHIST=50000
setopt hist_ignore_all_dups    # 重複するコマンドを無視
setopt share_history           # セッション間でhistoryを共有
setopt EXTENDED_HISTORY        # タイムスタンプも記録
setopt hist_ignore_space       # スペースで始まるコマンドは記録しない
setopt hist_reduce_blanks      # 余分な空白を削除
setopt hist_no_store           # historyコマンド自体は記録しない
setopt inc_append_history      # コマンド実行後すぐに追記

# ============================================================================
# fzf - Fuzzy Finder Integration
# ============================================================================
#
# fzf 0.48 以降に入っている zsh 連携 (fzf --zsh) を使う。
#   Ctrl+R: 履歴をfuzzy検索
#   Ctrl+T: ファイルをfuzzy検索してコマンドラインに挿入 (内容のプレビュー付き)
#           例: vim <Ctrl+T> → vim path/to/selected/file.txt
#   Ctrl+G, Alt+C: ディレクトリをfuzzy検索してcd移動
#
# zsh-syntax-highlighting より前に定義する。あちらは読み込んだ時点のウィジェットを包むため。
#
if (( $+commands[fzf] )); then
    export FZF_DEFAULT_OPTS='--height=40% --reverse --border'
    export FZF_CTRL_T_OPTS="--walker=file,follow,hidden --preview='head -100 {}'"
    # fd と bat があれば使う。fd は .gitignore に書いたファイルを候補から外し、bat はプレビューに色を付ける
    if (( $+commands[fd] )); then
        export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git'
        export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
        export FZF_ALT_C_COMMAND='fd --type d --hidden --follow --exclude .git'
    fi
    if (( $+commands[bat] )); then
        export FZF_CTRL_T_OPTS="--walker=file,follow,hidden --preview='bat --color=always --style=numbers --line-range=:100 {}'"
    fi
    source <(fzf --zsh)
    # Alt+C は macOS のターミナルで押しにくいので、以前から使っている Ctrl+G にも割り当てる
    bindkey '^G' fzf-cd-widget
else
    echo "🚨 fzfがインストールされていません。高機能な検索のためにインストールを推奨します。"
    echo "インストールコマンド: brew install fzf"
    echo ""
fi

# additional setting
setopt no_beep
setopt nonomatch

# grep color
export GREP_COLORS="mt=34;47"

# mise で入れたツールを、ディレクトリの .tool-versions や mise.toml に合わせて切り替える
if (( $+commands[mise] )); then
    eval "$(mise activate zsh)"
fi

# VS Code をディレクトリのワークスペースファイルと profile で開く。
# 引数が無いか、ディレクトリを1つだけ渡したときは、その直下に *.code-workspace があればそれを開く。
# 開く先のディレクトリで mise が VSCODE_PROFILE を設定していれば、--profile にその値を渡す。
# profile はワークスペースファイルに書けないので、ディレクトリごとの値は mise.toml の [env] に書く。
# 今いるディレクトリではなく開く先のディレクトリの値を使うため、mise env -C で読む。
# それ以外の呼び方はそのまま code に渡す。素の code を使うときは `command code` と書く
code() {
    if (( $# > 1 )) || [[ $# -eq 1 && ! -d $1 ]]; then
        command code "$@"
        return
    fi
    local dir=${1:-.}
    local ws=("$dir"/*.code-workspace(N))
    local profile=
    if (( $+commands[mise] && $+commands[jq] )); then
        profile=$(mise env -C "$dir" --json 2>/dev/null | jq -r '.VSCODE_PROFILE // empty')
    fi
    # zsh は変数展開を単語に分けないので、--profile と値は配列で別々の引数にする
    local opts=()
    [[ -n $profile ]] && opts=(--profile "$profile")
    command code "${opts[@]}" "${ws[1]:-$dir}"
}

# git の diff を delta で表示する。
# .gitconfig の core.pager に書くと delta のないマシンで git が壊れるので、あるときだけ環境変数で指定する
if (( $+commands[delta] )); then
    export GIT_PAGER=delta
fi

# Source local file.
if [[ -s "$HOME/.zshrc_local" ]]; then
    source "$HOME/.zshrc_local"
fi

# Source aliases file
if [[ -s "$HOME/.aliases" ]]; then
    source "$HOME/.aliases"
fi

# 一時作業用コマンド http://bit.ly/22GF66y
tmpspace() {
    (
    d=$(mktemp -d "${TMPDIR:-/tmp}/${1:-tmpspace}.XXXXXXXXXX") && cd "$d" || exit 1
    "$SHELL"
    s=$?
    if [[ $s == 0 ]]; then
        \rm -rf "$d"
    else
        echo "Directory '$d' still exists." >&2
    fi
    exit $s
    )
}

# typoで補完が出てこないのもストレスなのでaliasも作っておくことにした
alias tempspace=tmpspace

# ============================================================================
# 補完システム設定
# ============================================================================
#
# 機能:
#   - メニュー選択補完 (Tab/矢印キーで候補選択)
#   - 大文字小文字を区別しない補完
#   - 色付き補完表示 (ファイルタイプに応じた色分け)
#   - 補完キャッシュによる高速化
#   - プロセス名補完の改善
#
# 使い方:
#   - Tab: 補完開始/次の候補
#   - Shift+Tab: 前の候補
#   - ↑↓←→: 補完メニュー内での移動
#   - Enter: 選択確定
#   - Ctrl+G: 補完キャンセル
#
# compinit 自体は、プラグインが fpath に補完定義を追加した後 (Zinit の節の後) で実行する。

# 基本的な補完設定
zstyle ':completion:*' menu select                    # 補完候補をメニューで選択
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'   # 大文字小文字を区別しない
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS} # ファイル補完に色を付ける
zstyle ':completion:*' group-name ''                  # グループ名を表示しない
zstyle ':completion:*' verbose yes                    # 詳細な補完情報を表示
zstyle ':completion:*:descriptions' format '%B%d%b'   # 説明をボールドで表示
zstyle ':completion:*:warnings' format 'No matches for: %d' # マッチしない場合
zstyle ':completion:*' squeeze-slashes true           # 連続するスラッシュを1つに

# パフォーマンス向上のための補完キャッシュ
zstyle ':completion:*' use-cache yes
zstyle ':completion:*' cache-path ~/.zsh/cache

# プロセス名補完の改善 (kill コマンドなどで便利)
zstyle ':completion:*:processes' command 'ps -eo pid,user,comm'
zstyle ':completion:*:*:kill:*' menu yes select
zstyle ':completion:*:kill:*' force-list always

# ============================================================================
# Zinit - プラグイン管理
# ============================================================================
#
# 導入されるプラグイン:
#   - zsh-autosuggestions: 履歴に基づくコマンド自動提案 (→キーで補完)
#   - zsh-syntax-highlighting: コマンドラインのシンタックスハイライト
#   - zsh-completions: 追加の補完定義
#   - zsh-history-substring-search: 部分文字列での履歴検索 (↑↓キー)
#   - pure: ミニマルなプロンプトテーマ
#     - gcloud がインストールされていればアクティブプロジェクトと configuration 名を右側に表示する
#       (pure 標準の prompt_pure_precustom フックを利用した独自拡張)
#
# 使い方:
#   - →キー: 自動提案を受け入れ
#   - ↑↓キー: 入力中の文字列で履歴を部分検索
#   - コマンド入力中: リアルタイムでシンタックスハイライト
#
# インストール方法:
#   macOS: brew install zinit
#   Ubuntu/Debian: sudo apt install zinit
#   Arch Linux: pacman -S zinit
#   その他: curl -sL https://raw.githubusercontent.com/zdharma-continuum/zinit/HEAD/scripts/install.sh | bash
#
if command -v zinit >/dev/null 2>&1; then
    # プラグインの読み込み
    # zsh-syntax-highlighting と zsh-history-substring-search は、
    # compinit とウィジェット定義を終えた後に読む必要があるので、このファイルの末尾で読む
    zinit light zsh-users/zsh-autosuggestions              # コマンド自動提案
    zinit light zsh-users/zsh-completions                  # 追加補完定義

    # Pureプロンプトテーマの読み込み
    zinit ice pick"async.zsh" src"pure.zsh" # with zsh-async library that's bundled with it.
    zinit light sindresorhus/pure

    # gcloud のアクティブプロジェクトと configuration 名をプロンプトに表示
    # `gcloud config get-value project` は Python 起動を伴い数百msかかるため使わず、
    # configuration ファイルを直接読んでサブプロセスコストを避けている。
    # gcloud は CLOUDSDK_* 環境変数を設定ファイルより優先するので、ここでも環境変数を先に見る。
    # mise の [env] でディレクトリごとに configuration を切り替えたときに、プロンプトの表示を合わせるため。
    if command -v gcloud >/dev/null 2>&1; then
        autoload -Uz add-zsh-hook

        _gcloud_prompt_text=
        _gcloud_prompt_update() {
            local config_dir=${CLOUDSDK_CONFIG:-~/.config/gcloud}
            local active_config=$CLOUDSDK_ACTIVE_CONFIG_NAME
            [[ -z "$active_config" ]] && active_config=$(<$config_dir/active_config) 2>/dev/null
            local project=$CLOUDSDK_CORE_PROJECT
            if [[ -z "$project" && -n "$active_config" ]]; then
                project=$(awk -F'= *' '/^project/{print $2}' \
                    "$config_dir/configurations/config_${active_config}" 2>/dev/null)
            fi
            # 「☁ configuration 名 (プロジェクト)」の形にする。片方しか分からなければ分かる方だけ出す。
            # ただし default にプロジェクトがないときは何も出さない。
            # gcloud を使わないディレクトリでも常に「☁ default」が出てしまうため
            _gcloud_prompt_text=
            if [[ -z "$project" && "$active_config" == default ]]; then
                return
            fi
            if [[ -n "$active_config" && -n "$project" ]]; then
                _gcloud_prompt_text="$active_config ($project)"
            else
                _gcloud_prompt_text=$active_config$project
            fi
        }
        add-zsh-hook precmd _gcloud_prompt_update

        prompt_pure_precustom() {
            [[ -n "$_gcloud_prompt_text" ]] && psvar[23]="☁ $_gcloud_prompt_text"
        }
        zstyle :prompt:pure:custom:suffix color 245
    fi

    # zsh-autosuggestions の設定
    ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=240'              # 薄いグレーで表示
    ZSH_AUTOSUGGEST_STRATEGY=(history completion)        # 履歴と補完から提案

    # pure が用いていない PROMPT を用いて表示をカスタマイズ
    RPROMPT='%F{15}%*%f'

else
    echo "Zinitがインストールされていません。高機能なzsh環境のために導入を推奨します。"
    echo ""
    echo "インストールコマンド:"

    # OS検出してインストールコマンドを表示
    if [[ "$OSTYPE" == "darwin"* ]]; then
        echo "  macOS (Homebrew): brew install zinit"
    elif [[ -f /etc/debian_version ]]; then
        echo "  Ubuntu/Debian: sudo apt update && sudo apt install zinit"
    elif [[ -f /etc/arch-release ]]; then
        echo "  Arch Linux: sudo pacman -S zinit"
    elif [[ -f /etc/redhat-release ]]; then
        echo "  RHEL/CentOS/Fedora: sudo dnf install zinit"
    else
        echo "  その他のLinux: curl -sL https://raw.githubusercontent.com/zdharma-continuum/zinit/HEAD/scripts/install.sh | bash"
    fi

    echo ""
    echo "インストール後、新しいターミナルセッションを開始してください。"
    echo ""
fi

# Neovim があったら使う
if command -v nvim &> /dev/null; then
    alias vim='nvim'
    alias vi='nvim'
fi

# VSCodeの統合シェル用設定
if [[ "$TERM_PROGRAM" == "vscode" ]]; then
    PROMPT='%~ > '
    RPROMPT=''
fi

# プロンプトではカーソルを縦棒にし、コマンドの実行中はブロックに戻す。
# 端末の機能に任せると、Ghostty で直接開いたシェルと tmux の中のシェルで形が揃わないため、zsh 側で決める。
# tmux は、外側の端末が対応していればこのエスケープシーケンスを中継する
_cursor_bar()   { print -n '\e[5 q' }
_cursor_block() { print -n '\e[2 q' }
autoload -Uz add-zsh-hook
add-zsh-hook precmd  _cursor_bar
add-zsh-hook preexec _cursor_block

# Just に移行しよう
make() {
  if [[ -f "Justfile" || -f "justfile" ]]; then
    echo -e "\033[33m⚠ このディレクトリには Justfile があります。just を使いましょう。\033[0m"
  fi
  command make "$@"
}

# ============================================================================
# 補完の初期化
# ============================================================================
#
# プラグインが fpath に補完定義を追加し終えた後で実行する。
# .zcompdump が 24 時間以内に更新されていれば、検査と再生成を省いて起動を速くする。
# そのため新しく入れたコマンドの補完が出ないときは、rm ~/.zcompdump してシェルを開き直す。
#
autoload -Uz compinit
() {
    setopt local_options extended_glob
    local dump=${ZDOTDIR:-$HOME}/.zcompdump
    if [[ -n $dump(#qN.mh-24) ]]; then
        compinit -C -d "$dump"
    else
        compinit -u -d "$dump"
        touch "$dump"
    fi
}

# ============================================================================
# 最後に読むプラグイン
# ============================================================================
#
# zsh-syntax-highlighting は、読み込んだ時点で定義済みのウィジェットを包むので最後に読む。
# zsh-history-substring-search は、zsh-syntax-highlighting の後に読む必要がある。
#
if (( $+functions[zinit] )); then
    # compinit より前に Zinit が預かっていた compdef を適用する
    zinit cdreplay -q

    zinit light zsh-users/zsh-syntax-highlighting          # シンタックスハイライト
    zinit light zsh-users/zsh-history-substring-search     # 履歴のsubstring検索

    # ↑↓キーで入力中の文字列に基づく履歴検索
    bindkey '^[[A' history-substring-search-up    # ↑キー
    bindkey '^[[B' history-substring-search-down  # ↓キー
fi
