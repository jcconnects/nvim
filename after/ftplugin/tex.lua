vim.keymap.set({ 'n', 'v' }, 'j', 'gj', { buffer = true, silent = true })
vim.keymap.set({ 'n', 'v' }, 'k', 'gk', { buffer = true, silent = true })

-- tsi: wrap word/selection in \textit{}
vim.keymap.set('n', 'tsi', function()
  vim.fn['vimtex#cmd#create']('textit', 0)
end, { buffer = true, desc = 'Wrap in \\textit{}' })
vim.keymap.set('v', 'tsi', function()
  vim.fn['vimtex#cmd#create']('textit', 1)
end, { buffer = true, desc = 'Wrap selection in \\textit{}' })
