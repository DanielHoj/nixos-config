local M = {}

function M.setup(dap)
  require("dap-go").setup()
  -- Delve builds from its own cwd, not the debuggee's. Resolve relative
  -- package paths before moving into a nested module (e.g. backend/).
  local delve = dap.adapters.go
  dap.adapters.go = function(callback, config)
    delve(function(adapter)
      if config.request == "launch" and config.program then
        config.program = vim.fs.abspath(config.program)
        adapter = vim.deepcopy(adapter)
        adapter.executable.cwd = vim.fs.root(config.program, "go.mod") or config.cwd
      end
      callback(adapter)
    end, config)
  end

  -- An existing Delve server must not spawn a second process on its port.
  dap.adapters["go-remote"] = { type = "server", host = "127.0.0.1", port = 2345 }
  table.insert(dap.configurations.go, {
    type = "go-remote", name = "Go: attach to Delve (:2345)", request = "attach", mode = "remote",
  })

  dap.providers.configs["go.server"] = function(buf)
    if vim.bo[buf].filetype ~= "go" then return {} end
    local root = vim.fs.root(buf, { "go.mod" })
    if not root or vim.fn.isdirectory(root .. "/cmd/server") == 0 then return {} end
    return { {
      type = "go", name = "Go: backend (cmd/server)", request = "launch", mode = "debug",
      cwd = root, program = root .. "/cmd/server",
    } }
  end
end

return M
