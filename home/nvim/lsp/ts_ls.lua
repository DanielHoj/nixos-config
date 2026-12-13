local project = require("utils.project")

return {
  cmd = { "typescript-language-server", "--stdio" },
  filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact", "vue" },
  root_markers = { "package.json", { "tsconfig.json", "jsconfig.json" }, ".git" },
  before_init = function(params, config)
    local root = project.vue_plugin_root(config.root_dir)
    if not root then return end
    params.initializationOptions = {
      plugins = { { name = "@vue/typescript-plugin", location = root, languages = { "vue" } } },
    }
  end,
}
