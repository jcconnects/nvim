-- plugins
vim.pack.add {
  'https://github.com/folke/todo-comments.nvim',
}

-- options
require('todo-comments').setup { signs = false }
