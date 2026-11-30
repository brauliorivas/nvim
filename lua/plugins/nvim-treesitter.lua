return {
  'nvim-treesitter/nvim-treesitter',
  lazy = false,
  build = ':TSUpdate',
  opts = {
    install_dir = vim.fn.stdpath('data') .. '/site',
  },
  config = function(_, opts)
    require 'nvim-treesitter'.setup(opts)

    local ts_languages = {
      'c',
      'lua',
      'vim',
      'vimdoc',
      'query',
      'elixir',
      'heex',
      'javascript',
      'html',
      'python',
      'java',
      'clojure',
      'json',
      'cpp',
      'typst',
      'astro',
      'css',
      'typescript',
      'tsx',
      'go',
      'nix',
      'zsh',
      'bash',
      'gleam',
      'rust',
    }

    require 'nvim-treesitter'.install(ts_languages)

    local enabled = {}
    for _, language in ipairs(ts_languages) do
      enabled[language] = true
    end
    enabled.javascriptreact = true
    enabled.typescriptreact = true

    local group = vim.api.nvim_create_augroup('UserTreesitterFolding', { clear = true })
    vim.api.nvim_create_autocmd({ 'FileType', 'BufWinEnter' }, {
      group = group,
      callback = function(args)
        if args.buf ~= vim.api.nvim_get_current_buf() or not enabled[vim.bo[args.buf].filetype] then
          return
        end
        vim.treesitter.start(args.buf)
        vim.wo[0][0].foldexpr = 'v:lua.vim.treesitter.foldexpr()'
        vim.wo[0][0].foldmethod = 'expr'
      end,
    })
  end,
}
