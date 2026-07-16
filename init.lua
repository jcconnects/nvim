vim.g.mapleader = ' '
vim.g.maplocalleader = ' '
vim.g.have_nerd_font = true

-- Options
vim.o.number = true
vim.o.relativenumber = true
vim.o.mouse = 'a'
vim.o.showmode = false
vim.schedule(function()
  vim.o.clipboard = 'unnamedplus'
end)
vim.o.breakindent = true
vim.o.undofile = true
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.signcolumn = 'yes'
vim.o.updatetime = 250
vim.o.timeoutlen = 300
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.tabstop = 2
vim.o.shiftwidth = 2
vim.o.expandtab = true
vim.o.softtabstop = 2
vim.o.list = true
vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }
vim.o.inccommand = 'split'
vim.o.cursorline = true
vim.o.scrolloff = 10
vim.o.confirm = true
vim.o.foldmethod = 'expr'
vim.o.foldexpr = 'v:lua.vim.treesitter.foldexpr()'
vim.o.foldlevel = 99
vim.o.foldlevelstart = 99
vim.o.foldenable = true
vim.opt.diffopt:append { 'linematch:60', 'algorithm:histogram', 'indent-heuristic' }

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

-- Autocommands
vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking (copying) text',
  group = vim.api.nvim_create_augroup('highlight-yank', { clear = true }),
  callback = function()
    vim.hl.on_yank()
  end,
})

-- Built-in UI (Neovim 0.12+): eliminates "Press ENTER" prompts, floating messages
require('vim._core.ui2').enable { enable = true }

-- Plugins (vim.pack built-in, Neovim 0.12+)
-- Update: :lua vim.pack.update()  |  Lockfile: nvim-pack-lock.json
vim.pack.add({
  -- Core utilities
  'https://github.com/NMAC427/guess-indent.nvim',
  'https://github.com/nvim-lua/plenary.nvim',

  -- Treesitter parser manager
  'https://github.com/romus204/tree-sitter-manager.nvim',

  -- Git signs in gutter
  'https://github.com/lewis6991/gitsigns.nvim',

  -- Git integration
  'https://github.com/tpope/vim-fugitive',
  'https://github.com/sindrets/diffview.nvim',

  -- Keybind hints
  'https://github.com/folke/which-key.nvim',

  -- Fuzzy finder
  'https://github.com/ibhagwan/fzf-lua',
  { src = 'https://github.com/nvim-tree/nvim-web-devicons', name = 'nvim-web-devicons' },

  -- LSP
  'https://github.com/folke/lazydev.nvim',
  'https://github.com/neovim/nvim-lspconfig',
  'https://github.com/mason-org/mason.nvim',
  'https://github.com/mason-org/mason-lspconfig.nvim',
  'https://github.com/WhoIsSethDaniel/mason-tool-installer.nvim',

  -- Completion & snippets
  { src = 'https://github.com/saghen/blink.cmp', version = 'v1.10.2' },
  { src = 'https://github.com/L3MON4D3/LuaSnip', version = 'v2.5.0' },

  -- Formatting & linting
  'https://github.com/stevearc/conform.nvim',
  'https://github.com/mfussenegger/nvim-lint',

  -- Colorscheme
  'https://github.com/folke/tokyonight.nvim',

  -- Misc
  'https://github.com/folke/todo-comments.nvim',
  'https://github.com/echasnovski/mini.nvim',

  -- LaTeX
  'https://github.com/lervag/vimtex',

  -- Markdown & notes
  'https://github.com/MeanderingProgrammer/render-markdown.nvim',
  'https://github.com/iamcco/markdown-preview.nvim',
  'https://github.com/epwalsh/obsidian.nvim',
  'https://github.com/tadmccorkle/markdown.nvim',

  -- File explorer
  'https://github.com/stevearc/oil.nvim',
}, { load = true })

vim.loader.enable()

-- guess-indent
require('guess-indent').setup {}

-- gitsigns
require('gitsigns').setup {
  signs = {
    add = { text = '\u{2590}' }, -- ▏
    change = { text = '\u{2590}' }, -- ▐
    delete = { text = '\u{2590}' }, -- ◦
    topdelete = { text = '\u{25e6}' }, -- ◦
    changedelete = { text = '\u{25cf}' }, -- ●
    untracked = { text = '\u{25cb}' }, -- ○
  },
  signcolumn = true,
  current_line_blame = false,
  word_diff = false,
  diff_opts = { algorithm = 'histogram', linematch = 60, indent_heuristic = true },
}

