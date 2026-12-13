local project = require("utils.project")

-- Vue 3's hybrid server forwards TS requests via the editor. Match the root
-- rather than the current buffer, which can change during an async request.
local function forward(client, request, retries)
  if client:is_stopped() then return end
  local id, command, payload = unpack(request)
  local function reply(_, result)
    client:notify("tsserver/response", { { id, result and result.body or vim.NIL } })
  end
  for _, ts in ipairs(vim.lsp.get_clients({ name = "ts_ls" })) do
    if ts.root_dir == client.root_dir then
      ts:exec_cmd({
        title = "Vue TypeScript request",
        command = "typescript.tsserverRequest",
        arguments = { command, payload },
      }, {}, reply)
      return
    end
  end
  if retries > 0 then
    vim.defer_fn(function() forward(client, request, retries - 1) end, 100)
  else
    reply()
  end
end

return {
  cmd = function(dispatchers, config)
    local server = project.node_path(config.root_dir, ".bin/vue-language-server")
    return vim.lsp.rpc.start({ server or "vue-language-server", "--stdio" }, dispatchers)
  end,
  filetypes = { "vue" },
  root_markers = { "package.json", { "tsconfig.json", "jsconfig.json" }, ".git" },
  before_init = function(params, config)
    local sdk = project.node_path(config.root_dir, "typescript/lib") or vim.env.TYPESCRIPT_SDK
    params.initializationOptions = { typescript = { tsdk = sdk } }
  end,
  on_init = function(client)
    client.handlers["tsserver/request"] = function(_, params)
      forward(client, params[1], 30)
    end
  end,
}
