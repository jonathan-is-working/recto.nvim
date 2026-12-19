if vim.g.loaded_recto then return end
vim.g.loaded_recto = true

local STYLES = { "book", "staircase", "outline", "minimal" }

local subcommands = {
  style = function(args)
    if args[1] then
      require("recto").set_style(args[1])
    else
      require("recto").pick_style()
    end
  end,
  center = function() require("recto").toggle_center() end,
  refresh = function() require("recto").refresh() end,
}

local function matching(list, prefix)
  return vim.tbl_filter(function(item) return vim.startswith(item, prefix) end, list)
end

vim.api.nvim_create_user_command("Recto", function(cmd)
  local args = vim.deepcopy(cmd.fargs)
  local name = table.remove(args, 1) or "style"
  local run = subcommands[name]
  if not run then
    vim.notify(
      ("recto: unknown subcommand %q (style, center, refresh)"):format(name),
      vim.log.levels.WARN
    )
    return
  end
  run(args)
end, {
  nargs = "*",
  desc = "recto.nvim: pick a heading style, toggle centering, refresh colours",
  complete = function(arglead, cmdline)
    local words = vim.split(cmdline, "%s+", { trimempty = true })
    local done = #words - (arglead ~= "" and 1 or 0) -- words before the one being typed
    if done <= 1 then return matching(vim.tbl_keys(subcommands), arglead) end
    if done == 2 and words[2] == "style" then return matching(STYLES, arglead) end
    return {}
  end,
})