vim.keymap.set('n', ']h', function()
  require('gitsigns').nav_hunk 'next'
end, { desc = 'Next git hunk' })
vim.keymap.set('n', '[h', function()
  require('gitsigns').nav_hunk 'prev'
end, { desc = 'Previous git hunk' })
vim.keymap.set('n', '<leader>hs', function()
  require('gitsigns').stage_hunk()
end, { desc = 'Stage hunk' })
vim.keymap.set('n', '<leader>hr', function()
  require('gitsigns').reset_hunk()
end, { desc = 'Reset hunk' })
vim.keymap.set('n', '<leader>hp', function()
  require('gitsigns').preview_hunk()
end, { desc = 'Preview hunk' })
vim.keymap.set('n', '<leader>hb', function()
  require('gitsigns').blame_line { full = true }
end, { desc = 'Blame line' })
vim.keymap.set('n', '<leader>hB', function()
  require('gitsigns').toggle_current_line_blame()
end, { desc = 'Toggle inline blame' })
vim.keymap.set('n', '<leader>hd', function()
  require('gitsigns').diffthis()
end, { desc = 'Diff this' })

-- fugitive
vim.keymap.set('n', '<leader>gs', '<cmd>Git<CR>', { desc = '[G]it [S]tatus' })
vim.keymap.set('n', '<leader>gd', '<cmd>Gdiffsplit<CR>', { desc = '[G]it [D]iff split' })
vim.keymap.set('n', '<leader>gb', '<cmd>Git blame<CR>', { desc = '[G]it [B]lame' })
vim.keymap.set('n', '<leader>gl', '<cmd>Git log --oneline<CR>', { desc = '[G]it [L]og' })
vim.keymap.set('n', '<leader>gp', '<cmd>Git push<CR>', { desc = '[G]it [P]ush' })
vim.keymap.set('n', '<leader>gP', '<cmd>Git pull<CR>', { desc = '[G]it [P]ull' })
vim.keymap.set('n', '<leader>gc', '<cmd>Git commit<CR>', { desc = '[G]it [C]ommit' })
vim.keymap.set('n', '<leader>ga', '<cmd>Git add %<CR>', { desc = '[G]it [A]dd current file' })
vim.keymap.set('n', '<leader>gw', '<cmd>Gwrite<CR>', { desc = '[G]it [W]rite (stage & save)' })
vim.keymap.set('n', '<leader>ge', '<cmd>Gedit<CR>', { desc = '[G]it [E]dit (index version)' })

-- diffview
require('diffview').setup {
  enhanced_diff_hl = true,
  view = {
    default = { layout = 'diff2_horizontal' },
    merge_tool = { layout = 'diff3_mixed' },
    file_history = { layout = 'diff2_horizontal' },
  },
}
vim.keymap.set('n', '<leader>gv', '<cmd>DiffviewOpen<CR>', { desc = '[G]it [V]iew diff' })
vim.keymap.set('n', '<leader>gV', '<cmd>DiffviewClose<CR>', { desc = '[G]it [V]iew close' })
vim.keymap.set('n', '<leader>gh', '<cmd>DiffviewFileHistory %<CR>', { desc = '[G]it file [H]istory' })
vim.keymap.set('n', '<leader>gH', '<cmd>DiffviewFileHistory<CR>', { desc = '[G]it repo [H]istory' })

-- which-key
require('which-key').setup {
  delay = 0,
  icons = {
    mappings = vim.g.have_nerd_font,
    keys = vim.g.have_nerd_font and {} or {
      Up = '<Up> ',
      Down = '<Down> ',
      Left = '<Left> ',
      Right = '<Right> ',
      C = '<C-…> ',
      M = '<M-…> ',
      D = '<D-…> ',
      S = '<S-…> ',
      CR = '<CR> ',
      Esc = '<Esc> ',
      ScrollWheelDown = '<ScrollWheelDown> ',
      ScrollWheelUp = '<ScrollWheelUp> ',
      NL = '<NL> ',
      BS = '<BS> ',
      Space = '<Space> ',
      Tab = '<Tab> ',
      F1 = '<F1>',
      F2 = '<F2>',
      F3 = '<F3>',
      F4 = '<F4>',
      F5 = '<F5>',
      F6 = '<F6>',
      F7 = '<F7>',
      F8 = '<F8>',
      F9 = '<F9>',
      F10 = '<F10>',
      F11 = '<F11>',
      F12 = '<F12>',
    },
  },
  spec = {
    { '<leader>s', group = '[S]earch' },
    { '<leader>t', group = '[T]oggle' },
    { '<leader>h', group = 'Git [H]unk', mode = { 'n', 'v' } },
    { '<leader>g', group = '[G]it' },
    { '<leader>l', group = '[L]aTeX / LTeX' },
  },
}

