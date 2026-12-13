vim.lsp.enable({
  "basedpyright", "ruff", "lua_ls", "ts_ls", "vue_ls",
  "gopls", "golangci_lint_ls", "nixd",
})

-- ESLint 10 is checked by the project until the extracted server supports it.
if vim.fn.executable("rust-analyzer") == 1 then
  vim.lsp.enable("rust_analyzer")
end
