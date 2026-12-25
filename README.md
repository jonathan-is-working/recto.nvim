<div align="center">

# 📖 recto.nvim

**Markdown notes that read like a page.**

[![CI](https://github.com/jonathan-is-working/recto.nvim/actions/workflows/ci.yml/badge.svg)](https://github.com/jonathan-is-working/recto.nvim/actions/workflows/ci.yml)
[![Neovim 0.10+](https://img.shields.io/badge/Neovim-0.10%2B-57A143)](#install)
[![License: MIT or Apache-2.0](https://img.shields.io/badge/license-MIT%20%2F%20Apache--2.0-blue)](#license)

recto.nvim is a Neovim plugin that gives your notes a centered, styled reading layout,
built on render-markdown.nvim and no-neck-pain.nvim.

![A centered Markdown note with styled headings, checklist, code panel and table, dark colorscheme](assets/preview-dark.png)

</div>

## Features

- **Open a note, get a page.** Line numbers and gutters disappear, lines wrap softly and the text sits in the middle of the window. Other files are left alone.
- **Markdown that looks typeset.** Headings, bullets, checkboxes, links, code panels, quotes and tables are all styled.
- **Try headings on before you pick.** `:Recto style` previews Book, Staircase, Outline and Minimal live, and remembers your choice.
- **It wears your colorscheme.** Colors follow `:colorscheme` changes, and you can override any of them.

## Install

You need Neovim 0.10 or later and [render-markdown.nvim](https://github.com/MeanderingProgrammer/render-markdown.nvim). [no-neck-pain.nvim](https://github.com/shortcuts/no-neck-pain.nvim) is optional and does the centering.

With lazy.nvim:

```lua
{
  "jonathan-is-working/recto.nvim",
  ft = "markdown",
  cmd = "Recto",
  dependencies = {
    "MeanderingProgrammer/render-markdown.nvim",
    "shortcuts/no-neck-pain.nvim", -- optional: without it, no centering
  },
  keys = {
    { "<leader>mh", "<cmd>Recto style<cr>", desc = "Heading style" },
  },
  opts = {},
}
```

recto sets no keymaps; the `keys` entry above is yours to change. It calls `require("render-markdown").setup()` and `require("no-neck-pain").setup()` itself, so do not configure those two plugins separately.

Check it with `:checkhealth recto`.

## Pick your headings

| Command | What it does |
| :--- | :--- |
| `:Recto style` | Open the picker: move to preview, `<CR>` to keep, `<Esc>` or `q` to cancel |
| `:Recto style {name}` | Set `book`, `staircase`, `outline` or `minimal` directly |
| `:Recto center` | Toggle the centering |
| `:Recto refresh` | Read the palette again and redraw open pages |

![The same note in the Book, Staircase, Outline and Minimal heading styles](assets/styles.png)

## Make it yours

A few of the options, with their defaults:

```lua
opts = {
  filetypes = { "markdown" },
  style = "book",
  center = { enabled = true, width = 96 },
}
```

To override colors, pass a table, or a function that is called again after every colorscheme change:

```lua
opts = {
  palette = function()
    return { accent = "#d98c5f", headings = { "#d98c5f", "#c4a35a" } }
  end,
}
```

`:help recto-options` and `:help recto-palette` list every option and color key, including how to keep your own no-neck-pain setup. The same text is in [doc/recto.txt](doc/recto.txt).

In a light colorscheme:

![The same Markdown note in a light colorscheme](assets/preview-light.png)

## Contributing

Issues and pull requests are welcome. [CONTRIBUTING.md](CONTRIBUTING.md) has the test, lint, format and screenshot commands, and the module map.

## License

[MIT](LICENSE-MIT) or [Apache-2.0](LICENSE-APACHE), at your option.
