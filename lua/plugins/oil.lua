-- plugins
vim.pack.add {
  -- File explorer
  'https://github.com/stevearc/oil.nvim',
}

-- options
require('oil').setup {
  default_file_explorer = true,
  view_options = { show_hidden = true },
  delete_to_trash = false,
  skip_confirm_for_simple_edits = false,
  keymaps = {
    ['<leader>o'] = {
      callback = function()
        local entry = require('oil').get_cursor_entry()
        local dir = require('oil').get_current_dir()
        if entry and dir then
          vim.system { 'open', dir .. entry.name }
        end
      end,
      desc = 'Open file with system app',
    },
  },
}

-- keymaps
vim.keymap.set('n', '<leader>e', '<cmd>Oil<CR>', { desc = 'Open Oil file explorer', silent = true })
vim.keymap.set('n', '<leader>o', '<cmd>Oil<CR>', { desc = 'Open Oil file explorer', silent = true })
