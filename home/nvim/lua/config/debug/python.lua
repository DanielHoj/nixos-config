local python = require("utils.python")
local M = {}

local function launch(opts)
  return vim.tbl_extend("force", {
    type = "python",
    request = "launch",
    cwd = python.root,
    pythonPath = function() return python.interpreter() end,
    console = "integratedTerminal",
  }, opts)
end

function M.setup(dap)
  local py = require("dap-python")
  -- The Nix adapter hosts debugpy even when the target venv lacks it.
  py.setup("debugpy-adapter", { include_configs = false })
  py.test_runner = "pytest"
  dap.configurations.python = {
    launch({ name = "Python: current file", program = "${file}", justMyCode = false }),
    launch({ name = "Python: module", module = function() return vim.fn.input("Module: ") end }),
    {
      type = "python", request = "attach", name = "Python: attach to debugpy",
      connect = function()
        return {
          host = vim.fn.input("Host: ", "127.0.0.1"),
          port = tonumber(vim.fn.input("Port: ", "5678")) or 5678,
        }
      end,
    },
  }
end

function M.method()
  require("dap-python").test_method({ config = launch({}) })
end

function M.class()
  require("dap-python").test_class({ config = launch({}) })
end

local function selected_code()
  if vim.fn.mode() == "n" then return vim.trim(vim.api.nvim_get_current_line()) end
  local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() })
  vim.cmd.normal({ vim.keycode("<Esc>"), bang = true })
  local indent = math.huge
  for _, line in ipairs(lines) do
    if line:find("%S") then indent = math.min(indent, #line:match("^%s*")) end
  end
  if indent == math.huge then return "" end
  return table.concat(vim.tbl_map(function(line) return line:sub(indent + 1) end, lines), "\n")
end

function M.selection()
  local code = selected_code()
  if code ~= "" then require("dap").run(launch({ name = "Python: selection", code = code })) end
end

function M.evaluate()
  local dap = require("dap")
  local session = dap.session()
  if not session then return M.selection() end
  if session.config.type ~= "python" or not session.stopped_thread_id then
    return vim.notify("Pause a Python debug session to evaluate code", vim.log.levels.WARN)
  end
  dap.repl.execute(selected_code())
end

return M
