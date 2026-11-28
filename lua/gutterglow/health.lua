local M = {}

function M.check()
  local health = vim.health
  health.start('gutterglow')

  if vim.fn.has('nvim-0.12') == 0 then
    health.error('Neovim >= 0.12 required')
  end

  -- Global values on purpose: :checkhealth runs inside its own (new) window, so `vim.wo`
  -- would report the health window. The global value is what new windows inherit.
  for _, opt in ipairs({ 'number', 'cursorline', 'termguicolors' }) do
    if vim.go[opt] then
      health.ok(("'%s' is set"):format(opt))
    else
      health.warn(
        ("'%s' is not set"):format(opt),
        ('Add `vim.o.%s = true` to your config'):format(opt)
      )
    end
  end

  local clo = vim.go.cursorlineopt
  if clo:find('number') or clo:find('both') then
    health.ok(("'cursorlineopt' is '%s'"):format(clo))
  else
    health.warn(("'cursorlineopt' is '%s'"):format(clo), "Include 'number' or 'both'")
  end

  local gutterglow = package.loaded.gutterglow
  if not (gutterglow and gutterglow.config) then
    health.warn('setup() has not been called')
    return
  end

  local cfg = gutterglow.config.lualine
  local lualine = require('gutterglow.lualine')
  if not cfg.enabled then
    health.info('lualine integration disabled, using configured colors')
    return
  end
  if not lualine.ready() then
    health.info(
      'lualine not set up, using configured colors',
      'Its colors are picked up automatically once lualine is set up'
    )
    return
  end
  local colors = lualine.colors(cfg.section)
  if not colors then
    health.warn('lualine theme could not be loaded, using configured colors')
  elseif next(colors) == nil then
    health.warn(
      ("lualine theme has no colors for section '%s', using configured colors"):format(cfg.section),
      'Set `lualine.section` to the section of your mode component'
    )
  else
    health.ok(("using lualine's mode colors from section '%s'"):format(cfg.section))
  end
end

return M
