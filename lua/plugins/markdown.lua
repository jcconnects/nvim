-- plugins
vim.pack.add {
  -- Markdown & notes
  'https://github.com/MeanderingProgrammer/render-markdown.nvim',
  'https://github.com/selimacerbas/mdkite.nvim',
  'https://github.com/selimacerbas/kitehost.nvim',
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

    -- Toggle mdkite live preview in the browser.
    vim.keymap.set('n', '<leader>mp', '<cmd>MdKite toggle<cr>', { desc = '[M]arkdown [P]review' })
  end,
})
