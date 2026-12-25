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

- **Open a note, get a page** - your text sits centered and uncluttered. Other files stay as they are.
- **Markdown that looks typeset** - `- [x]` turns into a tidy checkmark, tables get rounded corners.
- **Try headings on before you pick** - preview four styles live and keep your favorite.
- **It wears your colorscheme** - switch themes and your notes follow.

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

recto sets up both plugins itself, so do not configure them separately. Open a Markdown file to see your page, and check the install with `:checkhealth recto`.

## Commands and heading styles

| Command | What it does |
| :--- | :--- |
| `:Recto style` | Open the picker: move to preview, `<CR>` to keep, `<Esc>` or `q` to cancel |
| `:Recto style {name}` | Set `book`, `staircase`, `outline` or `minimal` directly |
| `:Recto center` | Toggle the centering |
| `:Recto refresh` | Read the palette again and redraw open pages |

![The same note in the Book, Staircase, Outline and Minimal heading styles](assets/styles.png)

Light colorschemes work too:

![The same Markdown note in a light colorscheme](assets/preview-light.png)

Make it yours with your own width, colors and filetypes: `:help recto-options` and `:help recto-palette`, also in [doc/recto.txt](doc/recto.txt).

## Contributing

Issues and pull requests are welcome. [CONTRIBUTING.md](CONTRIBUTING.md) has the test, lint, format and screenshot commands, and the module map.

## License

[MIT](LICENSE-MIT) or [Apache-2.0](LICENSE-APACHE), at your option.
