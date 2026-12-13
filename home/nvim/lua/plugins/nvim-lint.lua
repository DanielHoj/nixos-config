return {
  "mfussenegger/nvim-lint",
  ft = "python",
  config = function()
    local lint = require("lint")
    local python = require("utils.python")
    -- Use the uv-synced executable directly. Opening a file must never sync a venv.
    lint.linters.project_mypy = function()
      local linter = vim.deepcopy(lint.linters.mypy)
      linter.cwd = python.root()
      linter.cmd = python.mypy(linter.cwd)
      return linter
    end
    vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
      group = vim.api.nvim_create_augroup("PythonLint", { clear = true }),
      callback = function(event)
        if vim.bo[event.buf].filetype ~= "python" or vim.bo[event.buf].buftype ~= "" then return end
        vim.api.nvim_buf_call(event.buf, function()
          if python.mypy(python.root()) then lint.try_lint("project_mypy") end
        end)
      end,
    })
  end,
}
