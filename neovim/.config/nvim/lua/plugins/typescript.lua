-- vtsls / TypeScript language server tuning.
-- Goal: keep tsserver RAM in check on large repos. Deep-merged on top of
-- LazyVim's lang.typescript extra (the vtsls defaults live there).
return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        vtsls = {
          settings = {
            typescript = {
              -- Cap the tsserver heap. Without this, tsserver sizes its heap
              -- to a fraction of total system RAM and never gives it back.
              -- 3072 MB is a sane ceiling for big monorepos; drop to 2048 if
              -- you still see pressure, raise if you get "out of memory" crashes.
              tsserver = {
                maxTsServerMemory = 3072,
                experimental = {
                  -- Project-wide diagnostics scans the entire project graph
                  -- (huge RAM/CPU). Off = diagnose only open files.
                  enableProjectDiagnostics = false,
                },
              },
              -- Stop auto-downloading/loading @types for untyped deps. Cuts
              -- memory and the initial indexing storm on first open.
              disableAutomaticTypeAcquisition = true,
            },
          },
        },
      },
    },
  },
}
