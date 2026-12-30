return {
  {
    "folke/flash.nvim",
    event = "VeryLazy",
    ---@type Flash.Config
    opts = {},
    keys = {
      { "s",     mode = { "n", "x", "o" }, function() require("flash").jump() end,              desc = "Flash" },
      { "S",     mode = { "n", "o" },      function() require("flash").treesitter() end,        desc = "Flash Treesitter" },
      { "r",     mode = "o",               function() require("flash").remote() end,            desc = "Remote Flash" },
      { "R",     mode = { "o", "x" },      function() require("flash").treesitter_search() end, desc = "Treesitter Search" },
      { "<c-s>", mode = { "c" },           function() require("flash").toggle() end,            desc = "Toggle Flash Search" },
    },
  },
  { "sindrets/diffview.nvim" },
  {
    "kylechui/nvim-surround",
    version = "^4.0.0", -- Use for stability; omit to use `main` branch for the latest features
    event = "VeryLazy",
    config = function()
      require("nvim-surround").setup({})
    end
  },
  {
    'mrcjkb/rustaceanvim',
    -- To avoid being surprised by breaking changes,
    -- I recommend you set a version range
    version = '^9',
    -- This plugin implements proper lazy-loading (see :h lua-plugin-lazy).
    -- No need for lazy.nvim to lazy-load it.
    lazy = false,
  },
  { 'preservim/vim-pencil' },
  {
    'MeanderingProgrammer/render-markdown.nvim',
    dependencies = { 'nvim-treesitter/nvim-treesitter' },
    ft = { 'markdown' },
    opts = {
      render_modes = { 'n', 'c', 't', 'i' },
      code = {
        sign = false,
        width = 'block',
        border = 'thin',
        left_pad = 1,
        right_pad = 1,
        disable_background = true,
      },
      --  heading = {
      --    sign = false,
      --  },
    },
  },
  {
    'HakonHarnes/img-clip.nvim',
    event = 'VeryLazy',
    opts = {
      default = {
        dir_path = 'assets',
        relative_to_current_file = true,
        prompt_for_file_name = false,
        file_name = '%Y-%m-%d-%H-%M-%S',
      },
    },
    keys = {
      {
        '<leader>ip',
        function() require('tsr.adv.imgpaste').paste() end,
        desc = 'Paste image from clipboard',
      },
    },
  },
  { 'romariorobby/taskell.nvim' },
  {
    "OmniSharp/omnisharp-vim",
    ft = 'cs',
  },
  {
    "j-hui/fidget.nvim",
    opts = {
      -- options
    },
  },
  {
    'nvim-lualine/lualine.nvim',
    dependencies = { 'nvim-tree/nvim-web-devicons' }
  },
  {
    'stevearc/aerial.nvim',
    opts = {
      backends_by_filetype = {
        sql = { 'lsp' },
      },
      float = {
        relative = 'editor',
        max_height = 0.8,
        min_height = 10,
        override = function(conf, _)
          -- resize pass omits height; reuse last known
          local h = conf.height or vim.g.aerial_float_height or 10
          vim.g.aerial_float_height = h
          conf.height = h
          conf.width = 40
          conf.col = math.floor((vim.o.columns - conf.width) / 2)
          conf.row = math.floor((vim.o.lines - h) / 2)
          conf.border = 'rounded'
          return conf
        end,
      },
    },
    -- Optional dependencies
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
      "nvim-tree/nvim-web-devicons"
    },
  },
  {
    'leoluz/nvim-dap-go'
  },
  {
    "sotte/presenting.nvim",
    opts = {
      -- fill in your options here
      -- see :help Presenting.config
    },
    cmd = { "Presenting" },
  },
  {
    "chrisgrieser/nvim-scissors",
    dependencies = 'nvim-telescope/telescope.nvim',
    opts = {
      snippetDir = vim.fn.expand('~/process/snippets'),
      -- jsonFormatOpts defaults (sort_keys, 2-space indent) already match how
      -- the snippet files were generated, so edits stay diff-clean
    },
    keys = {
      {
        '<leader>kT',
        function() require('scissors').addNewSnippet() end,
        mode = { 'n', 'x' },
        desc = 'New snippet',
      },
      {
        '<leader>ke',
        function() require('scissors').editSnippet() end,
        desc = 'Edit snippet',
      },
    },
  },
  {
    'luckasRanarison/nvim-devdocs',
    dependencies = {
      'nvim-lua/plenary.nvim',
      'nvim-telescope/telescope.nvim',
      'nvim-treesitter/nvim-treesitter',
    },
    cmd = {
      'DevdocsFetch', 'DevdocsInstall', 'DevdocsUninstall', 'DevdocsUpdate',
      'DevdocsUpdateAll', 'DevdocsOpen', 'DevdocsOpenFloat',
      'DevdocsOpenCurrent', 'DevdocsOpenCurrentFloat', 'DevdocsToggle',
    },
    keys = {
      {
        '<leader>km',
        function() require('modules.devdocs').current(true) end,
        desc = 'Devdocs (current filetype)',
      },
      {
        '<leader>kM',
        function() require('modules.devdocs').all(true) end,
        desc = 'Devdocs (all)',
      },
    },
    -- function, not a table: float_win takes absolute cell counts, so this
    -- reads the terminal size on first use rather than at startup
    opts = function()
      -- nvim-devdocs sets the doc buffer's filetype from previewer_cmd, and a
      -- filetype cannot contain '/', so the wrapper is resolved by name.
      vim.env.PATH = vim.fn.stdpath('config') .. '/bin:' .. vim.env.PATH
      return {
        ensure_installed = {
          'godot~4.7', 'go', 'cpp', 'rust', 'typescript', 'lua~5.4',
        },
        -- filetypes whose name does not prefix-match a docset slug.
        -- typescriptreact is left alone: the plugin already maps it to both
        -- typescript and react.
        filetypes = {
          gdscript = 'godot~4.7',
          gdshader = 'godot~4.7',
        },
        float_win = {
          relative = 'editor',
          height = math.floor(vim.o.lines * 0.8),
          width = math.floor(vim.o.columns * 0.8),
          border = 'rounded',
        },
        -- glow already hard-wraps to the width it is given
        wrap = false,
        -- Doc tables run to a median of 265 characters, which no window width
        -- or render-markdown pass makes readable; glow reflows them. The
        -- wrapper strips dead link targets on the way in.
        previewer_cmd = 'devdocs-glow',
        -- width is set per-open in modules.devdocs, from the current float size
        cmd_args = { '76' },
        -- picker_cmd stays off: glow per keystroke over 14k entries is slow,
        -- and the preview pane is narrow enough to read as markdown
        after_open = function(bufnr)
          require('modules.devdocs').on_open(bufnr)
        end,
      }
    end,
  },
  { "artemave/workspace-diagnostics.nvim" },
  require('plugins.trouble'),
  {
    "folke/noice.nvim",
    event = "VeryLazy",
    opts = {
      -- add any options here
    },
    dependencies = {
      -- if you lazy-load any plugin below, make sure to add proper `module="..."` entries
      "MunifTanjim/nui.nvim",
      -- OPTIONAL:
      --   `nvim-notify` is only needed, if you want to use the notification view.
      --   If not available, we use `mini` as the fallback
      "rcarriga/nvim-notify",
    }
  },
  {
    'rmagatti/auto-session',
    lazy = false,

    ---enables autocomplete for opts
    ---@module "auto-session"
    ---@type AutoSession.Config
    opts = {
      suppressed_dirs = { '~/', '~/Projects', '~/Downloads', '/' },
      -- log_level = 'debug',
    }
  },
  { 'echasnovski/mini.nvim',      version = '*' },
  { 'nvim-tree/nvim-web-devicons' },
  {
    'rcarriga/nvim-notify'
  },
  {
    'stevearc/conform.nvim',
    opts = {},
  },
  {
    "Freedzone/kerbovim"
  },
  {
    'mfussenegger/nvim-dap',
  },
  {
    "rcarriga/nvim-dap-ui",
    event = "VeryLazy",
    dependencies = { "mfussenegger/nvim-dap", "nvim-neotest/nvim-nio" },
  },
  {
    "jay-babu/mason-nvim-dap.nvim",
    event = "VeryLazy",
    dependencies = {
      "williamboman/mason.nvim",
      "mfussenegger/nvim-dap",
    },
    opts = {
      handlers = {},
      ensure_installed = {
        "codelldb",
        "buf"
      }
    }
  },
  {
    "folke/todo-comments.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    opts = {
      keywords = {
        STUB = { icon = "築", color = "#FFFF00" },
        OPP = { icon = "◆", color = "#50FA7B" },
        CLEANUP = { icon = "", color = "#C8A2C8" },
        SECTION = { icon = "▶", color = "#FFFFFF" },
        MARK = { icon = "▶", color = "#FFFFFF" },
      }, -- SECTION: Test
      highlight = {
        multiline = false,
      },
      search = {
        command = "rg",
        args = {
          "--color=never",
          "--no-heading",
          "--with-filename",
          "--line-number",
          "--column",
          "--glob=!vendors/**", -- Exclude vendors directory
          "--glob=!vendor/**",  -- Common variations
          "--glob=!third_party/**"
        },
        pattern = [[\b(KEYWORDS):]],
      }
    },
  },
  {
    "windwp/nvim-ts-autotag",
    "windwp/nvim-autopairs"
  },
  {
    "williamboman/mason.nvim",
  },
  {
    "williamboman/mason-lspconfig.nvim",
  },
  {

    'neovim/nvim-lspconfig',
  },
  { 'hrsh7th/cmp-nvim-lsp' },
  { 'hrsh7th/nvim-cmp' },
  {
    "mbbill/undotree",
    lazy = false,
  },
  {
    "tpope/vim-fugitive"
  },
  {
    "ThePrimeagen/harpoon",
    branch = "harpoon2",
    dependencies = { "nvim-lua/plenary.nvim" }
  },
  { "rose-pine/neovim", name = "rose-pine" },
  {
    'nvim-telescope/telescope.nvim',
    dependencies = {
      'nvim-lua/plenary.nvim',
      'rafi/telescope-thesaurus.nvim',
      'nvim-telescope/telescope-ui-select.nvim',
    },
  },
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    build = ":TSUpdate",
    config = function()
      -- Enable treesitter highlighting and indentation via FileType autocmd (new main branch API)
      vim.api.nvim_create_autocmd("FileType", {
        callback = function()
          if not pcall(vim.treesitter.start) then return end
          -- Only claim indentexpr where the parser ships an indents query.
          -- Without one, indentexpr() returns 0 and flattens every new line.
          local lang = vim.treesitter.language.get_lang(vim.bo.filetype)
          if lang and vim.treesitter.query.get(lang, "indents") then
            vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })

      -- Install parsers (replaces ensure_installed)
      local wanted = {
        "c", "lua", "cpp", "cmake", "typescript", "vim", "vimdoc",
        "query", "elixir", "heex", "javascript", "html", "proto", "markdown",
        "go", "rust", "sql", "gdscript", "gdshader", "json"
      }
      require("nvim-treesitter").install(wanted)
    end,
  },
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    ---@type snacks.Config
    opts = {
      bigfile = { enabled = true },
      image = {
        enabled = true,
        doc = {
          inline = true,
          float = true,
          max_width = 60,
          max_height = 30,
        },
      },
      dim = { enabled = true },
      indent = { enabled = true },
      input = { enabled = true },
      notifier = {
        enabled = true,
        timeout = 3000,
      },
      quickfile = { enabled = true },
      scroll = { enabled = true },
      statuscolumn = { enabled = true },
      words = { enabled = false },
      zen = {
        toggles = {
          dim = false,
          git_signs = false,
          mini_diff_signs = false,
        },
        enabled = true,
        center = true,
        on_open = function(win)
          -- Defer so the WinEnter autocmd exists before we try to remove it
          vim.schedule(function()
            local aus = vim.api.nvim_get_autocmds({ group = win.augroup, event = "WinEnter" })
            for _, au in ipairs(aus) do
              vim.api.nvim_del_autocmd(au.id)
            end
          end)
        end,
      },
      scratch = {
        enabled = true,
        ft = function()
          if vim.bo.buftype == "" and vim.bo.filetype ~= "" then
            return vim.bo.filetype
          end
          return "markdown"
        end,
        root = vim.fn.stdpath("data") .. "/scratch",
        autowrite = true, -- automatically write when the buffer is hidden
      },
      styles = {
        zen = {
          width = 80
        },
        notification = {
          -- wo = { wrap = true } -- Wrap notifications
        }
      },
      dashboard = {
        sections = {
          { section = "header" },
          {
            pane = 2,
            height = 5,
            padding = 1,
          },
          { section = "keys", gap = 1, padding = 1 },
          { pane = 2, icon = " ", title = "Recent Files", section = "recent_files", indent = 2, padding = 1 },
          { pane = 2, icon = " ", title = "Projects", section = "projects", indent = 2, padding = 1 },
          {
            pane = 2,
            icon = " ",
            title = "Git Status",
            section = "terminal",
            enabled = function()
              return Snacks.git.get_root() ~= nil
            end,
            cmd = "git status --short --branch --renames",
            height = 5,
            padding = 1,
            ttl = 5 * 60,
            indent = 3,
          },
          { section = "startup" },
        },
      }
    }
  }
}
