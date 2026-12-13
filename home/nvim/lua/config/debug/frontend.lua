local project = require("utils.project")
local M = {}

local function url()
  local root = vim.fs.root(0, { ".env.worktree" })
  if root then
    for line in io.lines(root .. "/.env.worktree") do
      local port = line:match("^VITE_PORT=(%d+)")
      if port then return "http://localhost:" .. port end
    end
  end
  return "http://localhost:5173"
end

function M.setup(dap)
  if vim.fn.executable("js-debug") == 0 then return end
  for _, name in ipairs({ "pwa-chrome", "pwa-node" }) do
    dap.adapters[name] = {
      type = "server", host = "127.0.0.1", port = "${port}",
      -- Node can default to ::1. Bind the same loopback address DAP connects to.
      executable = { command = "js-debug", args = { "${port}", "127.0.0.1" } },
    }
  end
  local configs = {
    {
      type = "pwa-chrome", request = "launch", name = "Frontend: Chrome on Vite",
      url = url, webRoot = project.frontend, sourceMaps = true,
      userDataDir = "${env:HOME}/.cache/me3cs-debug-chrome",
    },
    {
      type = "pwa-chrome", request = "attach", name = "Frontend: Chrome (:9222)",
      port = 9222, webRoot = project.frontend, sourceMaps = true,
    },
    {
      type = "pwa-node", request = "launch", name = "Frontend: Vitest (current file)",
      cwd = project.frontend, runtimeExecutable = "npx", runtimeArgs = { "--no-install", "vitest", "run", "${file}" },
      console = "integratedTerminal", sourceMaps = true, skipFiles = { "<node_internals>/**" },
    },
  }
  for _, ft in ipairs({ "typescript", "javascript", "typescriptreact", "javascriptreact", "vue" }) do
    dap.configurations[ft] = configs
  end
end

return M
