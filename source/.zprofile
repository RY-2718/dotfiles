# Source local file.
if [[ -s "$HOME/.zprofile_local" ]]; then
    source "$HOME/.zprofile_local"
fi

# 個人のスクリプト置き場を最優先にする
if [[ -d "$HOME/bin" ]]; then
    path=("$HOME/bin" $path)
fi
