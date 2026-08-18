-- plugins
vim.pack.add {
  'https://github.com/stevearc/conform.nvim',
}

-- options
require('conform').setup {
  notify_on_error = false,
  format_on_save = function(bufnr)
    local disable_filetypes = { c = true, cpp = true }
    if disable_filetypes[vim.bo[bufnr].filetype] then
      return nil
    end
    return { timeout_ms = 5000, lsp_format = 'fallback' }
  end,
  formatters_by_ft = {
    lua = { 'stylua' },
    python = { 'black' },
    yaml = { 'prettier' },
    json = { 'prettier' },
    jsonc = { 'prettier' },
    cucumber = { 'prettier' },
    markdown = { 'prettier' },
  },
  formatters = {
    prettier = { prefer_local = 'node_modules/.bin' },
  },
}
vim.keymap.set('', '<leader>f', function()
  require('conform').format { async = true, lsp_format = 'fallback' }
end, { desc = '[F]ormat buffer' })
