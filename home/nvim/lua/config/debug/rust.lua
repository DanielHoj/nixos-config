local M = {}

local function launch(name, path)
  return {
    type = "codelldb", request = "launch", name = name,
    program = function()
      local root = vim.fs.root(0, { "Cargo.toml" }) or vim.fn.getcwd()
      return vim.fn.input("Executable: ", root .. "/target/debug/" .. path, "file")
    end,
    cwd = "${workspaceFolder}",
  }
end

function M.setup(dap)
  if vim.fn.executable("codelldb") == 0 then return end
  dap.adapters.codelldb = {
    type = "server", port = "${port}",
    executable = { command = "codelldb", args = { "--port", "${port}" } },
  }
  dap.configurations.rust = {
    launch("Rust: debug binary", ""),
    launch("Rust: test binary", "deps/"),
  }
end

return M
