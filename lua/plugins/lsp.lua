-- plugins
vim.pack.add {
  -- LSP
  'https://github.com/folke/lazydev.nvim',
  'https://github.com/neovim/nvim-lspconfig',
  'https://github.com/mason-org/mason.nvim',
  'https://github.com/mason-org/mason-lspconfig.nvim',
  'https://github.com/WhoIsSethDaniel/mason-tool-installer.nvim',
}

-- lazydev (Lua LSP for Neovim config)
require('lazydev').setup {
  library = {
    { path = '${3rd}/luv/library', words = { 'vim%.uv' } },
  },
}

-- LSP
do
  vim.api.nvim_create_autocmd('LspAttach', {
    group = vim.api.nvim_create_augroup('lsp-attach', { clear = true }),
    callback = function(event)
      local map = function(keys, func, desc, mode)
        mode = mode or 'n'
        vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
      end

      map('grn', vim.lsp.buf.rename, '[R]e[n]ame')
      map('gra', vim.lsp.buf.code_action, '[G]oto Code [A]ction', { 'n', 'x' })
      map('grr', require('fzf-lua').lsp_references, '[G]oto [R]eferences')
      map('gri', require('fzf-lua').lsp_implementations, '[G]oto [I]mplementation')
      map('grd', require('fzf-lua').lsp_definitions, '[G]oto [D]efinition')
      map('grD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
      map('gO', require('fzf-lua').lsp_document_symbols, 'Open Document Symbols')
      map('gW', require('fzf-lua').lsp_live_workspace_symbols, 'Open Workspace Symbols')
      map('grt', require('fzf-lua').lsp_typedefs, '[G]oto [T]ype Definition')

      local client = vim.lsp.get_client_by_id(event.data.client_id)
      if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight, event.buf) then
        local highlight_augroup = vim.api.nvim_create_augroup('lsp-highlight', { clear = false })
        vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
          buffer = event.buf,
          group = highlight_augroup,
          callback = vim.lsp.buf.document_highlight,
        })
        vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
          buffer = event.buf,
          group = highlight_augroup,
          callback = vim.lsp.buf.clear_references,
        })
        vim.api.nvim_create_autocmd('LspDetach', {
          group = vim.api.nvim_create_augroup('lsp-detach', { clear = true }),
          callback = function(event2)
            vim.lsp.buf.clear_references()
            vim.api.nvim_clear_autocmds { group = 'lsp-highlight', buffer = event2.buf }
          end,
        })
      end

      if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint, event.buf) then
        map('<leader>th', function()
          vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf })
        end, '[T]oggle Inlay [H]ints')
      end
    end,
  })

  vim.diagnostic.config {
    severity_sort = true,
    float = { border = 'rounded', source = 'if_many' },
    underline = { severity = vim.diagnostic.severity.ERROR },
    signs = vim.g.have_nerd_font and {
      text = {
        [vim.diagnostic.severity.ERROR] = '󰅚 ',
        [vim.diagnostic.severity.WARN] = '󰀪 ',
        [vim.diagnostic.severity.INFO] = '󰋽 ',
        [vim.diagnostic.severity.HINT] = '󰌶 ',
      },
    } or {},
    virtual_text = {
      source = 'if_many',
      spacing = 2,
      format = function(diagnostic)
        return diagnostic.message
      end,
    },
  }

  -- Set capabilities globally for all servers.
  vim.lsp.config('*', { capabilities = require('blink.cmp').get_lsp_capabilities() })

  -- Per-server configs live in the `lsp/` directory (native vim.lsp.config
  -- runtime merge): lsp/lua_ls.lua

  require('mason').setup {}
  require('mason-tool-installer').setup {
    ensure_installed = { 'pyright', 'lua_ls', 'stylua', 'black', 'flake8', 'prettier', 'yamllint', 'terraformls', 'gopls' },
  }
  -- mason-lspconfig auto-calls vim.lsp.enable() for all mason-installed servers.
  require('mason-lspconfig').setup { automatic_enable = true }

  -- gopls: attach to Go-template files too. Our .tmpl files open as the builtin
  -- 'template' filetype (see plugins/treesitter.lua), which isn't in gopls'
  -- default filetypes { go, gomod, gowork, gotmpl }. Setting `filetypes` in
  -- lsp/gopls.lua does NOT work — nvim-lspconfig ships its own lsp/gopls.lua on
  -- the runtimepath and its `filetypes` list clobbers ours. So append here,
  -- after everything else has registered, merging onto the resolved list.
  do
    local ft = vim.lsp.config.gopls.filetypes or { 'go', 'gomod', 'gowork', 'gotmpl' }
    if not vim.tbl_contains(ft, 'template') then
      table.insert(ft, 'template')
      vim.lsp.config('gopls', { filetypes = ft })
    end
  end
end
