-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- Snappier multi-key sequences (e.g. `ne` to escape insert mode).
-- Trade-off: also shortens which-key popup delay for <leader> combos.
vim.opt.timeoutlen = 200

-- Make LazyVim's "root dir" always be Neovim's cwd (where `nvim .` launched),
-- instead of walking up to the nearest .git. This makes terminal (<C-/>),
-- fzf find-files (<leader>ff), grep (<leader>/), and neo-tree all anchor to the
-- launch dir — so `nvim .` in /abc/sfd keeps everything scoped to /abc/sfd,
-- even when sfd is a subfolder of a larger git repo.
vim.g.root_spec = { "cwd" }
