local M = {}
local last

local function target()
  local file, ft = vim.api.nvim_buf_get_name(0), vim.bo.filetype
  if ft == "python" then
    local py = require("utils.python")
    return { py.interpreter(), "-m", "pytest", file }, py.root()
  elseif ft == "go" then
    return { "go", "test", "." }, vim.fs.dirname(file)
  elseif ft == "rust" then
    return { "cargo", "test" }, vim.fs.root(0, { "Cargo.toml" })
  elseif vim.tbl_contains({ "typescript", "typescriptreact", "javascript", "javascriptreact" }, ft) then
    local project = require("utils.project")
    local root = project.frontend()
    local vitest = project.node_path(root, ".bin/vitest")
    if vitest then return { vitest, "run", file }, root end
  end
end

function M.rerun()
  if not last then return vim.notify("No previous test run") end
  Snacks.terminal.open(last.cmd, { cwd = last.cwd, interactive = false })
end

function M.run()
  if vim.bo.buftype ~= "" or vim.api.nvim_buf_get_name(0) == "" then return end
  local cmd, cwd = target()
  if not cmd or not cwd or vim.fn.executable(cmd[1]) == 0 then
    return vim.notify("No test runner for this file", vim.log.levels.WARN)
  end
  vim.cmd.update()
  last = { cmd = cmd, cwd = cwd }
  M.rerun()
end

return M
