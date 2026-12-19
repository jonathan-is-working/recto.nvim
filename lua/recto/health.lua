--- :checkhealth recto
local M = {}

function M.check()
  local health = vim.health
  health.start("recto.nvim")

  if vim.fn.has("nvim-0.10") == 1 then
    health.ok("Neovim " .. tostring(vim.version()))
  else
    health.error("Neovim 0.10 or later is required")
  end

  if pcall(require, "render-markdown") then
    health.ok("render-markdown.nvim is installed")
  else
    health.error("render-markdown.nvim is missing: pages are not styled", {
      "Install MeanderingProgrammer/render-markdown.nvim",
    })
  end

  for _, lang in ipairs({ "markdown", "markdown_inline" }) do
    pcall(vim.treesitter.language.add, lang)
    if pcall(vim.treesitter.language.inspect, lang) then
      health.ok("treesitter parser: " .. lang)
    else
      health.error("treesitter parser missing: " .. lang, {
        "Neovim ships it; if it was removed, install it (for example :TSInstall " .. lang .. ")",
      })
    end
  end

  local options = require("recto.config").options
  if not options.center.enabled then
    health.info("Centering is turned off (`center.enabled = false`)")
  elseif pcall(require, "no-neck-pain") then
    health.ok("no-neck-pain.nvim is installed: pages are centered")
  else
    health.warn("no-neck-pain.nvim is not installed: pages are not centered", {
      "Install shortcuts/no-neck-pain.nvim to center pages",
    })
  end

  local recto = require("recto")
  if recto.is_setup() then
    health.info("Heading style: " .. recto.get_style())
  else
    health.info("setup() has not run yet")
  end
end

return M
