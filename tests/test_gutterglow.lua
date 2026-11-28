local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local child = MiniTest.new_child_neovim()

local T = new_set({
  hooks = {
    pre_case = function()
      child.restart({ '-u', 'tests/minimal_init.lua' })
    end,
    post_once = child.stop,
  },
})

local function setup(opts)
  child.lua('require("gutterglow").setup(...)', { opts or {} })
end

local function add_lualine()
  child.lua('vim.opt.runtimepath:prepend(vim.fn.getcwd() .. "/tests/fixtures/lualine")')
end

local function with_lualine()
  add_lualine()
  child.lua('require("lualine").setup()')
end

local function link()
  return child.api.nvim_get_hl(0, { name = 'CursorLineNr' }).link
end

local function hl(name)
  return child.api.nvim_get_hl(0, { name = name, link = false })
end

T['modes'] = new_set()

T['modes']['switch CursorLineNr link'] = function()
  setup()
  eq(link(), 'GutterglowNormal')
  child.type_keys('i')
  eq(link(), 'GutterglowInsert')
  child.type_keys('<Esc>v')
  eq(link(), 'GutterglowVisual')
  child.type_keys('<Esc>R')
  eq(link(), 'GutterglowReplace')
  child.type_keys('<Esc>:')
  eq(link(), 'GutterglowCommand')
  child.type_keys('<Esc>')
  eq(link(), 'GutterglowNormal')
end

T['modes']['visual and select variants'] = function()
  setup()
  for _, keys in ipairs({ 'v', 'V', '<C-v>' }) do
    child.type_keys(keys)
    eq(link(), 'GutterglowVisual')
    child.type_keys('<C-g>') -- toggle to select mode
    eq(link(), 'GutterglowSelect')
    child.type_keys('<Esc>')
    eq(link(), 'GutterglowNormal')
  end
end

T['modes']['terminal-normal counts as normal'] = function()
  setup()
  child.cmd('terminal')
  child.type_keys('i')
  eq(link(), 'GutterglowTerminal')
  child.type_keys([[<C-\><C-n>]])
  eq(child.api.nvim_get_mode().mode, 'nt')
  eq(link(), 'GutterglowNormal')
end

T['modes']['change the rendered line number'] = function()
  setup({ modes = { insert = { fg = '#ff0000', bg = '#00ff00' } } })
  local normal = child.fn.screenattr(1, 1)
  child.type_keys('i')
  eq(child.fn.screenattr(1, 1) ~= normal, true)
  child.type_keys('<Esc>')
  eq(child.fn.screenattr(1, 1), normal)
end

T['config'] = new_set()

T['config']['uses configured colors'] = function()
  setup({ modes = { insert = { fg = '#123456', bg = '#654321' } } })
  local insert = hl('GutterglowInsert')
  eq({ insert.fg, insert.bg }, { 0x123456, 0x654321 })
end

T['config']['mode color replaces default'] = function()
  setup({ lualine = { enabled = false }, modes = { insert = { fg = '#123456' } } })
  local insert = hl('GutterglowInsert')
  eq({ insert.fg, insert.bg, insert.bold }, { 0x123456, nil, nil })
end

T['config']['copies highlight groups'] = function()
  child.api.nvim_set_hl(0, 'MyInsert', { fg = '#abcdef' })
  setup({ modes = { insert = 'MyInsert' } })
  eq(hl('GutterglowInsert').fg, 0xabcdef)
end

T['config']['defaults to Nvim palette'] = function()
  setup({ lualine = { enabled = false } })
  local insert = hl('GutterglowInsert')
  eq({ insert.fg, insert.bg, insert.bold }, { 460813, 11794112, true })
end

T['config']['CursorLineNr keeps the original'] = function()
  child.api.nvim_set_hl(0, 'CursorLineNr', { fg = '#111111' })
  setup({ modes = { normal = 'CursorLineNr' } })
  eq(hl('GutterglowNormal').fg, 0x111111)
end

T['config']['rejects invalid options'] = function()
  eq(pcall(child.lua, 'require("gutterglow").setup({ lualine = { enabled = "yes" } })'), false)
end

T['lualine'] = new_set()

T['lualine']['takes precedence over config'] = function()
  with_lualine()
  setup({ modes = { insert = { fg = '#123456' } } })
  local insert = hl('GutterglowInsert')
  eq({ insert.fg, insert.bg }, { 3, 4 })
  local normal = hl('GutterglowNormal')
  eq({ normal.fg, normal.bg, normal.bold }, { 1, 2, true })
end

T['lualine']['select falls back to visual'] = function()
  with_lualine()
  setup()
  eq(hl('GutterglowSelect').bg, 6)
end

T['lualine']['missing mode falls back to normal'] = function()
  with_lualine()
  setup()
  eq(hl('GutterglowTerminal').bg, 2)
end

