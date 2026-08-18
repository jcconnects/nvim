-- plugins
vim.pack.add {
  -- Treesitter parser manager
  'https://github.com/romus204/tree-sitter-manager.nvim',
}

-- options
-- Treesitter: tree-sitter-manager.nvim handles parser install + highlight
-- Bundled parsers (always available): c, lua, markdown, markdown_inline, query, vim, vimdoc
-- Manage parsers with :TSManager (i=install, x=remove, u=update)
require('tree-sitter-manager').setup {
  ensure_installed = { 'terraform' },
  auto_install = false,
  highlight = true,
}

vim.treesitter.language.register('gherkin', 'cucumber')

vim.filetype.add { extension = { mdx = 'markdown' } }
