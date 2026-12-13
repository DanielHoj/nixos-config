-- nvim-treesitter `main` branch is used purely as a parser manager.
-- Highlights/indent come from Neovim's built-in `vim.treesitter` (0.11+).
-- The legacy `master` branch is frozen and incompatible with nvim 0.12.

local parsers = {
  "bash",
  "c",
  "css",
  "diff",
  "go",
  "gomod",
  "gosum",
  "gowork",
  "html",
  "javascript",
  "json",
  "lua",
  "markdown",
  "markdown_inline",
  "nix",
  "python",
  "query",
  "rust",
  "sql",
  "tsx",
  "typescript",
  "vim",
  "vimdoc",
  "vue",
  "yaml",
}

return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  build = ":TSUpdate",
  lazy = false,
  config = function()
    require("nvim-treesitter").install(parsers)

    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("EditorTreesitter", { clear = true }),
      callback = function(args)
        local lang = vim.treesitter.language.get_lang(args.match)
        if not vim.tbl_contains(parsers, lang) then return end
        if not pcall(vim.treesitter.start, args.buf, lang) then return end
        if vim.treesitter.query.get(lang, "indents") then
          vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end,
    })
  end,
}
