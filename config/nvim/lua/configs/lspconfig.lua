require("nvchad.configs.lspconfig").defaults()

local servers = {
  "html",                  -- html-lsp
  "cssls",                 -- css-lsp
  "ts_ls",                 -- typescript-language-server
  "eslint",                -- eslint-lsp
  "lua_ls",                -- lua-language-server
  "biome",                 -- biome
  "harper_ls",             -- harper-ls (grammar/lint)
  "rust_analyzer",         -- rust_analyzer
  "clangd"
}

vim.lsp.config("ts_ls", {
  on_attach = function(client)
    client.server_capabilities.documentFormattingProvider = false
    client.server_capabilities.documentRangeFormattingProvider = false
  end,
})

vim.lsp.config("eslint", {
  settings = {
    format = false,
  },
})

vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      diagnostics = {
        globals = { "vim" },
      },
      workspace = {
        checkThirdParty = false,
      },
    },
  },
})

vim.lsp.config("biome", {})

vim.lsp.config("jsonls", {
  settings = {
    json = {
      schemas = require("schemastore").json.schemas(),
      validate = { enable = true}
    }
  }
})

vim.lsp.enable({
  "html",
  "cssls",
  "ts_ls",
  "biome",
  "eslint",
  "lua_ls",
  "harper_ls",
  "jsonls",
  "rust_analyzer",
  "clangd"
})
