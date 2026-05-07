-- Enable conceallevel for obsidian plugin
vim.opt_local.conceallevel = 2

vim.keymap.set({ 'n', 'v' }, 'j', 'gj', { buffer = true, silent = true })
vim.keymap.set({ 'n', 'v' }, 'k', 'gk', { buffer = true, silent = true })
