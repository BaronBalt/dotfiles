return {
  {
    "seblyng/roslyn.nvim",
    ft = { "cs", "razor" },
    opts = {},
  },

  {
    "neovim/nvim-lspconfig",
    config = function()
      vim.lsp.enable("cssls")
      vim.lsp.enable("html")
      vim.lsp.enable("ts_ls")
    end,
  },
}
