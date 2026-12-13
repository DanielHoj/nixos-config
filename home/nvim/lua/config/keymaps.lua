local keymap = vim.keymap

-- General keymaps
keymap.set("n", "<leader>wq", ":wq<CR>", { desc = "Save and quit" })
keymap.set("n", "<leader>qq", ":q!<CR>", { desc = "Force quit" })
keymap.set("n", "<leader>ww", ":w<CR>", { desc = "Save file" })
-- nvim 0.11+ has a built-in `gx` that opens the URL/file under the cursor
-- via the OS handler (xdg-open on Linux). No custom mapping needed.
keymap.set("i", "jj", "<Esc>", { desc = "Exit insert mode" })
keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Clear search highlighting" })
keymap.set("n", "<leader><CR>", "o<Esc>", { desc = "Create a new line in normal mode" })
keymap.set("v", "p", '"_dP', { desc = "Paste without overwriting register" })
keymap.set("v", "P", '"_dP', { desc = "Paste without overwriting register" })
keymap.set('t', '<Esc>', [[<C-\><C-n>]], { desc = "Exit terminal mode" })
keymap.set("n", "<A-a>", "ggVG", { desc = "Select entire buffer" })

-- Indent stuff
keymap.set('v', '<', '<gv', { desc = "Indent left and keep selection" })
keymap.set('v', '>', '>gv', { desc = "Indent right and keep selection" })

-- Native diff keymaps
keymap.set("n", "<leader>do", "<cmd>diffget<CR>", { desc = "Diff Obtain" })
keymap.set("n", "<leader>dP", "<cmd>diffput<CR>", { desc = "Diff Put" })
keymap.set("n", "<leader>du", "<cmd>diffupdate<CR>", { desc = "Diff Update" })
keymap.set("n", "<leader>dq", "<cmd>diffoff!<CR>", { desc = "Diff Off" })

-- Quickfix keymaps
keymap.set("n", "<leader>qo", ":copen<CR>", { desc = "Open quickfix list" })
keymap.set("n", "<leader>qf", ":cfirst<CR>", { desc = "Jump to first quickfix list item" })
keymap.set("n", "<leader>qn", ":cnext<CR>", { desc = "Jump to next quickfix list item" })
keymap.set("n", "<leader>qp", ":cprev<CR>", { desc = "Jump to previous quickfix list item" })
keymap.set("n", "<leader>ql", ":clast<CR>", { desc = "Jump to last quickfix list item" })
keymap.set("n", "<leader>qc", ":cclose<CR>", { desc = "Close quickfix list" })

-- lsp keymaps
keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, { desc = "Trigger code actions" })
keymap.set("n", "<leader>dd", vim.diagnostic.open_float, { desc = "Show diagnostics in a floating window" })
keymap.set("n", "<leader>dn", function() vim.diagnostic.jump({ count = 1, float = true }) end,
  { desc = "Jump to next diagnostic" })
keymap.set("n", "<leader>dp", function() vim.diagnostic.jump({ count = -1, float = true }) end,
  { desc = "Jump to previous diagnostic" })


-- Toggle tools
keymap.set("n", "<leader>tl", ":Lazy<CR>", { desc = "Open Lazy.nvim plugin manager" })
keymap.set("n", "<leader>td", function() Snacks.terminal({ "duckdb", ":memory:" }) end, { desc = "DuckDB scratch database" })
keymap.set("n", "<leader>tm", function() Snacks.terminal({ "sqlmux" }) end, { desc = "SQLmux" })
keymap.set("n", "<leader>tf", function() require("config.tests").run() end, { desc = "Test file / package" })
keymap.set("n", "<leader>tr", function() require("config.tests").rerun() end, { desc = "Repeat last test" })

-- Keep explicit sessions outside repositories, separate for each worktree.
local function session_path()
  local dir = vim.fn.stdpath("state") .. "/sessions"
  vim.fn.mkdir(dir, "p", 448)
  return dir .. "/" .. vim.fn.sha256(vim.fn.getcwd()) .. ".vim"
end

keymap.set("n", "<leader>ps", function()
  vim.cmd.mksession({ args = { vim.fn.fnameescape(session_path()) }, bang = true })
  vim.notify("Session saved for " .. vim.fn.getcwd())
end, { desc = "Save directory session" })
keymap.set("n", "<leader>pr", function()
  local path = session_path()
  if vim.fn.filereadable(path) == 0 then return vim.notify("No saved session for " .. vim.fn.getcwd()) end
  vim.cmd.source(vim.fn.fnameescape(path))
end, { desc = "Restore directory session" })

