return {
  "folke/which-key.nvim",
  event = "VeryLazy",
  opts = {
    spec = {
      { "<leader>b", group = "Buffers" },
      { "<leader>c", group = "Code" },
      { "<leader>d", group = "Diagnostics and diff" },
      { "<leader>f", group = "Files" },
      { "<leader>g", group = "Git" },
      { "<leader>h", group = "Hunks" },
      { "<leader>p", group = "Project sessions" },
      { "<leader>q", group = "Quickfix and quit" },
      { "<leader>s", group = "Search" },
      { "<leader>t", group = "Tools and tests" },
      { "<leader>u", group = "Toggles" },
      { "<leader>w", group = "Write" },
      { "<M-d>", group = "Debugger" },
    },
  },
  keys = {
    {
      "<leader>?",
      function()
        require("which-key").show({ global = false })
      end,
      desc = "Buffer Local Keymaps (which-key)",
    },
  },
}
