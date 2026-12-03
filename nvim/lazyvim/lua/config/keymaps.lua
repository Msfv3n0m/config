local map = vim.keymap.set

map("n", "<leader>th", function()
  vim.cmd("split | terminal")
end, { desc = "Terminal (horizontal split)" })

map("n", "<leader>tv", function()
  vim.cmd("vsplit | terminal")
end, { desc = "Terminal (vertical split)" })

map("n", "<leader>tt", function()
  vim.cmd("tabnew | terminal")
end, { desc = "Terminal (new tab)" })

map("t", "jk", [[<C-\><C-n>]], { desc = "Exit terminal mode" })

vim.api.nvim_create_autocmd("TermOpen", {
  callback = function()
    vim.cmd("startinsert")
  end,
})
