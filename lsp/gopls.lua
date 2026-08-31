return {
  settings = {
    gopls = {
      -- Turn on gopls' template mode (off by default: Go templates have no
      -- canonical extension). Values are extensions WITHOUT the leading dot.
      -- Gives live parse-error diagnostics + completion/jump-to-def in {{ }}.
      -- Note: default {{ }} delimiters only. The 'template' filetype is added to
      -- gopls' filetypes in plugins/lsp.lua (a filetypes key here gets clobbered
      -- by nvim-lspconfig's own lsp/gopls.lua on the runtimepath).
      templateExtensions = { 'tmpl', 'gotmpl' },
      hints = {
        rangeVariableTypes = true,
        parameterNames = true,
        constantValues = true,
        assignVariableTypes = true,
        compositeLiteralFields = true,
        compositeLiteralTypes = true,
        functionTypeParameters = true,
      },
      codelenses = {
        references = true,
        implementations = true,
        gc_details = true,
        run_govulncheck = true,
        test = true,
        generate = true,
      },
      completeUnimported = true,
      analyses = {
        unusedparams = true,
      },
    },
  },
}
