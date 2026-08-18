-- plugins
vim.pack.add {
  -- Fuzzy finder
  'https://github.com/ibhagwan/fzf-lua',
  { src = 'https://github.com/nvim-tree/nvim-web-devicons', name = 'nvim-web-devicons' },
}

-- options
do
  local fzf = require 'fzf-lua'
  fzf.setup {
    'default-title',
    files = {
      hidden = true,
      no_ignore = false,
    },
    grep = {
      hidden = true,
      rg_glob = true,
    },
    defaults = {
      file_ignore_patterns = { '%.git/', 'node_modules/', '%.venv/', 'venv/', 'build/', 'dist/' },
    },
  }
  fzf.register_ui_select()

  vim.keymap.set('n', '<leader>sh', fzf.helptags, { desc = '[S]earch [H]elp' })
  vim.keymap.set('n', '<leader>sk', fzf.keymaps, { desc = '[S]earch [K]eymaps' })
  vim.keymap.set('n', '<leader>sf', fzf.files, { desc = '[S]earch [F]iles' })
  vim.keymap.set('n', '<leader>ss', fzf.builtin, { desc = '[S]earch [S]elect Picker' })
  vim.keymap.set('n', '<leader>sw', fzf.grep_cword, { desc = '[S]earch current [W]ord' })
  vim.keymap.set('n', '<leader>sg', function()
    fzf.live_grep { no_ignore = true, hidden = true }
  end, { desc = '[S]earch by [G]rep' })
  vim.keymap.set('n', '<leader>sd', fzf.diagnostics_document, { desc = '[S]earch [D]iagnostics' })
  vim.keymap.set('n', '<leader>sr', fzf.resume, { desc = '[S]earch [R]esume' })
  vim.keymap.set('n', '<leader>s.', fzf.oldfiles, { desc = '[S]earch Recent Files ("." for repeat)' })
  vim.keymap.set('n', '<leader><leader>', fzf.buffers, { desc = '[ ] Find existing buffers' })
  vim.keymap.set('n', '<leader>/', function()
    fzf.lgrep_curbuf()
  end, { desc = '[/] Fuzzily search in current buffer' })
  vim.keymap.set('n', '<leader>s/', function()
    fzf.live_grep { resume = false, search_paths = vim.tbl_map(vim.api.nvim_buf_get_name, vim.api.nvim_list_bufs()) }
  end, { desc = '[S]earch [/] in Open Files' })
  vim.keymap.set('n', '<leader>sn', function()
    fzf.files { cwd = vim.fn.stdpath 'config' }
  end, { desc = '[S]earch [N]eovim files' })
end
