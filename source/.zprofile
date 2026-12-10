# Homebrew の PATH などを通す。どのマシンでも要るので、マシンごとの設定より先に読む
# (Apple Silicon は /opt/homebrew、Intel Mac は /usr/local、Linux は /home/linuxbrew)
for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    if [[ -x "$_brew" ]]; then
        eval "$("$_brew" shellenv)"
        break
    fi
done
unset _brew

# Source local file.
if [[ -s "$HOME/.zprofile_local" ]]; then
    source "$HOME/.zprofile_local"
fi

# 個人のスクリプト置き場を最優先にする
if [[ -d "$HOME/bin" ]]; then
    path=("$HOME/bin" $path)
fi
