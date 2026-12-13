local function action(module, method)
  return function() require(module)[method]() end
end

return {
  "mfussenegger/nvim-dap",
  dependencies = {
    "nvim-neotest/nvim-nio",
    "rcarriga/nvim-dap-ui",
    "mfussenegger/nvim-dap-python",
    "leoluz/nvim-dap-go",
  },
  keys = {
    { "<M-d>c", action("dap", "continue"), desc = "Continue / start" },
    { "<M-d>o", action("dap", "step_over"), desc = "Step over" },
    { "<M-d>O", action("dap", "step_out"), desc = "Step out" },
    { "<M-d>i", action("dap", "step_into"), desc = "Step into" },
    { "<M-d>b", action("dap", "toggle_breakpoint"), desc = "Toggle breakpoint" },
    { "<M-d>B", function()
      vim.ui.input({ prompt = "Breakpoint condition: " }, function(condition)
        if condition and condition ~= "" then require("dap").set_breakpoint(condition) end
      end)
    end, desc = "Conditional breakpoint" },
    { "<M-d>r", function() require("dap").repl.toggle() end, desc = "Toggle REPL" },
    { "<M-d>u", action("dapui", "toggle"), desc = "Toggle debugger" },
    { "<M-d>h", function() require("dapui").eval(nil, { enter = true }) end, desc = "Evaluate" },
    { "<M-d>v", function() require("dapui").open({ 1, reset = true }) end, desc = "Variables" },
    { "<M-d>s", action("dap", "terminate"), desc = "Stop" },
    { "<M-d>R", action("dap", "restart"), desc = "Restart" },
    { "<M-d>gt", action("dap-go", "debug_test"), ft = "go", desc = "Debug Go test" },
    { "<M-d>gT", action("dap-go", "debug_last_test"), ft = "go", desc = "Debug last Go test" },
    { "<M-d>tm", action("config.debug.python", "method"), ft = "python", desc = "Debug test method" },
    { "<M-d>tc", action("config.debug.python", "class"), ft = "python", desc = "Debug test class" },
    { "<M-d>ts", action("config.debug.python", "selection"), ft = "python", mode = "x", desc = "Debug selection" },
    { "<M-CR>", action("config.debug.python", "evaluate"), ft = "python", mode = { "n", "x" }, desc = "Evaluate Python line / selection" },
  },
  config = function()
    local dap, ui = require("dap"), require("dapui")
    require("config.debug.python").setup(dap)
    require("config.debug.go").setup(dap)
    require("config.debug.frontend").setup(dap)
    require("config.debug.rust").setup(dap)

    ui.setup({
      layouts = {
        { elements = { "scopes", "breakpoints", "stacks", "watches" }, size = 40, position = "right" },
        { elements = { "repl", "console" }, size = 0.25, position = "bottom" },
      },
    })
    dap.listeners.after.event_initialized.dapui = function() ui.open() end
    dap.listeners.before.event_terminated.dapui = function() ui.close() end
    dap.listeners.before.event_exited.dapui = function() ui.close() end
  end,
}
