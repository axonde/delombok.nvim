# 🌶️ delombok.nvim

A Neovim plugin that runs [Project Lombok's](https://projectlombok.org/) `delombok` tool on Java source files, showing the de-sugared output in a split buffer — without modifying your source.

> Ever wondered what `@Data`, `@Builder`, or `@Slf4j` actually generate? Now you can see it instantly inside Neovim.

## ✨ Features

- 🔍 **Delombok current file** — see generated code in a side-by-side split
- ✂️ **Delombok selection** — delombok only selected lines (visual mode)
- 🔎 **Smart lombok.jar detection** — Gradle, Maven, SDKMAN, project-local, system-wide, env var
- 🪟 **Flexible output** — `vsplit`, `split`, `tab`, or floating window
- ♻️ **Buffer reuse** — reuses the output buffer instead of creating new ones
- ⌨️ **Configurable keymaps** — set your own bindings or use commands
- 💾 **Safe auto-save** — saves modified files before delombok (configurable)
- 📢 **Notifications** — informative status messages with icons

## 📦 Installation

### [lazy.nvim](https://github.com/folke/lazy.nvim) (recommended)

```lua
{
  'axonde/delombok.nvim',
  ft = 'java',
  opts = {},
}
```

### With custom options

```lua
{
  'axonde/delombok.nvim',
  ft = 'java',
  opts = {
    split = 'vsplit',
    keymaps = {
      delombok_file = '<leader>dl',
      delombok_range = '<leader>dl',
      close = '<leader>dc',
    },
  },
}
```

### [packer.nvim](https://github.com/wbthomason/packer.nvim)

```lua
use {
  'axonde/delombok.nvim',
  ft = 'java',
  config = function()
    require('delombok').setup()
  end,
}
```

### [vim-plug](https://github.com/junegunn/vim-plug)

```vim
Plug 'axonde/delombok.nvim'

" In your init.lua or after/plugin:
lua require('delombok').setup()
```

## ⚙️ Configuration

All options with their defaults:

```lua
require('delombok').setup({
  -- Explicit path to lombok.jar (nil = auto-detect)
  lombok_jar = nil,

  -- Save modified file before running delombok
  auto_save = true,

  -- How to open the output buffer: "vsplit" | "split" | "tab" | "float"
  split = 'vsplit',

  -- Floating window options (only used when split = "float")
  float_opts = {
    width = 0.8,    -- ratio of editor width
    height = 0.8,   -- ratio of editor height
    border = 'rounded',
  },

  -- Reuse the same buffer for delombok output
  reuse_buf = true,

  -- Show notification messages
  notify = true,

  -- Keymaps (set to nil to disable)
  keymaps = {
    delombok_file = nil,    -- Normal mode: delombok entire file
    delombok_range = nil,   -- Visual mode: delombok selection
    close = nil,            -- Normal mode: close delombok buffer
  },
})
```

## 🚀 Usage

### Commands

| Command          | Description                              |
|------------------|------------------------------------------|
| `:Delombok`      | Delombok current file                    |
| `:'<,'>Delombok` | Delombok visual selection                |
| `:DelombokClose` | Close the delombok output buffer/window  |

### Keymaps example

```lua
opts = {
  keymaps = {
    delombok_file = '<leader>dl',   -- delombok file in normal mode
    delombok_range = '<leader>dl',  -- delombok selection in visual mode
    close = '<leader>dc',           -- close output buffer
  },
}
```

### Programmatic API

```lua
require('delombok').delombok_file()
require('delombok').delombok_range(10, 25)
require('delombok').close_delombok_buf()
```

## 🔍 Lombok Jar Detection

The plugin searches for `lombok.jar` in this order:

| Priority | Source                  | Details                                              |
|----------|------------------------|------------------------------------------------------|
| 1        | `lombok_jar` option    | Explicit path in `setup()`                           |
| 2        | `$LOMBOK_JAR`          | Environment variable                                 |
| 3        | Project-local          | `./lombok.jar`, `./lib/lombok*.jar`, `./libs/...`    |
| 4        | Gradle cache           | `~/.gradle/caches/modules-2/files-2.1/...`           |
| 5        | Maven local repo       | `~/.m2/repository/org/projectlombok/lombok/...`      |
| 6        | SDKMAN                 | `~/.sdkman/candidates/lombok/...`                    |
| 7        | System-wide            | `/usr/local/share/lombok/`, `~/.local/share/lombok/` |

> 💡 **Tip:** Set `LOMBOK_JAR=/path/to/lombok.jar` in your shell profile for a universal override.

## 📋 Requirements

- **Neovim** >= 0.9.0
- **Java** runtime (`java` in your `PATH`)
- **lombok.jar** — installed via Gradle, Maven, or manually

## 📄 License

[MIT](LICENSE)
