return {
  'saghen/blink.cmp',
  -- Stay on a release with a pre-built matcher. No global Rust toolchain needed.
  version = '1.*',

  ---@module 'blink.cmp'
  ---@type blink.cmp.Config
  opts = {
    -- Ctrl+Space to open, Ctrl+n/p to navigate, Ctrl+y to accept.
    keymap = { preset = 'default' },

    appearance = {
      -- 'mono' (default) for 'Nerd Font Mono' or 'normal' for 'Nerd Font'
      -- Adjusts spacing to ensure icons are aligned
      nerd_font_variant = 'mono'
    },

    -- Keep suggestions explicit and quiet: no automatic menu popups while typing.
    -- Use <C-space> to open completion manually.
    completion = {
      menu = { auto_show = false },
      documentation = { auto_show = false },
    },

    sources = {
      default = { 'lsp', 'path' },
    },

    fuzzy = { implementation = "prefer_rust_with_warning" }
  },
  opts_extend = { "sources.default" }
}
