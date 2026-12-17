return {
  {
    "folke/snacks.nvim",
    opts = function(_, opts)
      -- show hidden files in the explorer
      opts.picker = opts.picker or {}
      opts.picker.sources = opts.picker.sources or {}
      opts.picker.sources.explorer =
        vim.tbl_deep_extend("force", opts.picker.sources.explorer or {}, { hidden = true })

      -- add an Explorer entry to the dashboard menu
      if opts.dashboard and opts.dashboard.preset and opts.dashboard.preset.keys then
        table.insert(opts.dashboard.preset.keys, 2, {
          icon = "󰉋 ",
          key = "e",
          desc = "Explorer",
          action = ":lua Snacks.explorer()",
        })
      end
    end,
  },
}
