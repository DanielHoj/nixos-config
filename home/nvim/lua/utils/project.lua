local M = {}

function M.frontend()
  return vim.fs.root(0, { "package.json", ".git" }) or vim.fn.getcwd()
end

-- Resolve tools per client rather than from the editor's startup directory.
function M.node_path(root, name)
  local matches = vim.fs.find("node_modules/" .. name, { path = root or vim.fn.getcwd(), upward = true })
  return matches[1]
end

function M.vue_plugin_root(root)
  local plugin = M.node_path(root, "@vue/typescript-plugin")
  if plugin then return vim.fs.normalize(plugin .. "/../../..") end
  local server = M.node_path(root, "@vue/language-server")
  if server and vim.uv.fs_stat(server .. "/node_modules/@vue/typescript-plugin") then return server end
  return vim.env.VUE_LANGUAGE_SERVER_ROOT
end

return M
