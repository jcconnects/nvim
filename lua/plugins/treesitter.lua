-- plugins
vim.pack.add {
  -- Treesitter parser manager
  'https://github.com/romus204/tree-sitter-manager.nvim',
}

-- options
-- Treesitter: tree-sitter-manager.nvim handles parser install + highlight
-- Bundled parsers (always available): c, lua, markdown, markdown_inline, query, vim, vimdoc
-- Manage parsers with :TSManager (i=install, x=remove, u=update)

-- Go templates (.tmpl): builtin filetype is 'template', but the gotmpl parser is
-- named 'gotmpl'. Two things must line up BEFORE setup():
--   1. resolve the parser for the 'template' filetype
--   2. teach the manager that gotmpl -> filetype 'template', so its FileType
--      highlight autocmd fires on edit (not just in telescope previews, which
--      call vim.treesitter.start() themselves).
vim.treesitter.language.register('gotmpl', 'template')
require('tree-sitter-manager.filetypes').gotmpl = { 'template' }

require('tree-sitter-manager').setup {
  ensure_installed = { 'terraform', 'gotmpl' },
  auto_install = false,
  highlight = true,
}

vim.treesitter.language.register('gherkin', 'cucumber')

vim.filetype.add { extension = { mdx = 'markdown' } }
