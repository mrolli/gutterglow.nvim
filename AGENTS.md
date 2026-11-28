# AGENTS.md

Guidance for humans and coding agents working on gutterglow.nvim.

## Purpose

Color the cursor line number (`CursorLineNr`) according to the current mode. Nothing else.

## Specification

- Target: Neovim >= 0.12 only. No backward compatibility shims.
- No runtime dependencies. lualine.nvim is optional.
- Activation: only via `require('gutterglow').setup(opts)`. No `plugin/` autoload.
- Color source priority per mode:
  1. lualine theme (`options.theme`: table, name or function returning either; loaded once per refresh) `theme[mode][section]` (fg, bg, bold/italic from `gui`) if lualine is loaded and set up (its `lualine` augroup exists; gutterglow never requires lualine) and `lualine.enabled = true` (default).
  2. `modes[mode]` from config: `nvim_set_hl()` spec or highlight group name (copied, links resolved); `'CursorLineNr'` = original snapshot. Defaults: Nvim palette, fg `NvimDarkGrey1`, bg `NvimLight{Blue,Green,Magenta,Magenta,Red,Yellow,Cyan}` for normal..terminal, bold.
- Config merge: deep merge, except each `modes[mode]` the user sets replaces that default whole.
- lualine fallbacks: `select` -> `visual` -> `normal`; any missing mode -> `normal`.
- Mechanism:
  - One group per mode: `Gutterglow<Mode>` (e.g. `GutterglowInsert`), always redefined from the resolved source.
  - `CursorLineNr` is linked to the current mode's group on `ModeChanged`.
  - The original `CursorLineNr` is snapshotted on enable and `ColorScheme`; `disable()` restores it.
  - Colors are re-resolved on enable and `ColorScheme`. If lualine is not set up at enable, a `SafeState` autocmd re-resolves once it is, then deletes itself.
- Mode mapping (first char of `nvim_get_mode().mode`): `n` normal (incl. `nt`, `no`), `i` insert, `v V ^V` visual, `s S ^S` select, `R` replace, `c` command, `t` terminal, else normal.
- Public API: `setup`, `enable`, `disable`, `toggle`, `refresh`; command `:Gutterglow {enable|disable|toggle|refresh}`.
- Health: `:checkhealth gutterglow` checks options (global values; the check runs in its own window), setup and lualine state (set up, theme loads, section has colors) without loading lualine.

## Layout

```
lua/gutterglow/init.lua      API, autocmds, mode -> group linking
lua/gutterglow/config.lua    defaults, types, validation
lua/gutterglow/lualine.lua   lualine theme lookup
lua/gutterglow/health.lua    :checkhealth
tests/minimal_init.lua       test bootstrap
tests/test_gutterglow.lua    mini.test cases
tests/fixtures/lualine/      lualine stub (settable `theme`) and theme loader stub (counts loads)
devenv.nix                   dev environment, git hooks, `check` script
selene.toml, neovim.yml      selene config and Neovim std
.luarc.json                  LuaLS config
```

## Conventions

- Keep it small; prefer deleting code over adding options.
- No globals; module-local state only. Use `vim.api`, `vim.validate`, `vim.tbl_deep_extend`.
- Annotate with LuaCATS (`---@class gutterglow.*`, `---@param`, `---@return`).
- Format with stylua (`.stylua.toml`: 2 spaces, single quotes, width 100); lint with selene (`make lint`).
- Tooling comes from devenv (`devenv allow` with the devenv shell hook, or `devenv shell`). It is editor-agnostic: no editor on `PATH`; the pinned Neovim is exposed only as `$NVIM_BIN` (tests) and `$NVIM_RUNTIME` (LuaLS library). Git hooks run stylua, selene, lua-language-server (`--check`, warnings fail), tests and vimdoc; CI runs the same hooks via `devenv shell check`.
- Conventional commits (`feat:`, `fix:`, `docs:`, `test:`, `chore:`).

## Testing

- Framework: mini.test (standalone, test-only) with a child Neovim per case. devenv pins it via `$MINI_TEST_PATH`; otherwise `make test` clones it into `deps/`.
- Nightly Neovim is tested in CI, non-blocking.
- Every behavior change needs a test. lualine is tested via the stub in `tests/fixtures/lualine`.
- Verify rendering with `screenattr()` rather than screenshot attr codes, which are renumbered per screenshot.

## Docs

- `README.md` is the single source of documentation; keep its section structure.
- `doc/gutterglow.txt` is generated from README by panvimdoc (`make docs`, git hook) and committed; CI fails if it is out of date. Never edit by hand.
- README headings: one h1 (title, dropped in vimdoc), h2/h3 become tagged sections (`*gutterglow-<h2>*`, `*gutterglow-<h2>-<h3>*`); deeper headings get no tag, so link only to h2/h3.
- Update README and this file when options, API or behavior change.
