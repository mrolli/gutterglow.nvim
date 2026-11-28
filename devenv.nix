{ pkgs, ... }:

let
  # Neovim for tests and LuaLS type definitions only. Not on PATH, so every
  # developer keeps their own editor (Neovim, Helix, ...).
  nvim = pkgs.neovim-unwrapped;
in
{
  # Lua tooling; lua-language-server works with any LSP-capable editor.
  languages.lua = {
    enable = true;
    package = pkgs.luajit; # same Lua as Neovim
  };

  packages = with pkgs; [
    gnumake
    lua-language-server
    panvimdoc
    selene
    stylua
  ];

  env = {
    NVIM_BIN = "${nvim}/bin/nvim"; # used by `make test`
    NVIM_RUNTIME = "${nvim}/share/nvim/runtime"; # used by .luarc.json
    # Test-only dependency, pinned via nixpkgs (see tests/minimal_init.lua).
    MINI_TEST_PATH = "${pkgs.vimPlugins.mini-test}";
  };

  git-hooks.hooks = {
    stylua.enable = true;

    selene = {
      enable = true;
      name = "selene";
      entry = "selene";
      files = "\\.lua$";
    };

    # Type check with the project's .luarc.json (the built-in lua-ls hook generates its own).
    luals = {
      enable = true;
      name = "lua-language-server";
      entry = "lua-language-server --check . --checklevel=Warning";
      files = "\\.lua$|^\\.luarc\\.json$";
      pass_filenames = false;
    };

    tests = {
      enable = true;
      name = "tests";
      entry = "make test";
      files = "\\.lua$";
      pass_filenames = false;
    };

    # Regenerates doc/gutterglow.txt; fails the commit if it was out of date.
    vimdoc = {
      enable = true;
      name = "vimdoc";
      entry = "make docs";
      files = "^(README\\.md|doc/.*)$";
      pass_filenames = false;
    };
  };

  # Same checks as the git hooks, on all files. Used by CI via `devenv shell check`.
  scripts.check.exec = ''
    set -e
    prek run --all-files
    git diff --exit-code -- doc/
  '';
}
