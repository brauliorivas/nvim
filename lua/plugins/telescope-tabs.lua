local function attach_reordering(prompt_bufnr, map)
  local state = require('telescope.actions.state')
  local picker = state.get_current_picker(prompt_bufnr)
  local current_tab = vim.api.nvim_get_current_tabpage()
  local desired_entry
  for _, entry in ipairs(picker.finder.results) do
    if entry.value[5] == current_tab then
      desired_entry = entry
      break
    end
  end

  picker:register_completion_callback(function()
    if desired_entry then
      local index = picker.manager:find_entry(desired_entry)
      desired_entry = nil
      if index then
        picker:set_selection(picker:get_row(index))
      end
    end
  end)

  local function move_tab(offset)
    local entry = state.get_selected_entry()
    if not entry then
      return
    end

    local tab = entry.value[5]
    local position = vim.api.nvim_tabpage_get_number(tab)
    local target = position + offset
    if target < 1 or target > vim.fn.tabpagenr('$') then
      return
    end

    vim.api.nvim_win_call(vim.api.nvim_tabpage_get_win(tab), function()
      vim.cmd(offset < 0 and '-tabmove' or '+tabmove')
    end)

    -- Reuse Telescope's entries so filtering and the close action still work.
    local entries = picker.finder.results
    table.sort(entries, function(a, b)
      return vim.api.nvim_tabpage_get_number(a.value[5]) < vim.api.nvim_tabpage_get_number(b.value[5])
    end)
    for index, result in ipairs(entries) do
      result.index = index
    end
    desired_entry = entry
    picker:refresh()
  end

  map('n', 'J', function()
    move_tab(1)
  end, { desc = 'Move tab right' })
  map('n', 'K', function()
    move_tab(-1)
  end, { desc = 'Move tab left' })
  return true
end

return {
  'LukasPietzschmann/telescope-tabs',
  config = function()
    require('telescope').load_extension 'telescope-tabs'
    require('telescope-tabs').setup {
      initial_mode = 'normal',
      show_preview = false,
      previewer = false,
      sorting_strategy = 'ascending',
      on_complete = {},
      attach_mappings = attach_reordering,
    }
  end,
  dependencies = { 'nvim-telescope/telescope.nvim' },
}
