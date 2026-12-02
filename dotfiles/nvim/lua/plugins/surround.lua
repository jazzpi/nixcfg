return {
  {
    "folke/flash.nvim",
    keys = {
      -- Free s/S for native substitute and nvim-surround's visual S
      { "s", mode = { "n", "x", "o" }, false },
      { "S", mode = { "n", "x", "o" }, false },
      { "gs", mode = { "n", "x", "o" }, function() require("flash").jump() end, desc = "Flash" },
      { "gS", mode = { "n", "x", "o" }, function() require("flash").treesitter() end, desc = "Flash Treesitter" },
    },
  },
  {
    "kylechui/nvim-surround",
    version = "*",
    event = "VeryLazy",
    init = function()
      -- Default visual-line key is gS, which flash now owns
      vim.g.nvim_surround_no_visual_mappings = true
    end,
    keys = {
      { "S", "<Plug>(nvim-surround-visual)", mode = "x", desc = "Surround selection" },
    },
    opts = {},
  },
}