-- fzf-lua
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

-- lazydev (Lua LSP for Neovim config)
require('lazydev').setup {
  library = {
    { path = '${3rd}/luv/library', words = { 'vim%.uv' } },
  },
}

-- LSP
do
  vim.api.nvim_create_autocmd('LspAttach', {
    group = vim.api.nvim_create_augroup('lsp-attach', { clear = true }),
    callback = function(event)
      local map = function(keys, func, desc, mode)
        mode = mode or 'n'
        vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
      end

      map('grn', vim.lsp.buf.rename, '[R]e[n]ame')
      map('gra', vim.lsp.buf.code_action, '[G]oto Code [A]ction', { 'n', 'x' })
      map('grr', require('fzf-lua').lsp_references, '[G]oto [R]eferences')
      map('gri', require('fzf-lua').lsp_implementations, '[G]oto [I]mplementation')
      map('grd', require('fzf-lua').lsp_definitions, '[G]oto [D]efinition')
      map('grD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
      map('gO', require('fzf-lua').lsp_document_symbols, 'Open Document Symbols')
      map('gW', require('fzf-lua').lsp_live_workspace_symbols, 'Open Workspace Symbols')
      map('grt', require('fzf-lua').lsp_typedefs, '[G]oto [T]ype Definition')

      local client = vim.lsp.get_client_by_id(event.data.client_id)
      if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight, event.buf) then
        local highlight_augroup = vim.api.nvim_create_augroup('lsp-highlight', { clear = false })
        vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
          buffer = event.buf,
          group = highlight_augroup,
          callback = vim.lsp.buf.document_highlight,
        })
        vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
          buffer = event.buf,
          group = highlight_augroup,
          callback = vim.lsp.buf.clear_references,
        })
        vim.api.nvim_create_autocmd('LspDetach', {
          group = vim.api.nvim_create_augroup('lsp-detach', { clear = true }),
          callback = function(event2)
            vim.lsp.buf.clear_references()
            vim.api.nvim_clear_autocmds { group = 'lsp-highlight', buffer = event2.buf }
          end,
        })
      end

      if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint, event.buf) then
        map('<leader>th', function()
          vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf })
        end, '[T]oggle Inlay [H]ints')
      end
    end,
  })

  vim.diagnostic.config {
    severity_sort = true,
    float = { border = 'rounded', source = 'if_many' },
    underline = { severity = vim.diagnostic.severity.ERROR },
    signs = vim.g.have_nerd_font and {
      text = {
        [vim.diagnostic.severity.ERROR] = '󰅚 ',
        [vim.diagnostic.severity.WARN] = '󰀪 ',
        [vim.diagnostic.severity.INFO] = '󰋽 ',
        [vim.diagnostic.severity.HINT] = '󰌶 ',
      },
    } or {},
    virtual_text = {
      source = 'if_many',
      spacing = 2,
      format = function(diagnostic)
        return diagnostic.message
      end,
    },
  }

  -- Set capabilities globally for all servers.
  vim.lsp.config('*', { capabilities = require('blink.cmp').get_lsp_capabilities() })

  vim.lsp.config('lua_ls', {
    settings = {
      Lua = { completion = { callSnippet = 'Replace' } },
    },
  })

  local function ltex_project_settings()
    local cwd = vim.fn.getcwd()
    local cfg_path = cwd .. '/.ltex.json'
    if vim.fn.filereadable(cfg_path) == 0 then
      return {}
    end
    local ok, content = pcall(vim.fn.readfile, cfg_path)
    if not ok then
      return {}
    end
    local decoded_ok, decoded = pcall(vim.json.decode, table.concat(content, '\n'))
    if not decoded_ok or type(decoded) ~= 'table' then
      return {}
    end
    return decoded
  end

  vim.lsp.config('ltex_plus', {
    filetypes = { 'tex', 'latex', 'bib', 'plaintex', 'markdown', 'rst', 'org' },
    settings = {
      ltex = vim.tbl_deep_extend('force', {
        language = 'pt-BR',
        additionalRules = {
          enablePickyRules = true,
          motherTongue = 'pt-BR',
        },
      }, ltex_project_settings()),
    },
  })

  require('mason').setup {}
  require('mason-tool-installer').setup {
    ensure_installed = { 'pyright', 'lua_ls', 'stylua', 'black', 'flake8', 'prettier', 'yamllint' },
  }
  -- mason-lspconfig auto-calls vim.lsp.enable() for all mason-installed servers.
  require('mason-lspconfig').setup { automatic_enable = true }

  -- ltex_plus (grammar/spell, brew PATH) is OFF by default.
  -- Toggle on demand with <leader>lt in tex/markdown/etc. buffers.
