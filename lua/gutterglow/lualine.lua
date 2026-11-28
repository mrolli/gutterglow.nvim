local M = {}

--- Whether lualine is loaded and set up. Never loads lualine itself: under lazy-loading
--- plugin managers a `require` would load it early, before the user's `setup()`.
---@return boolean
function M.ready()
  -- lualine's setup() creates the `lualine` augroup
  return package.loaded.lualine ~= nil and vim.fn.exists('#lualine') == 1
end

--- lualine's current theme. `options.theme` may be a table, a theme name, or a function
--- returning either (see lualine's `setup_theme()`).
---@return table? theme
local function theme()
  if not M.ready() then
    return nil
  end
  local t = package.loaded.lualine.get_config().options.theme
  if type(t) == 'function' then
    local ok, result = pcall(t)
    t = ok and result or nil
  end
  if type(t) == 'string' then
    local ok, result = pcall(require('lualine.utils.loader').load_theme, t)
    t = ok and result or nil
  end
  return type(t) == 'table' and t or nil
end

---@param t table lualine theme
---@param mode gutterglow.Mode
---@param section string
---@return vim.api.keyset.highlight?
local function mode_colors(t, mode, section)
  -- lualine shows select mode with visual colors
  local colors = t[mode] or (mode == 'select' and t.visual) or t.normal
  local hl = type(colors) == 'table' and colors[section] or (t.normal or {})[section]
  if type(hl) ~= 'table' or not (hl.fg or hl.bg) then
    return nil
  end
  local gui = hl.gui or ''
  return {
    fg = hl.fg,
    bg = hl.bg,
    bold = gui:find('bold') ~= nil,
    italic = gui:find('italic') ~= nil,
  }
end

--- Colors of lualine's mode indicator per mode, or `nil` if lualine is unavailable.
--- Loads the theme once; modes without usable colors are missing from the result.
---@param section string
---@return table<gutterglow.Mode, vim.api.keyset.highlight>?
function M.colors(section)
  local t = theme()
  if not t then
    return nil
  end
  local result = {}
  for _, mode in ipairs(require('gutterglow.config').modes) do
    result[mode] = mode_colors(t, mode, section)
  end
  return result
end

return M
