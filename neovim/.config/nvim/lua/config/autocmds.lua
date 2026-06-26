-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

-- Handle OSC 52 clipboard writes from :terminal apps (e.g. Claude running in a
-- floating terminal). Neovim 0.12 ships TermRequest handlers for OSC 10/11/133
-- but NOT 52, so a child program's clipboard-copy escape would otherwise be
-- dropped (plain) or printed as literal `52;c;<base64>` text (tmux-wrapped).
-- Decode it and push it into the system clipboard via the configured provider.
vim.api.nvim_create_autocmd("TermRequest", {
  group = vim.api.nvim_create_augroup("osc52_terminal_clipboard", { clear = true }),
  desc = "Route OSC 52 clipboard writes from :terminal to the system clipboard",
  callback = function(ev)
    local b64 = tostring(ev.data.sequence):match("^\027]52;[^;]*;(.*)$")
    if not b64 or b64 == "?" then
      return -- not an OSC 52 write (or it's a read query)
    end
    local ok, decoded = pcall(vim.base64.decode, b64)
    if ok and decoded then
      vim.fn.setreg("+", decoded)
      vim.fn.setreg("*", decoded)
    end
  end,
})
