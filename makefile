.PHONY: test fmt lint docs

# Provided pinned by devenv; otherwise nvim from PATH and mini.test cloned into deps/.
NVIM_BIN ?= nvim
MINI_TEST_PATH ?= deps/mini.test

deps/mini.test:
	git clone --filter=blob:none --depth 1 https://github.com/nvim-mini/mini.test $@

test: $(MINI_TEST_PATH)
	MINI_TEST_PATH=$(MINI_TEST_PATH) $(NVIM_BIN) --headless --noplugin -u tests/minimal_init.lua -c "lua MiniTest.run()"

fmt:
	stylua lua tests

lint:
	stylua --check lua tests
	selene lua tests

docs:
	panvimdoc --project-name gutterglow --input-file README.md \
		--vim-version 'Neovim >= 0.12' --no-date true --demojify true --treesitter true \
		--shift-heading-level-by -1
