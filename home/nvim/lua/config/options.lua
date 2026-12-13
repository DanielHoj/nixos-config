local opt = vim.opt

-- Search
opt.hlsearch = true
opt.ignorecase = true
opt.smartcase = true

-- Clipboard
opt.clipboard = "unnamedplus"

-- Swap / Undo
opt.swapfile = false
opt.undofile = true

-- Line Numbers
opt.number = true
opt.relativenumber = true

-- Scrolling
opt.scrolloff = 999

-- Tabs & Indentation
opt.tabstop = 2
opt.shiftwidth = 2
opt.softtabstop = 2
opt.expandtab = true
opt.autoindent = true
opt.breakindent = true

-- Line Wrapping
opt.wrap = true
opt.linebreak = true

-- Cursor
opt.cursorline = true

-- Appearance
opt.termguicolors = true
opt.background = "dark"
opt.signcolumn = "yes"
vim.diagnostic.config {
  float = { border = "rounded" },
}

-- Completion
opt.completeopt = "menuone,noselect"

-- Backspace
opt.backspace = "indent,eol,start"

-- Splits
opt.splitright = true
opt.splitbelow = true

-- Diff
opt.diffopt = {
  "internal",
  "filler",
  "closeoff",
  "algorithm:histogram",
  "indent-heuristic",
  "inline:char",
  "linematch:60",
}

-- Consider - as part of keyword
opt.iskeyword:append("-")

-- Disable mouse
opt.mouse = ""

-- Session Management
opt.sessionoptions = "buffers,curdir,folds,tabpages,winsize"

-- Update time
opt.updatetime = 250

-- Commands
vim.api.nvim_create_user_command('CdHere', function()
  vim.cmd('cd %:p:h')
  print('Changed directory to: ' .. vim.fn.getcwd())
end, {})

-- Opt in to changing the environment of future terminals and subprocesses.
local original_path = vim.env.PATH
vim.api.nvim_create_user_command('ActivateEnv', function()
  local py = require("utils.python")
  local venv = py.venv(py.root())
  if not venv then
    vim.notify("No virtual environment found in " .. py.root(), vim.log.levels.WARN)
    return
  end
  vim.env.VIRTUAL_ENV = venv
  vim.env.PATH = venv .. "/bin:" .. original_path
  vim.notify("Activated venv: " .. venv)
end, {})
