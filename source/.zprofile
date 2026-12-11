# Homebrew の PATH などを通す。どのマシンでも要るので、マシンごとの設定より先に読む
# (Apple Silicon は /opt/homebrew、Intel Mac は /usr/local、Linux は /home/linuxbrew)
for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    if [[ -x "$_brew" ]]; then
        eval "$("$_brew" shellenv)"
        break
    fi
done
unset _brew

# mise で入れたツールの shims を PATH に通す。
# 対話シェルでは .zshrc の `mise activate` が上書きするが、VS Code などが起こすログインシェルのためにここでも通す
if (( $+commands[mise] )); then
    eval "$(mise activate zsh --shims)"
fi

# go install で入れたコマンド (Brewfile の go "..." も含む) の置き場。
# `go env GOPATH` は呼ぶたびに go を起動するので、go と同じ既定値を自分で組み立てる
if (( $+commands[go] )); then
    path+=("${GOBIN:-${GOPATH:-$HOME/go}/bin}")
fi

# ripgrep の設定ファイル
export RIPGREP_CONFIG_PATH="$HOME/.config/ripgrep/config"

# Source local file.
if [[ -s "$HOME/.zprofile_local" ]]; then
    source "$HOME/.zprofile_local"
fi

# 個人のスクリプト置き場を最優先にする
if [[ -d "$HOME/bin" ]]; then
    path=("$HOME/bin" $path)
fi
