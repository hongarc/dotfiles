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
              -- Becomes tsserver's --max-old-space-size. V8 lets the heap
              -- grow to near this ceiling before it collects hard, so the
              -- ceiling IS the resting size: at 3072 a slarck-sized program
              -- (2194 files) sat on 2.7 GB while `tsc --extendedDiagnostics`
              -- says it needs 518 MB. Raise only on "out of memory" crashes.
              tsserver = {
                maxTsServerMemory = 1536,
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
