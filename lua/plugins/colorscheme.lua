-- plugins
vim.pack.add {
  'https://github.com/folke/tokyonight.nvim',
}

-- options
require('tokyonight').setup {
  styles = { comments = { italic = false } },
}
vim.cmd.colorscheme 'tokyonight-night'
vim.api.nvim_set_hl(0, 'GitSignsAdd', { fg = '#9ece6a' })
