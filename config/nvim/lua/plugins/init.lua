return {
  {
    "stevearc/conform.nvim",
    opts = require "configs.conform",
  },
  { "catppuccin/nvim", name = "catppuccin", priority = 1000 },
  {
    "neovim/nvim-lspconfig",
    config = function()
      require "configs.lspconfig"
    end,
  },
  {
    "b0o/schemastore.nvim",
  },
  {
    "coalio/codex.nvim",
    cmd = {
      "Codex",
      "CodexToggle",
      "CodexResume",
      "CodexSession",
      "CodexFocus",
      "CodexSend",
      "CodexYolo",
      "CodexAdd",
      "CodexMcp",
      "CodexApps",
      "CodexSkills",
      "CodexStop",
    },
    keys = {
      {
        "<leader>cc",
        function()
          require("codex").toggle()
        end,
        desc = "Toggle Codex",
        mode = { "n", "t" },
      },
      {
        "<leader>cs",
        function()
          vim.cmd "CodexSend"
        end,
        desc = "Send selection to Codex",
        mode = { "n", "v" },
      },
    },
    opts = {
      backend = "app_server",
      panel = true,
      width = 0.25,
      track_selection = true,
      app_server = {
        ui = "terminal",
        auto_start = true,
        open_terminal = true,
        experimental = true,
        dynamic_tools = true,
        enable_features = { "apps" },
      },
    },
  },
}
