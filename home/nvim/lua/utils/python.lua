local M = {}

M.markers = { { "pyproject.toml", "setup.py", "setup.cfg", "pyrightconfig.json", "Pipfile", "requirements.txt" }, ".git" }

function M.root()
  return vim.fs.root(0, M.markers) or vim.fn.getcwd()
end

function M.venv(root)
  for _, name in ipairs({ ".venv", "venv", ".env", "env" }) do
    local path = vim.fs.joinpath(root, name)
    if vim.fn.executable(path .. "/bin/python") == 1 then return path end
  end
end

function M.interpreter(root)
  local env = M.venv(root or M.root())
  return env and (env .. "/bin/python") or vim.fn.exepath("python3")
end

function M.mypy(root)
  local env = M.venv(root)
  if env and vim.fn.executable(env .. "/bin/mypy") == 1 then return env .. "/bin/mypy" end
end

return M
