" Vim と共通の設定は ~/.vimrc に書き、ここには Neovim だけの設定を書く。
" SSH 先など Neovim がない環境でも、同じ操作感の Vim を使えるようにするため。
if filereadable(expand('~/.vimrc'))
  source ~/.vimrc
endif
