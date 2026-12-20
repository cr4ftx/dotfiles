---@diagnostic disable: missing-fields

local signs = require("utils.signs")

local disable_filetypes = {
  "NvimTree",
  "dashboard",
  "DiffviewFiles",
  "snacks_input",
  "TelescopePrompt",
  "lazy",
  "mason",
}

---@type LazySpec
return {
  {
    "glepnir/dashboard-nvim",
    event = "VimEnter",
    opts = {
      config = {
        disable_move = true,
        header = signs.dashboard,
        project = {
          enable = false,
        },
        mru = { limit = 5 },
        shortcut = {
          { desc = "Find files", key = "f", action = "Telescope find_files" },
          {
            desc = "Load current session",
            key = "s",
            action = function()
              local ok = pcall(require("persistence").load)
              if ok then
                vim.notify("Last sessions loaded")
              else
                vim.notify("Error when loading the last session")
              end
            end,
          },
          { desc = "Lazy", key = "l", action = "Lazy" },
          { desc = "Mason", key = "m", action = "Mason" },
          { desc = "Quit", key = "q", action = "quit" },
        },
      },
    },
    dependencies = "nvim-tree/nvim-web-devicons",
  },
  {
    "nvim-telescope/telescope.nvim",
    branch = "master",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "folke/trouble.nvim",
      "nvim-telescope/telescope-ui-select.nvim",
    },
    init = function()
      -- Telescope is lazy-loaded, so load it on the first vim.ui.select call;
      -- the ui-select extension then replaces this stub
      ---@diagnostic disable-next-line: duplicate-set-field
      vim.ui.select = function(...)
        require("lazy").load({ plugins = { "telescope.nvim" } })
        return vim.ui.select(...)
      end
    end,
    keys = {
      { "<C-p>", "<cmd>Telescope find_files<cr>", desc = "Find files" },
      { "<C-g>", "<cmd>Telescope live_grep<cr>", desc = "Live grep" },
      { "<C-n>", "<cmd>Telescope grep_string<cr>", desc = "Grep current word" },
      { "gd", "<cmd>Telescope lsp_definitions<cr>", desc = "Go to definition" },
      { "gi", "<cmd>Telescope lsp_implementations<cr>", desc = "Go to implementations" },
      { "gr", "<cmd>Telescope lsp_references<cr>", desc = "Go to references" },
      { "gD", "<cmd>Telescope lsp_type_definitions<cr>", desc = "Go to type definitions" },
      { "<leader>gb", "<cmd>Telescope git_branches<cr>", desc = "List git branches" },
    },
    cmd = "Telescope",
    config = function()
      local telescope = require("telescope")
      local trouble = require("trouble.sources.telescope")
      telescope.setup({
        defaults = {
          mappings = {
            i = { ["<c-q>"] = trouble.open },
            n = { ["<c-q>"] = trouble.open },
          },
          file_ignore_patterns = { "^.git/" },
          vimgrep_arguments = {
            "rg",
            "--trim",
            "--color=never",
            "--vimgrep",
            "--smart-case",
            "--hidden",
          },
        },
        pickers = {
          find_files = {
            hidden = true,
          },
        },
        extensions = {
          ["ui-select"] = { require("telescope.themes").get_dropdown() },
        },
      })
      telescope.load_extension("ui-select")
    end,
  },
  {
    "nvim-treesitter/nvim-treesitter",
    -- `master` is frozen and breaks on Nvim >= 0.12 (e.g. markdown injections)
    branch = "main",
    dependencies = { "neovim-treesitter/treesitter-parser-registry" },
    lazy = false,
    build = ":TSUpdate",
    config = function()
      require("nvim-treesitter").install({
        -- Nvim bundles these parsers, but nvim-treesitter's queries shadow the
        -- bundled ones and need matching parser versions (noice uses `vim`)
        "vim",
        "vimdoc",
        "query",
        "c",
        "markdown",
        "markdown_inline",
        "yaml",
        "toml",
        "json",
        "css",
        "graphql",
        "prisma",
        "vue",
        "javascript",
        "typescript",
        "tsx",
        "lua",
        "bash",
        "dockerfile",
        "proto",
        "python",
        "html",
      })
      vim.api.nvim_create_autocmd("FileType", {
        pattern = {
          "markdown",
          "yaml",
          "toml",
          "json",
          "css",
          "graphql",
          "prisma",
          "vue",
          "javascript",
          "javascriptreact",
          "typescript",
          "typescriptreact",
          "lua",
          "bash",
          "sh",
          "dockerfile",
          "proto",
          "python",
          "html",
        },
        callback = function()
          vim.treesitter.start()
        end,
      })
    end,
  },
  {
    "nvim-treesitter/nvim-treesitter-context",
    event = { "BufReadPre", "BufNewFile" },
    ---@module 'treesitter-context'
    ---@type TSContext.UserConfig
    opts = {},
  },
  {
    "windwp/nvim-ts-autotag",
    ft = {
      "javascriptreact",
      "markdown",
      "typescriptreact",
      "xml",
      "html",
      "vue",
    },
    opts = {},
  },
  {
    "norcalli/nvim-colorizer.lua",
    ft = { "css", "sass", "scss", "html" },
    opts = { "css", "sass", "scss", "html" },
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    ft = { "markdown" },
  },
  {
    "folke/trouble.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    ---@module 'trouble'
    ---@type trouble.Config
    opts = {
      auto_close = true,
      signs = {
        error = signs.diagnostics.Error,
        warning = signs.diagnostics.Warn,
        hint = signs.diagnostics.Hint,
        information = signs.diagnostics.Info,
      },
    },
    -- stylua: ignore
    keys = {
      { "<leader>xx", "<cmd>TroubleToggle<cr>", desc = "Toggle trouble" },
      { "<leader>xw", "<cmd>TroubleToggle workspace_diagnostics<cr>", desc = "Workspace diagnostics" },
      { "<leader>xd", "<cmd>TroubleToggle document_diagnostics<cr>", desc = "Document diagnostics" },
      { "<leader>xq", "<cmd>TroubleToggle quickfix<cr>", desc = "Quickfix" },
      { "<leader>xl", "<cmd>TroubleToggle loclist<cr>", desc = "Loclist" },
    },
    cmd = "Trouble",
  },
  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    config = function()
      local npairs = require("nvim-autopairs")
      local Rule = require("nvim-autopairs.rule")
      local cond = require("nvim-autopairs.conds")

      npairs.setup({
        fast_wrap = {},
        disable_filetype = disable_filetypes,
      })

      local brackets = { { "(", ")" }, { "[", "]" }, { "{", "}" } }
      npairs.add_rules({
        Rule(" ", " ")
          :with_pair(function(opts)
            local pair = opts.line:sub(opts.col - 1, opts.col)
            return vim.tbl_contains({
              brackets[1][1] .. brackets[1][2],
              brackets[2][1] .. brackets[2][2],
              brackets[3][1] .. brackets[3][2],
            }, pair)
          end)
          :with_move(cond.none())
          :with_cr(cond.none())
          :with_del(function(opts)
            local col = vim.api.nvim_win_get_cursor(0)[2]
            local context = opts.line:sub(col - 1, col + 2)
            return vim.tbl_contains({
              brackets[1][1] .. "  " .. brackets[1][2],
              brackets[2][1] .. "  " .. brackets[2][2],
              brackets[3][1] .. "  " .. brackets[3][2],
            }, context)
          end),
      })
      for _, bracket in pairs(brackets) do
        Rule("", " " .. bracket[2])
          :with_pair(cond.none())
          :with_move(function(opts)
            return opts.char == bracket[2]
          end)
          :with_cr(cond.none())
          :with_del(cond.none())
          :use_key(bracket[2])
      end
    end,
  },
  {
    "folke/persistence.nvim",
    event = "BufReadPre",
    ---@module 'persistence'
    ---@type Persistence.Config
    opts = {},
  },
  {
    "RRethy/vim-illuminate",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
      require("illuminate").configure({
        filetypes_denylist = disable_filetypes,
      })
    end,
  },
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    config = function()
      local wk = require("which-key")
      wk.add({
        { "<leader>g", group = "git" },
        { "<leader>x", group = "trouble" },
        { "<leader>d", group = "debugger" },
        { "<leader>t", group = "test" },
        { "<leader>w", group = "workspace" },
        { "<leader>r", group = "refactor" },
        { "<leader>h", group = "hunk" },
        { "<leader>c", group = "code" },
      })
    end,
    init = function()
      vim.opt.timeout = true
      vim.opt.timeoutlen = 500
    end,
  },
  {
    "folke/snacks.nvim",
    ---@type snacks.Config
    opts = {
      indent = {},
      image = {},
      input = {},
      scroll = {
        animate = {
          duration = { step = 15, total = 100 },
          easing = "linear",
        },
      },
    },
  },
}
