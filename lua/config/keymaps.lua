-- Keymaps
vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>')
vim.keymap.set('n', '<leader>q', vim.diagnostic.setloclist, { desc = 'Open diagnostic [Q]uickfix list' })
vim.keymap.set('n', '<leader>td', function()
  local on = not vim.diagnostic.is_enabled()
  vim.diagnostic.enable(on)
  vim.notify('Diagnostics ' .. (on and 'enabled' or 'disabled'), vim.log.levels.INFO)
end, { desc = '[T]oggle [D]iagnostics' })
vim.keymap.set('n', '<leader>rr', function()
  vim.cmd('source ' .. vim.fn.stdpath 'config' .. '/init.lua')
  vim.notify('Neovim config reloaded!', vim.log.levels.INFO)
end, { desc = '[R]eload Neovim config' })
vim.keymap.set('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })

-- Terminal toggle
local term_buf = -1
local term_win = -1
local function toggle_terminal()
  if vim.api.nvim_win_is_valid(term_win) then
    vim.api.nvim_win_hide(term_win)
    term_win = -1
  elseif vim.api.nvim_buf_is_valid(term_buf) then
    vim.cmd 'botright 15split'
    term_win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_buf(term_win, term_buf)
    vim.cmd 'startinsert'
  else
    vim.cmd 'botright 15split | terminal'
    term_buf = vim.api.nvim_get_current_buf()
    term_win = vim.api.nvim_get_current_win()
    vim.cmd 'startinsert'
  end
end
vim.keymap.set({ 'n', 't' }, '<C-\\>', toggle_terminal, { desc = 'Toggle terminal' })

vim.keymap.set('n', '<C-h>', '<C-w><C-h>', { desc = 'Move focus to the left window' })
vim.keymap.set('n', '<C-l>', '<C-w><C-l>', { desc = 'Move focus to the right window' })
vim.keymap.set('n', '<C-j>', '<C-w><C-j>', { desc = 'Move focus to the lower window' })
vim.keymap.set('n', '<C-k>', '<C-w><C-k>', { desc = 'Move focus to the upper window' })
vim.keymap.set('n', '<C-S-h>', '<C-w>H', { desc = 'Move window to the left' })
vim.keymap.set('n', '<C-S-l>', '<C-w>L', { desc = 'Move window to the right' })
vim.keymap.set('n', '<C-S-j>', '<C-w>J', { desc = 'Move window to the lower' })
vim.keymap.set('n', '<C-S-k>', '<C-w>K', { desc = 'Move window to the upper' })
vim.keymap.set('n', '<leader>yp', function()
  local path = vim.fn.expand '%:p'
  vim.fn.setreg('+', path)
  vim.notify('Copied: ' .. path)
end, { desc = '[Y]ank file [p]ath' })
vim.keymap.set('v', '<leader>yp', function()
  local path = vim.fn.expand '%:p'
  local start_line = vim.fn.line 'v'
  local end_line = vim.fn.line '.'
  if start_line > end_line then
    start_line, end_line = end_line, start_line
  end
  local ref = start_line == end_line and string.format('@%s:%d', path, start_line) or string.format('@%s:%d-%d', path, start_line, end_line)
  vim.fn.setreg('+', ref)
  vim.notify('Copied: ' .. ref)
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<Esc>', true, false, true), 'n', false)
end, { desc = '[Y]ank file [p]ath with line range' })

-- Convert a git remote (ssh or https) into an https web base URL, e.g.
-- git@github.com:user/repo.git -> https://github.com/user/repo
local function remote_to_web(remote)
  remote = remote:gsub('%.git$', '')
  -- scp-style ssh: git@host:owner/repo
  local host, owner_repo = remote:match '^[%w%-%.]+@([^:]+):(.+)$'
  if host then
    return 'https://' .. host .. '/' .. owner_repo
  end
  -- ssh:// or https:// URL: strip scheme and any user@ / port
  local rest = remote:match '^%w+://(.+)$'
  if rest then
    rest = rest:gsub('^[^@/]+@', '') -- drop user@
    local h, path = rest:match '^([^/:]+):?%d*/(.+)$'
    if h then
      return 'https://' .. h .. '/' .. path
    end
  end
  return nil
end

-- Yank the git remote (GitHub-style) URL for the current file to the clipboard.
-- Builds the URL locally from git data (no network / no `gh`), so it is instant.
-- `permalink` pins the URL to the current commit SHA instead of the branch.
-- `range` (a {start, end} pair) anchors the URL to those lines.
local function yank_git_url(permalink, range)
  local path = vim.fn.expand '%:p'
  if path == '' then
    vim.notify('No file in this buffer', vim.log.levels.WARN)
    return
  end
  local dir = vim.fn.fnamemodify(path, ':h')

  -- One git process: toplevel, remote URL, and the ref (SHA or branch), newline-separated.
  local ref_cmd = permalink and 'git rev-parse HEAD' or 'git symbolic-ref --quiet --short HEAD || git rev-parse HEAD'
  local res = vim
    .system({ 'sh', '-c', 'git rev-parse --show-toplevel && git remote get-url origin && ' .. ref_cmd }, { cwd = dir, text = true })
    :wait()
  if res.code ~= 0 then
    vim.notify('Not a git repo, or no `origin` remote', vim.log.levels.WARN)
    return
  end
  local root, remote, ref = res.stdout:match '^(.-)\n(.-)\n(.-)%s*$'
  local base = remote and remote_to_web(vim.trim(remote))
  if not base then
    vim.notify('Unsupported remote URL: ' .. tostring(remote), vim.log.levels.WARN)
    return
  end

  local rel = path:sub(#root + 2) -- strip "root/" prefix
  local url = string.format('%s/blob/%s/%s', base, ref, rel)
  if range then
    local s, e = range[1], range[2]
    if s > e then
      s, e = e, s
    end
    url = url .. (s == e and string.format('#L%d', s) or string.format('#L%d-L%d', s, e))
  end

  vim.fn.setreg('+', url)
  vim.notify('Copied: ' .. url)
end

vim.keymap.set('n', '<leader>yg', function()
  yank_git_url(false)
end, { desc = '[Y]ank [g]it URL (branch)' })
vim.keymap.set('n', '<leader>yG', function()
  yank_git_url(true)
end, { desc = '[Y]ank [G]it URL (permalink)' })
vim.keymap.set('v', '<leader>yg', function()
  yank_git_url(false, { vim.fn.line 'v', vim.fn.line '.' })
end, { desc = '[Y]ank [g]it URL (branch, range)' })
vim.keymap.set('v', '<leader>yG', function()
  yank_git_url(true, { vim.fn.line 'v', vim.fn.line '.' })
end, { desc = '[Y]ank [G]it URL (permalink, range)' })
