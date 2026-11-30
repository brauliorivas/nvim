local function select_terminal()
  local terminals = require('toggleterm.terminal').get_all()
  if #terminals == 0 then
    vim.notify('No ToggleTerm terminals yet')
    return
  end

  local actions = require('telescope.actions')
  local action_state = require('telescope.actions.state')
  local set_preview_buffer = require('telescope.utils').win_set_buf_noautocmd
  local api = vim.api

  require('telescope.pickers').new({}, {
    prompt_title = 'Terminals',
    finder = require('telescope.finders').new_table({
      results = terminals,
      entry_maker = function(term)
        local title = term.bufnr and api.nvim_buf_is_valid(term.bufnr) and vim.b[term.bufnr].term_title
        local label = term.display_name or (title and title ~= '' and title) or term.cmd or vim.o.shell
        local display = ('%d: %s'):format(term.id, label)
        return { value = term, display = display, ordinal = display }
      end,
    }),
    sorter = require('telescope.config').values.generic_sorter({}),
    previewer = require('telescope.previewers').new({
      title = 'Terminal output',
      preview_fn = function(self, entry, status)
        local preview = status.layout.preview
        local bufnr = entry.value.bufnr
        self.state.winid = preview.winid
        self.state.scratch_bufnr = preview.bufnr

        if not bufnr or not api.nvim_buf_is_loaded(bufnr) then
          bufnr = preview.bufnr
          api.nvim_buf_set_lines(bufnr, 0, -1, false, { 'No terminal output' })
        end

        -- Display the terminal buffer directly so Neovim can render its ANSI colors.
        set_preview_buffer(preview.winid, bufnr)
        api.nvim_win_set_cursor(preview.winid, { api.nvim_buf_line_count(bufnr), 0 })
      end,
      teardown = function(self)
        local winid = self.state and self.state.winid
        if not winid or not api.nvim_win_is_valid(winid) then return end
        if vim.bo[api.nvim_win_get_buf(winid)].buftype ~= 'terminal' then return end

        -- Telescope deletes the buffer displayed in its preview window on close.
        local scratch_bufnr = self.state.scratch_bufnr
        if not api.nvim_buf_is_loaded(scratch_bufnr) then
          scratch_bufnr = api.nvim_create_buf(false, true)
        end
        set_preview_buffer(winid, scratch_bufnr)
      end,
      scroll_fn = function(self, direction)
        local winid = self.state and self.state.winid
        if not winid or not api.nvim_win_is_valid(winid) then return end

        api.nvim_win_call(winid, function()
          local key = direction > 0 and '\5' or '\25'
          vim.cmd.normal({ args = { math.abs(direction) .. key }, bang = true })
        end)
      end,
      scroll_horizontal_fn = function(self, direction)
        local winid = self.state and self.state.winid
        if not winid or not api.nvim_win_is_valid(winid) then return end

        api.nvim_win_call(winid, function()
          local key = direction > 0 and 'zl' or 'zh'
          vim.cmd.normal({ args = { math.abs(direction) .. key }, bang = true })
        end)
      end,
    }),
    attach_mappings = function(prompt_bufnr)
      actions.select_default:replace(function()
        local entry = action_state.get_selected_entry()
        actions.close(prompt_bufnr)
        if not entry then return end

        local term = entry.value
        if term:is_open() then
          term:focus()
        else
          term:open()
        end
      end)
      return true
    end,
  }):find()
end

return {
  'akinsho/toggleterm.nvim',
  opts = {
    open_mapping = [[<M-t>]],
    on_open = function(term)
      if term.direction == 'vertical' then
        vim.wo[term.window].winfixwidth = false
      elseif term.direction == 'horizontal' then
        vim.wo[term.window].winfixheight = false
      end
    end,
  },
  config = function(_, opts)
    require('toggleterm').setup(opts)

    vim.api.nvim_create_autocmd('TermOpen', {
      pattern = 'term://*',
      callback = function()
        local opts = { buffer = 0 }

        vim.keymap.set('t', '<C-x>', [[<C-\><C-n>]], opts)
        vim.keymap.set('t', '<C-h>', [[<Cmd>wincmd h<CR>]], opts)
        vim.keymap.set('t', '<C-j>', [[<Cmd>wincmd j<CR>]], opts)
        vim.keymap.set('t', '<C-k>', [[<Cmd>wincmd k<CR>]], opts)
        vim.keymap.set('t', '<C-w>', [[<C-\><C-n><C-w>]], opts)
      end,
    })
  end,
  keys = {
    { '<leader>tf', '<cmd>TermNew direction=float<CR>', desc = 'Terminal float' },
    { '<leader>tv', '<cmd>TermNew direction=vertical<CR>', desc = 'Terminal vertical' },
    { '<leader>th', '<cmd>TermNew direction=horizontal<CR>', desc = 'Terminal horizontal' },
    { '<leader>tt', '<cmd>TermNew direction=tab<CR>', desc = 'Terminal tab' },
    { '<leader>ts', select_terminal, desc = 'Telescope Terminals' },
  },
}
