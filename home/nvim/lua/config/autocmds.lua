local group = vim.api.nvim_create_augroup("Editor", { clear = true })

vim.api.nvim_create_autocmd("FileType", {
  group = group,
  pattern = { "go", "gomod", "gowork", "gotmpl" },
  callback = function()
    vim.bo.expandtab = false
    vim.bo.tabstop = 4
    vim.bo.shiftwidth = 4
    vim.bo.softtabstop = 4
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  group = group,
  pattern = "qf",
  callback = function(event)
    vim.keymap.set("n", "dd", function()
      local loc = vim.fn.getwininfo(vim.api.nvim_get_current_win())[1].loclist == 1
      local items = loc and vim.fn.getloclist(0) or vim.fn.getqflist()
      local row = vim.fn.line(".")
      if row > #items then return end
      table.remove(items, row)
      local list = { items = items, idx = math.min(row, #items) }
      if loc then
        vim.fn.setloclist(0, {}, "r", list)
      else
        vim.fn.setqflist({}, "r", list)
      end
    end, { buffer = event.buf, desc = "Remove list entry" })
  end,
})