end

-- conform (autoformat)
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

-- nvim-lint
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

-- blink.cmp (autocompletion)
require('blink.cmp').setup {
  keymap = { preset = 'default' },
  appearance = { nerd_font_variant = 'mono' },
  completion = {
    documentation = { auto_show = false, auto_show_delay_ms = 500 },
  },
  sources = {
    default = { 'lsp', 'path', 'snippets', 'lazydev' },
    providers = {
      lazydev = { module = 'lazydev.integrations.blink', score_offset = 100 },
    },
  },
  snippets = { preset = 'luasnip' },
  fuzzy = { implementation = 'lua' },
  signature = { enabled = true },
}

-- tokyonight colorscheme
require('tokyonight').setup {
  styles = { comments = { italic = false } },
}
vim.cmd.colorscheme 'tokyonight-night'
vim.api.nvim_set_hl(0, 'GitSignsAdd', { fg = '#9ece6a' })

-- todo-comments
require('todo-comments').setup { signs = false }

-- mini.nvim
do
  require('mini.ai').setup { n_lines = 500 }
  require('mini.surround').setup()
  local statusline = require 'mini.statusline'
  statusline.setup { use_icons = vim.g.have_nerd_font }
  ---@diagnostic disable-next-line: duplicate-set-field
  statusline.section_location = function()
    return '%2l:%-2v'
  end
end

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

-- vimtex (globals must be set before plugin loads)
vim.g.vimtex_syntax_enabled = 0 -- Treesitter handles syntax; silence startup warning
vim.g.vimtex_view_method = 'general'
vim.g.vimtex_compiler_method = 'latexmk'
vim.g.vimtex_compiler_latexmk = {
  build_dir = 'build',
  callback = 1,
  continuous = 1,
  executable = 'latexmk',
  hooks = {},
}
vim.g.vimtex_syntax_conceal = {
  accents = 1,
  ligatures = 1,
  cites = 1,
  fancy = 1,
  spacing = 0,
  greek = 1,
  math_bounds = 1,
  math_delimiters = 1,
  math_fracs = 1,
  math_super_sub = 1,
  math_symbols = 1,
  sections = 0,
  styles = 1,
}
vim.keymap.set('n', '<leader>ll', '<cmd>VimtexCompile<CR>', { desc = '[L]aTeX [L]ive compile' })
vim.keymap.set('n', '<leader>lv', '<cmd>VimtexView<CR>', { desc = '[L]aTeX [V]iew PDF' })
vim.keymap.set('n', '<leader>ls', '<cmd>VimtexStop<CR>', { desc = '[L]aTeX [S]top compilation' })
vim.keymap.set('n', '<leader>lc', '<cmd>VimtexClean<CR>', { desc = '[L]aTeX [C]lean auxiliary files' })
vim.keymap.set('n', '<leader>le', '<cmd>VimtexErrors<CR>', { desc = '[L]aTeX show [E]rrors' })

