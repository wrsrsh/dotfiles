require "nvchad.options"

require("nvim-tree").setup({
  view = {
    side = "right",
  },
  filters = {
    dotfiles = false,
    git_ignored = false,
  }
})
