local function harpoon_list()
  return require('harpoon'):list()
end

local function telescope_marks()
  local list = harpoon_list()
  local entries = {}
  for index = 1, list:length() do
    local item = list.items[index]
    if item then
      entries[#entries + 1] = { index = index, path = item.value }
    end
  end

  local actions = require('telescope.actions')
  local config = require('telescope.config').values
  local opts = { cwd = list.config.get_root_dir(), initial_mode = 'normal' }
  require('telescope.pickers').new(opts, {
    prompt_title = 'Harpoon',
    finder = require('telescope.finders').new_table({
      results = entries,
      entry_maker = function(entry)
        return {
          value = entry.index,
          display = entry.path,
          ordinal = entry.path,
          path = vim.fs.joinpath(opts.cwd, entry.path),
        }
      end,
    }),
    previewer = config.file_previewer(opts),
    sorter = config.generic_sorter(opts),
    attach_mappings = function(prompt_bufnr)
      actions.select_default:replace(function()
        local entry = require('telescope.actions.state').get_selected_entry()
        if entry then
          actions.close(prompt_bufnr)
          list:select(entry.value)
        end
      end)
      return true
    end,
  }):find()
end

local function select_mark(index)
  return function()
    harpoon_list():select(index)
  end
end

return {
  'ThePrimeagen/harpoon',
  branch = 'harpoon2',
  dependencies = { 'nvim-lua/plenary.nvim', 'nvim-telescope/telescope.nvim' },
  config = function()
    require('harpoon'):setup({
      settings = {
        save_on_toggle = true,
        sync_on_ui_close = true,
      },
    })

    vim.keymap.set('n', '<C-h>', select_mark(1), { desc = 'Go to first file' })
    vim.keymap.set('n', '<C-t>', select_mark(2), { desc = 'Go to second file' })
    vim.keymap.set('n', '<C-n>', select_mark(3), { desc = 'Go to third file' })
    vim.keymap.set('n', '<C-s>', select_mark(4), { desc = 'Go to fourth file' })
    vim.keymap.set('n', '<leader>ha', function()
      harpoon_list():add()
    end, { desc = 'Add current file' })
    vim.keymap.set('n', '<leader>hr', function()
      harpoon_list():remove()
    end, { desc = 'Remove current file' })
    vim.keymap.set('n', '<leader>hu', telescope_marks, { desc = 'Telescope Harpoon marks' })
    vim.keymap.set('n', '<C-e>', function()
      require('harpoon').ui:toggle_quick_menu(harpoon_list())
    end, { desc = 'Toggle Harpoon UI' })
    vim.keymap.set('n', '<leader>hn', function()
      harpoon_list():next()
    end, { desc = 'Next file' })
    vim.keymap.set('n', '<leader>hp', function()
      harpoon_list():prev()
    end, { desc = 'Previous file' })
  end,
}
