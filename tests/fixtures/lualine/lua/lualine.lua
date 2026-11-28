-- Minimal lualine stub. Tests may set `theme` to a table, a theme name or a function.
local M = {}

M.theme = {
  normal = { a = { fg = '#000001', bg = '#000002', gui = 'bold' } },
  insert = { a = { fg = '#000003', bg = '#000004' } },
  visual = { a = { fg = '#000005', bg = '#000006' } },
}

-- like lualine, setup() creates the `lualine` augroup
function M.setup()
  vim.api.nvim_create_augroup('lualine', { clear = true })
end

function M.get_config()
  return { options = { theme = M.theme } }
end

return M
