_Custom maps and plugin commands only. Leader = space._

## Git
- `<leader>dv` toggle diffview (opens on uncommitted changes)
- `<leader>dd` diff picker: unpushed, since branching off origin/main (or a picked branch), last commit, pick a commit, file/repo history
  - Inside: `Tab`/`S-Tab` next/prev file, `-` stage/unstage, `g?` help
  - Merge conflicts (3-way): `<leader>co/ct/cb` ours/theirs/base, `]x`/`[x` next/prev, `dx` delete region
- `<leader>gw` switch worktree (repoints open panes; diffs follow)
- `<leader>gb` blame (gitsigns)
- `<leader>lg` lazygit (`ctrl+c` to exit)

## Find / edit
- `<leader>fd` find files, `<leader>fi` incl. ignored, `<leader>rg` live grep
  - In telescope (normal mode): `<leader>sv`/`<leader>sh` open in split
- `<leader>fm` format, `<leader>ca` code actions
- `gd` declaration, `gD` definition, `gr` references, `gu` jump back
- `<leader>y` yank to clipboard

## Windows / panes
- `ctrl+n` neo-tree, `<leader>tt` floating terminal
- `<leader>sv`/`<leader>sh` split current file
- `alt+hjkl` move between windows, `alt+HJKL` resize
- `ctrl+y`/`ctrl+h` half page up/down (centered)
- `:qq` = `:qa`, `:qqq` = `:qa!`

## Diagnostics
- `<leader>xx` diagnostics (trouble), `<leader>xw` this buffer only

## Sessions
- `<leader>ss` session picker; `:AutoSession save [name]`
  - `nvim` restores the cwd session; `nvim <path>` opens without one

## Maintenance
- `:Lazy` plugins, `:Mason` LSPs, `:LspInfo`, `:checkhealth`
- `:TSUpdate` after reinstalling nvim, `:TSInstall <lang>` for new languages
- lazy.nvim specs: prefer `opts = {}` over `config` ([why](https://lazy.folke.io/spec#spec-setup))
- Weird terminal key behavior: `:echo getcharstr()` then press the combo
