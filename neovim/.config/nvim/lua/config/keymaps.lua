-- Keymaps are automatically loaded on the VeryLazy event
-- Default LazyVim keymaps: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add custom keymaps below

-- =========================================================
-- Colemak Layout Navigation Remapping
-- =========================================================

-- Remap hnei -> hjkl for normal and visual modes
vim.keymap.set({ "n", "v" }, "n", "j") -- Move down
vim.keymap.set({ "n", "v" }, "e", "k") -- Move up
vim.keymap.set({ "n", "v" }, "i", "l") -- Move right
-- h stays the same (move left)

-- Remap Shift + hnei -> Shift + hjkl
vim.keymap.set({ "n", "v" }, "H", "<cmd>bprevious<cr>") -- Previous buffer
vim.keymap.set({ "n", "v" }, "N", "J") -- Move line down
vim.keymap.set({ "n", "v" }, "E", "K") -- Move line up
vim.keymap.set({ "n", "v" }, "I", "<cmd>bnext<cr>") -- Next buffer

-- Remap hjkl -> hnei for consistency
vim.keymap.set({ "n", "v" }, "j", "n") -- Alias j -> n
vim.keymap.set({ "n", "v" }, "k", "e") -- Alias k -> e
vim.keymap.set({ "n", "v" }, "l", "i") -- Alias l -> i
-- h stays the same

-- Remap Shift + hjkl -> Shift + hnei
vim.keymap.set({ "n", "v" }, "J", "N") -- Alias J -> N
vim.keymap.set({ "n", "v" }, "K", "E") -- Alias K -> E
vim.keymap.set({ "n", "v" }, "L", "I") -- Alias L -> I
-- H stays the same

-- =========================================================
-- Window Navigation (Normal + Terminal modes)
-- =========================================================

-- NOTE: <C-i> and <Tab> share the same byte; binding <C-i> here loses the
-- jump-forward action. Accepted trade-off for Colemak window navigation.

-- Normal mode navigation
vim.keymap.set("n", "<C-n>", "<C-w>j", { desc = "Go to Lower Window (alias of <C-j>)", remap = true })
vim.keymap.set("n", "<C-e>", "<C-w>k", { desc = "Go to Upper Window (alias of <C-k>)", remap = true })
vim.keymap.set("n", "<C-i>", "<C-w>l", { desc = "Go to Right Window" })

-- Terminal mode navigation (must exit insert first)
-- NOTE: <C-i> is deliberately NOT bound in terminal mode — it shares a byte with
-- <Tab>, so binding it would swallow Tab inside terminal apps (Claude, shell
-- completion). To go to the right window from a terminal: <C-]> then `i`.
vim.keymap.set("t", "<C-h>", [[<C-\><C-n><C-w>h]], { desc = "Go to Left Window" })
vim.keymap.set("t", "<C-n>", [[<C-\><C-n><C-w>j]], { desc = "Go to Lower Window (alias of <C-j>)" })
vim.keymap.set("t", "<C-e>", [[<C-\><C-n><C-w>k]], { desc = "Go to Upper Window (alias of <C-k>)" })

-- Exit terminal mode to normal mode (keeps <Esc> free for Claude / REPLs)
vim.keymap.set("t", "<C-]>", [[<C-\><C-n>]], { desc = "Exit Terminal Mode" })

-- =========================================================
-- Miscellaneous
-- =========================================================

-- Exit insert mode with 'ne' (Colemak equivalent of 'jk')
vim.keymap.set("i", "ne", "<Esc>", { desc = "Exit Insert Mode" })

-- Scroll down (alias Ctrl+l)
vim.keymap.set("n", "<C-l>", "<C-d>", { desc = "Scroll Down (alias of <C-d>)" })

-- LSP hover on <leader>k (since `K` is remapped to motion above).
vim.keymap.set("n", "<leader>k", function()
  vim.lsp.buf.hover()
end, { desc = "LSP Hover" })
