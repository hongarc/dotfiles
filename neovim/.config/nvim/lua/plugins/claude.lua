return {
  "coder/claudecode.nvim",
  dependencies = { "folke/snacks.nvim" },
  opts = {
    -- Nvim runs under tmux, so Claude sees $TMUX and wraps clipboard OSC 52 in
    -- tmux passthrough (\ePtmux;…). But its real parent is this nvim :terminal,
    -- which doesn't speak that wrapper — so the payload leaks as literal
    -- `52;c;<base64>` text instead of copying. Blank out $TMUX/$TMUX_PANE for
    -- the Claude process so it emits PLAIN OSC 52 for Neovim's clipboard provider.
    -- config/autocmds.lua forwards its plain OSC 777 notifications to Ghostty.
    env = {
      TMUX = "",
      TMUX_PANE = "",
    },

    -- Float Claude in a near-fullscreen popup so it feels like its own app.
    terminal = {
      ---@module "snacks"
      ---@type snacks.win.Config|{}
      snacks_win_opts = {
        position = "float",
        width = 0.95,
        height = 0.95,
        border = "rounded",
        backdrop = 80,
        -- catppuccin's transparent integration sets SnacksNormal bg=NONE, which
        -- makes the Claude terminal buffer render unpainted cells as pure black.
        -- Force this window's Normal to the solid float bg (Frappé mantle), so
        -- title/border (FloatTitle/FloatBorder) match the body instead of going transparent.
        wo = {
          winhighlight = "Normal:NormalFloat,NormalNC:NormalFloat",
        },
        keys = {
          claude_hide = {
            "<C-,>",
            function(self) self:hide() end,
            mode = { "t", "n" },
            desc = "Hide Claude",
          },
        },
      },
    },

    -- Push diffs out of the editing tab so Claude stays foregrounded.
    diff_opts = {
      open_in_new_tab = true,
      keep_terminal_focus = true,
      hide_terminal_in_new_tab = true,
    },
  },
  keys = {
    { "<C-,>", "<cmd>ClaudeCodeFocus<cr>", mode = { "n", "x" }, desc = "Claude Code" },
  },
}
