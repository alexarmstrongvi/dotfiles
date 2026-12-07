Git workflow
============
vim-fugitive and vim-rhubarb are the git submodules in `vim/pack/myplugins/opt`,
shared by Vim and Neovim. Fugitive does repo-level work; gitsigns only does what
needs a normal buffer (gutter, hunk nav, stage/reset from the file, blame line).
All maps live under `<leader>g` (which-key shows them). Lowercase = everyday or
narrow scope, uppercase = wider or heavier variant.

| Key | Action |
|---|---|
| `]h` `[h` | Next / previous hunk |
| `<leader>gs` / `gr` | Stage / reset hunk (visual: selected lines). Reset is undoable with `u` |
| `<leader>gS` / `gR` | Stage buffer / reset buffer (confirm) |
| `<leader>gh` | Preview hunk |
| `<leader>gB` | Blame line |
| `<leader>gq` | All hunks (against the current base) to quickfix |
| `<leader>gg` | `:Git` status. `=` inline diff, `-` stage/unstage file or hunk (visual: lines), `X` discard (confirm) |
| `<leader>gd` | Side-by-side diff of file vs index |
| `<leader>gD` | `:Git diff` unstaged (read-only view; stage from `gg` or the file) |
| `<leader>gH` | `:Git diff HEAD` everything since HEAD |
| `<leader>gM` | `:Git diff <base>...` the PR (base from `gh pr view`, else asked) |
| `<leader>gm` | Toggle gutter / hunk base between index and the PR merge-base |
| `<leader>gc` / `gC` | Commit / amend (confirm if HEAD is already on a remote) |
| `<leader>gf` | `git fetch --all --prune` |
| `<leader>gp` | Pull: stash tracked changes, pull, pop |
| `<leader>gP` / `gF` | Push / force push with lease (confirm) |
| `<leader>go` | `:GBrowse` (file, or selection) on GitHub |
| `<leader>gb` | Branch picker: `<CR>` stash-wrapped switch, `<C-d>` delete, `<C-t>` track, `<C-r>` rebase, `<C-a>` create |
| `<leader>gz` | Stash picker: `<CR>` view diff, `<C-p>` pop, `<C-d>` drop (confirm) |
| `<leader>gl` / `gL` | Log / log of this file |
| `<leader>gv` | PR picker (`gh`): `<CR>` stash-wrapped checkout, `<C-o>` browser |

`:GitResetHard [target]` runs `git reset --hard` after a confirm.

Safe pull / switch / PR checkout stash tracked changes as `TMP <op> <worktree>@<branch>`
(stashes are shared by all worktrees of a repo), run the command, then pop it.
- Leftover TMP stashes are shown in the statusline (`stash: TMP xN`) and
  trigger an "OK to continue?" prompt before the next safe operation.
- If the command fails cleanly (offline, branch checked out in another worktree)
  the changes are restored. If the command or the pop conflicts, the stash is
  kept, conflicted files go to quickfix and `:Git` opens.
- Untracked and ignored files are never stashed.

Fugitive status-buffer keys for rewriting commits (these bypass the amend confirm):
`ca`/`ce`/`cw` amend / amend without editing / reword the last commit, `cf`/`cF`
make a `fixup!` commit for the commit under the cursor (`cF` also autosquashes),
`rf` autosquash rebase, `rw` reword an older commit, `ri` interactive rebase.
