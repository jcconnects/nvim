-- plugins
vim.pack.add {
  -- Markdown & notes
  'https://github.com/MeanderingProgrammer/render-markdown.nvim',
  'https://github.com/iamcco/markdown-preview.nvim',
  'https://github.com/epwalsh/obsidian.nvim',
  'https://github.com/tadmccorkle/markdown.nvim',
}

-- options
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
