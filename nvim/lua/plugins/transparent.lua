return {
  {
    "xiyaowong/transparent.nvim",
    lazy = false, -- recommended by the plugin author
    priority = 1000,
    config = function()
      require("transparent").setup({
        -- optional configuration
      })

      -- Enable transparency on startup
      vim.cmd("TransparentEnable")
    end,
  },
}
