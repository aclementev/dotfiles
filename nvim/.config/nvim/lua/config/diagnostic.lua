vim.diagnostic.config({
  underline = false,
  virtual_text = true,
  float = { source = "if_many" },
  severity_sort = true,
})

vim.keymap.set("n", "<LocalLeader>dq", vim.diagnostic.setqflist, { silent = true })
vim.keymap.set("n", "<LocalLeader>dl", vim.diagnostic.setloclist, { silent = true })
vim.keymap.set("n", "<LocalLeader>dv", function()
  local on = not vim.diagnostic.config().virtual_lines
  vim.diagnostic.config({ virtual_lines = on, virtual_text = not on })
end, { silent = true, desc = "Toggle diagnostic virtual lines" })
