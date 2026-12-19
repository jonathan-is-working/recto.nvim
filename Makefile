DEPS := .tests/deps
KANSO_REV := 1afbbb449aa0254823dbe1932e3cbb51886ff9fe
LUA_DIRS := lua plugin tests scripts

.PHONY: deps test lint fmt screenshots

deps:
	@mkdir -p $(DEPS)
	@[ -d $(DEPS)/render-markdown.nvim ] || git clone --depth 1 --branch v8.15.0 \
		https://github.com/MeanderingProgrammer/render-markdown.nvim $(DEPS)/render-markdown.nvim
	@[ -d $(DEPS)/no-neck-pain.nvim ] || git clone --depth 1 --branch v3.0.8 \
		https://github.com/shortcuts/no-neck-pain.nvim $(DEPS)/no-neck-pain.nvim
	@[ -d $(DEPS)/kanso.nvim ] || { \
		git init -q $(DEPS)/kanso.nvim && \
		git -C $(DEPS)/kanso.nvim fetch -q --depth 1 https://github.com/webhooked/kanso.nvim $(KANSO_REV) && \
		git -C $(DEPS)/kanso.nvim checkout -q FETCH_HEAD; }

test: deps
	@rm -rf .tests/xdg
	@mkdir -p .tests/xdg/state .tests/xdg/cache .tests/xdg/data
	XDG_STATE_HOME=$(CURDIR)/.tests/xdg/state \
	XDG_CACHE_HOME=$(CURDIR)/.tests/xdg/cache \
	XDG_DATA_HOME=$(CURDIR)/.tests/xdg/data \
	nvim --headless --noplugin -u tests/minimal_init.lua \
		-c "runtime plugin/recto.lua" -c "luafile tests/run.lua"

lint:
	stylua --check $(LUA_DIRS)
	selene $(LUA_DIRS)

fmt:
	stylua $(LUA_DIRS)

screenshots: deps
	scripts/screenshots.sh