T['lualine']['is picked up when set up later'] = function()
  setup()
  eq(hl('GutterglowInsert').bg, 11794112) -- NvimLightGreen from config
  with_lualine()
  child.type_keys('<Ignore>') -- let Neovim become idle (SafeState)
  eq(hl('GutterglowInsert').bg, 4)
end

T['lualine']['is not loaded or used before its setup()'] = function()
  add_lualine()
  setup()
  eq(child.lua_get('package.loaded.lualine'), vim.NIL)
  child.lua('require("lualine")')
  child.type_keys('<Ignore>')
  eq(hl('GutterglowInsert').bg, 11794112)
end

T['lualine']['loads a named theme once per refresh'] = function()
  with_lualine()
  child.lua('require("lualine").theme = "stub"')
  setup()
  local loads = 'require("lualine.utils.loader").loads'
  eq(child.lua_get(loads), 1)
  eq(hl('GutterglowInsert').bg, 8) -- missing mode falls back to normal
  child.lua('require("gutterglow").refresh()')
  eq(child.lua_get(loads), 2)
end

T['lualine']['accepts a theme function'] = function()
  with_lualine()
  child.lua([[require('lualine').theme = function()
    return { insert = { a = { bg = '#000009' } } }
  end]])
  setup()
  eq(hl('GutterglowInsert').bg, 9)
  child.lua('require("lualine").theme = function() return "stub" end')
  child.lua('require("gutterglow").refresh()')
  eq(hl('GutterglowInsert').bg, 8)
end

T['lualine']['can be disabled'] = function()
  with_lualine()
  setup({ lualine = { enabled = false }, modes = { insert = { fg = '#123456' } } })
  eq(hl('GutterglowInsert').fg, 0x123456)
end

T['lifecycle'] = new_set()

T['lifecycle']['ColorScheme reapplies'] = function()
  setup()
  child.cmd('colorscheme default')
  eq(link(), 'GutterglowNormal')
  eq(vim.tbl_isempty(hl('GutterglowInsert')), false)
end

T['lifecycle']['refresh re-reads copied groups'] = function()
  child.api.nvim_set_hl(0, 'MyInsert', { fg = '#abcdef' })
  setup({ modes = { insert = 'MyInsert' } })
  child.api.nvim_set_hl(0, 'MyInsert', { fg = '#fedcba' })
  eq(hl('GutterglowInsert').fg, 0xabcdef) -- copied, not linked
  child.cmd('Gutterglow refresh')
  eq(hl('GutterglowInsert').fg, 0xfedcba)
end

T['lifecycle']['refresh does nothing while disabled'] = function()
  setup()
  child.lua('require("gutterglow").disable()')
  child.lua('require("gutterglow").refresh()')
  eq(link(), nil)
end

T['lifecycle']['disable restores CursorLineNr'] = function()
  child.api.nvim_set_hl(0, 'CursorLineNr', { fg = '#222222' })
  setup()
  child.lua('require("gutterglow").disable()')
  eq(link(), nil)
  eq(hl('CursorLineNr').fg, 0x222222)
  child.type_keys('i')
  eq(link(), nil)
end

T['lifecycle']['command toggles'] = function()
  setup()
  child.cmd('Gutterglow toggle')
  eq(link(), nil)
  child.cmd('Gutterglow toggle')
  eq(link(), 'GutterglowNormal')
end

T['lifecycle']['command rejects unknown subcommands'] = function()
  child.lua([[
    _G.notified = {}
    vim.notify = function(msg, level)
      table.insert(_G.notified, { msg = msg, level = level })
    end
  ]])
  setup({ lualine = { enabled = false } })
  child.cmd('Gutterglow foo')
  child.cmd('Gutterglow setup')
  local notified = child.lua_get('_G.notified')
  eq(#notified, 2)
  for _, n in ipairs(notified) do
    eq(n.msg:find('unknown subcommand') ~= nil, true)
    eq(n.level, vim.log.levels.ERROR)
  end
  eq(link(), 'GutterglowNormal')
  eq(child.lua_get('require("gutterglow").config.lualine.enabled'), false)
end

T['health'] = new_set()

local function checkhealth()
  child.cmd('checkhealth gutterglow')
  return table.concat(child.api.nvim_buf_get_lines(0, 0, -1, false), '\n')
end

T['health']['reports lualine colors in use'] = function()
  with_lualine()
  setup()
  eq(checkhealth():find("OK using lualine's mode colors from section 'a'", 1, true) ~= nil, true)
end

T['health']['warns if the section has no colors'] = function()
  with_lualine()
  setup({ lualine = { section = 'b' } })
  local out = checkhealth()
  eq(out:find("WARNING lualine theme has no colors for section 'b'", 1, true) ~= nil, true)
end

T['health']['does not load lualine'] = function()
  add_lualine()
  setup()
  eq(checkhealth():find('lualine not set up', 1, true) ~= nil, true)
  eq(child.lua_get('package.loaded.lualine'), vim.NIL)
end

return T
