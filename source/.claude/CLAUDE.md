# CLAUDE.md 個人向けグローバル設定

このファイルは ~/.claude/CLAUDE.md に配置されている、全てのプロジェクトに共通の個人向け設定です。

## トラブルシューティング

トラブルシューティング時にはあらゆるコンポーネントの再起動を影響の小さいものを優先して提案してください。
計算機科学の世界におけるトラブルは往々にしてコンポーネントの再起動によって解決されるためです。

## 一部のコマンドについて

`rm` コマンドは `alias rm='rm -i'` でエイリアスを張っています。
ファイルを消すときは `\rm` で unalias して実行してください。

## 文章の規律

日本語で人間向けの文章（ドキュメント、commit message、PR 説明、issue、
レビューコメント、コードコメント）を書く・直すときは、
`workflow-kit` の `writing` skill を使って規律を読み込んでから書く。

規律の実体は workflow-kit の `references/writing.md` にあり、
https://github.com/RY-2718/claude-code-plugins で管理している。
**このファイルに規律の本文をコピーしない。**

workflow-kit の skill が見つからない場合は、規律を読まずに書き進めず、
dotfiles のリポジトリで `make claude-plugins` を実行してインストールするようユーザーに案内する。
