-- plugins
vim.pack.add {
  'https://github.com/mfussenegger/nvim-lint',
}

-- options
local lint = require 'lint'
lint.linters_by_ft = {
  python = { 'flake8' },
  yaml = { 'yamllint' },
}

vim.api.nvim_create_autocmd({ 'BufWritePost', 'BufEnter', 'InsertLeave' }, {
  callback = function()
    -- Run flake8 from the buffer's project root so it finds .flake8 /
    -- pyproject.toml regardless of nvim's cwd. This nvim-lint version expects
    -- `cwd` to be a string, so compute it per-buffer right before linting.
    lint.linters.flake8.cwd = vim.fs.root(0, { '.flake8', 'setup.cfg', 'tox.ini', 'pyproject.toml', '.git' })
    lint.try_lint()
  end,
})
