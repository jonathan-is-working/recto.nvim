-- Minimal config for the test suite: the plugin and its two dependencies only.
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.runtimepath:prepend(root)
vim.opt.runtimepath:append(root .. "/.tests/deps/render-markdown.nvim")
vim.opt.runtimepath:append(root .. "/.tests/deps/no-neck-pain.nvim")
-- Plugin files of runtimepath entries added after startup are not sourced.
vim.cmd("runtime! plugin/render-markdown.lua")

vim.o.columns = 180
vim.o.lines = 45
-- Global on purpose: tests check that page options stay local to the window.
vim.o.number = true
