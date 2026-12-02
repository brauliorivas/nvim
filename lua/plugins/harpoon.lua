local function harpoon_list()
  return require('harpoon'):list()
end

local function telescope_marks()
  local harpoon = require('harpoon')
  local list = harpoon:list()
  local actions = require('telescope.actions')
  local action_state = require('telescope.actions.state')
  local finders = require('telescope.finders')
  local config = require('telescope.config').values
  local opts = { cwd = list.config.get_root_dir(), initial_mode = 'normal' }

  local function make_finder()
    local entries = {}
    for index = 1, list:length() do
      local item = list:get(index)
      if item then
        entries[#entries + 1] = {
          value = index,
          display = item.value,
          ordinal = item.value,
          path = vim.fs.joinpath(opts.cwd, item.value),
        }
      end
    end
    return finders.new_table({
      results = entries,
      entry_maker = function(entry)
        return entry
      end,
    })
  end

  local sorter = config.generic_sorter(opts)
  local score_match = sorter.scoring_function
  -- Keep fuzzy filtering while displaying matches in Harpoon order.
  sorter.scoring_function = function(self, prompt, line, entry)
    if score_match(self, prompt, line, entry) == -1 then
      return -1
    end
    return entry.value
  end

  local moved_row
  require('telescope.pickers')
    .new(opts, {
      prompt_title = 'Harpoon',
      finder = make_finder(),
      previewer = config.file_previewer(opts),
      sorter = sorter,
      sorting_strategy = 'ascending',
      selection_strategy = 'row',
      on_complete = {
        function(picker)
          if moved_row then
            picker:set_selection(moved_row)
            moved_row = nil
          end
        end,
      },
      attach_mappings = function(prompt_bufnr, map)
        local picker = action_state.get_current_picker(prompt_bufnr)

        local function move_mark(direction)
          local entry = picker:get_selection()
          local row = picker:get_selection_row() + direction
          local neighbor = picker.manager:get_entry(picker:get_index(row))
          if entry and neighbor then
            local from, to = entry.value, neighbor.value
            list.items[from], list.items[to] = list.items[to], list.items[from]
            harpoon:sync()
            moved_row = row
            picker:refresh(make_finder())
          end
        end

        map('n', 'J', function()
          move_mark(1)
        end, { desc = 'Move Harpoon mark down' })
        map('n', 'K', function()
          move_mark(-1)
        end, { desc = 'Move Harpoon mark up' })
        map('n', 'dd', function()
          local entry = picker:get_selection()
          if entry then
            list:remove_at(entry.value)
            picker:refresh(make_finder())
          end
        end, { desc = 'Remove Harpoon mark' })

        actions.select_default:replace(function()
          local entry = picker:get_selection()
          if entry then
            actions.close(prompt_bufnr)
            list:select(entry.value)
          end
        end)
        return true
      end,
    })
    :find()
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
    local select_file = require('harpoon.config').get_default_config().default.select
    require('harpoon'):setup({
      default = {
        select = function(item, list, options)
          select_file(item, list, options)
          -- Already-loaded unlisted buffers stay unlisted when Harpoon opens them.
          if item and not vim.bo.buflisted then
            vim.bo.buflisted = true
          end
        end,
      },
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
