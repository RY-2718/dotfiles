# PATH の重複を除く。全ての zsh で効かせるため .zshenv に置く
# (tmux やシェルの入れ子で、親から受け継いだ PATH に同じパスが積み重なるのを防ぐ)
typeset -U path PATH

# Source local file.
if [[ -s "$HOME/.zshenv_local" ]]; then
    source "$HOME/.zshenv_local"
fi
