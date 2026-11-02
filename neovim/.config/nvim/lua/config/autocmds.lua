-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

-- Neovim 0.12 handles OSC 52 natively. Keep the fallback for older versions
-- that expose clipboard requests through TermRequest.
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

-- Embedded terminals consume notifications instead of passing them to Ghostty.
-- Forward only OSC 777 notifications from the managed Claude terminal.
vim.api.nvim_create_autocmd("TermRequest", {
  group = vim.api.nvim_create_augroup("claude_terminal_notifications", { clear = true }),
  desc = "Forward Claude notifications to the outer terminal",
  callback = function(ev)
    local terminal = package.loaded["claudecode.terminal"]
    if not terminal or terminal.get_active_terminal_bufnr() ~= ev.buf then
      return
    end
    local title, body = ev.data.sequence:match("^\027]777;notify;([^;]+);(.*)$")
    if not title then
      return
    end
    -- Render control characters as visible text, never as outer-terminal commands.
    title = vim.fn.strcharpart(vim.fn.strtrans(title), 0, 160)
    body = vim.fn.strcharpart(vim.fn.strtrans(body):gsub(";", " "), 0, 240)
    local sequence = "\027]777;notify;" .. title .. ";" .. body .. "\007"
    if vim.env.TMUX and vim.env.TMUX ~= "" then
      sequence = "\027Ptmux;" .. sequence:gsub("\027", "\027\027") .. "\027\\"
    end
    io.stdout:write(sequence)
    io.stdout:flush()
  end,
})
