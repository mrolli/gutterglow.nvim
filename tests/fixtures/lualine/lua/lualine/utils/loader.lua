-- Stub of lualine's theme loader: counts calls in `loads`, knows the theme `stub`.
local M = { loads = 0 }

function M.load_theme(name)
  M.loads = M.loads + 1
  assert(name == 'stub', 'unknown theme: ' .. tostring(name))
  return { normal = { a = { fg = '#000007', bg = '#000008' } } }
end

return M
