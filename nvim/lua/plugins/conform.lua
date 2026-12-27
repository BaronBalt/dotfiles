return {
  "stevearc/conform.nvim",
  opts = {
    formatters_by_ft = {
      css = { "prettier" },
      scss = { "prettier" },
      html = { "prettier" },
      javascript = { "prettier" },
      typescript = { "prettier" },
    },
    formatters = {
      prettier = {
        -- QML JavaScript files (Quickshell) start with ".pragma library",
        -- which isn't valid JS, so prettier can't parse them: skip those.
        condition = function(_, ctx)
          local first = vim.api.nvim_buf_get_lines(ctx.buf, 0, 1, false)[1] or ""
          return not first:match("^%s*%.pragma")
        end,
      },
    },
  },
}
