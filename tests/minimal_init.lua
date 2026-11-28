local root = vim.fn.getcwd()

vim.opt.runtimepath:prepend(root)
-- mini.test: pinned by devenv via $MINI_TEST_PATH, otherwise cloned by `make test`
vim.opt.runtimepath:append(vim.env.MINI_TEST_PATH or (root .. '/deps/mini.test'))

vim.o.number = true
vim.o.cursorline = true
vim.o.termguicolors = true

if #vim.api.nvim_list_uis() == 0 then
  require('mini.test').setup()
end
