-- Catppuccin Mocha, like the rest of the desktop (LazyVim's default is tokyonight).
-- The background stays see-through: transparent.nvim clears it so kitty's shows.
return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    opts = {
      flavour = "mocha",
      transparent_background = true,
      float = { transparent = false, solid = false },
    },
  },
  {
    "LazyVim/LazyVim",
    opts = { colorscheme = "catppuccin" },
  },
}