-- LTeX project dictionary helpers
do
  local function find_repo_root(start)
    return vim.fs.root(start or 0, { '.ltex.json', '.ltex', '.git' })
  end

  local function add_words_to_dict(words)
    local root = find_repo_root(vim.api.nvim_buf_get_name(0))
    if not root then
      vim.notify('LTeX dict: repo root not found (.ltex / scripts / .git)', vim.log.levels.WARN)
      return
    end
    local script = root .. '/scripts/add-words.sh'
    if vim.fn.executable(script) == 0 then
      vim.notify('LTeX dict: ' .. script .. ' not found or not executable', vim.log.levels.WARN)
      return
    end
    local cmd = { script }
    vim.list_extend(cmd, words)
    local result = vim.system(cmd, { cwd = root, text = true }):wait()
    if result.code ~= 0 then
      vim.notify('LTeX dict add failed:\n' .. (result.stderr or ''), vim.log.levels.ERROR)
      return
    end
    vim.notify('LTeX dict: added ' .. table.concat(words, ', '), vim.log.levels.INFO)
    for _, client in ipairs(vim.lsp.get_clients { name = 'ltex_plus' }) do
      client:stop()
    end
    vim.defer_fn(function()
      vim.cmd 'edit'
    end, 300)
  end

  local function get_visual_selection()
    local s_start = vim.fn.getpos "'<"
    local s_end = vim.fn.getpos "'>"
    local lines = vim.api.nvim_buf_get_text(0, s_start[2] - 1, s_start[3] - 1, s_end[2] - 1, s_end[3], {})
    return table.concat(lines, ' ')
  end

  local ltex_ft = { 'tex', 'latex', 'plaintex', 'bib', 'markdown', 'rst', 'org' }
  vim.api.nvim_create_autocmd('FileType', {
    pattern = ltex_ft,
    callback = function(args)
      vim.keymap.set('n', '<leader>la', function()
        local word = vim.fn.expand '<cword>'
        if word == '' then
          vim.notify('LTeX dict: no word under cursor', vim.log.levels.WARN)
          return
        end
        add_words_to_dict { word }
      end, { buffer = args.buf, desc = 'LTeX [A]dd word under cursor to dict' })

      vim.keymap.set('v', '<leader>la', function()
        vim.cmd 'normal! \27' -- exit visual to populate '< '>
        local sel = get_visual_selection()
        if sel == '' then
          return
        end
        local words = {}
        for w in sel:gmatch '%S+' do
          table.insert(words, w)
        end
        if #words == 0 then
          return
        end
        add_words_to_dict(words)
      end, { buffer = args.buf, desc = 'LTeX [A]dd selection to dict' })

      vim.keymap.set('n', '<leader>lA', function()
        vim.ui.input({ prompt = 'Add word(s) to LTeX dict: ' }, function(input)
          if not input or input == '' then
            return
          end
          local words = {}
          for w in input:gmatch '%S+' do
            table.insert(words, w)
          end
          add_words_to_dict(words)
        end)
      end, { buffer = args.buf, desc = 'LTeX [A]dd word(s) via prompt' })

      vim.keymap.set('n', '<leader>lt', function()
        local clients = vim.lsp.get_clients { name = 'ltex_plus' }
        if #clients > 0 then
          for _, client in ipairs(clients) do
            client:stop()
          end
          vim.notify('LTeX: grammar/spell check OFF', vim.log.levels.INFO)
        elseif vim.fn.executable 'ltex-ls-plus' == 1 then
          vim.lsp.enable 'ltex_plus'
          vim.cmd 'edit' -- re-trigger LspAttach for current buffer
          vim.notify('LTeX: grammar/spell check ON', vim.log.levels.INFO)
        else
          vim.notify('LTeX: ltex-ls-plus not found in PATH', vim.log.levels.WARN)
        end
      end, { buffer = args.buf, desc = 'LTeX [T]oggle grammar/spell check' })
    end,
  })
end

-- render-markdown: configured eagerly so it is OFF before any markdown buffer
-- attaches (setting this in the lazy FileType autocmd renders once first, which
-- desyncs the toggle state). Toggle on demand with <leader>tm.
require('render-markdown').setup { enabled = false }
vim.keymap.set('n', '<leader>tm', '<cmd>RenderMarkdown toggle<cr>', { desc = '[T]oggle [M]arkdown rendering' })

-- Markdown plugins (lazy-loaded on FileType markdown)
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'markdown',
  once = true,
  callback = function()
    -- markdown-preview: install binary if missing; preview opens only on
    -- :MarkdownPreview (<leader>mp), never automatically.
    if vim.fn.executable(vim.fn.stdpath 'data' .. '/nvim/site/pack/core/opt/markdown-preview.nvim/app/bin/markdown-preview-darwin') == 0 then
      vim.call('mkdp#util#install', true)
    end

    require('obsidian').setup {
      workspaces = {
        {
          name = 'personal',
          path = "/Users/jcconnects/Library/Mobile Documents/iCloud~md~obsidian/Documents/JC's Personal Vault",
        },
        {
          name = 'logosophy',
          path = "/Users/jcconnects/Library/Mobile Documents/iCloud~md~obsidian/Documents/JC's Logosophy Vault",
        },
      },
    }

    require('markdown').setup {
      mappings = {
        inline_surround_toggle = false,
        inline_surround_toggle_line = false,
        inline_surround_delete = false,
        inline_surround_change = false,
        link_add = 'gla',
        link_follow = 'gx',
        go_curr_heading = false,
        go_parent_heading = false,
        go_next_heading = false,
        go_prev_heading = false,
      },
    }

    -- Open markdown-preview in the browser.
    vim.keymap.set('n', '<leader>mp', '<cmd>MarkdownPreview<cr>', { desc = '[M]arkdown [P]review' })
  end,
})

-- oil.nvim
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
vim.keymap.set('n', '<leader>e', '<cmd>Oil<CR>', { desc = 'Open Oil file explorer', silent = true })
vim.keymap.set('n', '<leader>o', '<cmd>Oil<CR>', { desc = 'Open Oil file explorer', silent = true })

-- vim: ts=2 sts=2 sw=2 et
