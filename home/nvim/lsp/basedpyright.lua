local python = require("utils.python")

return {
  cmd = { "basedpyright-langserver", "--stdio" },
  filetypes = { "python", "ipynb" },
  root_markers = python.markers,
  settings = { python = {}, basedpyright = { analysis = { diagnosticMode = "openFilesOnly" } } },
  before_init = function(_, config)
    local root = config.root_dir or vim.fn.getcwd()
    config.settings.python.pythonPath = python.interpreter(root)
    -- Keep type diagnostics for projects without a local mypy installation.
    config.settings.basedpyright.analysis.typeCheckingMode = python.mypy(root) and "off" or "basic"
  end,
  on_attach = function(client, buf)
    local function command(name, callback, opts)
      vim.api.nvim_buf_create_user_command(buf, "LspPyright" .. name, callback, opts or {})
    end
    command("OrganizeImports", function()
      client:exec_cmd({ command = "basedpyright.organizeimports", arguments = { vim.uri_from_bufnr(buf) } })
    end)
    command("SetPythonPath", function(opts)
      client.settings.python.pythonPath = vim.fn.fnamemodify(opts.args, ":p")
      client:notify("workspace/didChangeConfiguration", { settings = client.settings })
    end, { nargs = 1, complete = "file" })
    command("Info", function() print("Python path: " .. client.settings.python.pythonPath) end)
  end,
}
