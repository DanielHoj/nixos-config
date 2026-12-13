return {
  cmd = { "nixd" },
  filetypes = { "nix" },
  root_markers = {
    "flake.nix",
    ".git",
  },
  settings = {
    nixd = {
      -- Match conform's Nix formatter.
      formatting = { command = { "nixfmt" } },
    },
  },
}
