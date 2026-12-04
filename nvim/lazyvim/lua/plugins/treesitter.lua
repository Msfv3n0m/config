return {
  {
    "nvim-treesitter/nvim-treesitter",
    opts = function(_, opts)
      require("nvim-treesitter.install").compilers = { "gcc", "clang", "cc", "cl" }
      return opts
    end,
  },
}
