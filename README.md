# ⚡ arduino.nvim

> `CYX://ARDUINO` — write, compile, flash and monitor Arduino sketches from
> Neovim, wrapped in a neon-blue cyberpunk UI.

A Lua plugin that wraps [`arduino-cli`](https://arduino.github.io/arduino-cli/)
so you never have to open the Arduino IDE again.

## ✨ Features

- **Async compile and upload.** Neovim never freezes.
- **Neon log popup** with chamfered borders and an animated scanner bar.
- **Glitch flash** when a build fails (flicker, jitter, scrambled title).
- **Control Deck**, a one-key dashboard for board, port, state and actions.
- **Themed fuzzy picker** for boards, ports and libraries.
- **Library manager**: search, install, upgrade and uninstall.
- **Sketch templates**: Blank, Blink, Serial, Button, Analog, Fade, Servo, NeoPixel.
- **Quickfix integration.** Compiler errors and warnings are jump-able.
- **Floating serial monitor.**
- **Statusline**: native lualine component and plain helpers.
- **`:checkhealth arduino`** and full `:help arduino.nvim` docs.
- Fully themeable colors.

## 📦 Requirements

- Neovim **0.10+** (0.11+ recommended)
- [`arduino-cli`](https://arduino.github.io/arduino-cli/latest/installation/) in your `PATH`
- A core installed for your board, for example:

```sh
arduino-cli core update-index
arduino-cli core install arduino:avr
```

- A [Nerd Font](https://www.nerdfonts.com/) or any font with box-drawing and
  geometric glyphs

## 🔧 Installation

### lazy.nvim

```lua
{
  "YOUR_GITHUB_USER/arduino.nvim",
  ft = { "arduino" },
  cmd = {
    "ArduinoCompile", "ArduinoUpload", "ArduinoBoard", "ArduinoPort",
    "ArduinoMonitor", "ArduinoLog", "ArduinoStatus", "ArduinoDeck",
    "ArduinoLib", "ArduinoNew", "ArduinoGlitch",
  },
  opts = {
    fqbn = "arduino:avr:uno",
  },
}
```

### Local development

```lua
{
  dir = "~/projects/arduino.nvim",
  config = function()
    require("arduino").setup({ fqbn = "arduino:avr:uno" })
  end,
}
```

Generate the help tags once (lazy.nvim and most managers do this for you):

```vim
:helptags ~/projects/arduino.nvim/doc
```

Then verify your setup with `:checkhealth arduino`.

## 🚀 Quick start

1. `:ArduinoNew` and pick a template (or open an existing sketch)
2. `:ArduinoDeck` opens the control deck
3. Press `b` to pick a board and `p` to pick a port
4. Press `c` to compile and `u` to upload

> **Sketch layout:** `arduino-cli` requires the sketch folder to have the same
> name as the `.ino` file (`Blink/Blink.ino`). `:ArduinoNew` does this for you.

## ⌨️ Commands

| Command                | Description                                                  |
| ---------------------- | ------------------------------------------------------------ |
| `:ArduinoCompile`      | Compile the current sketch                                   |
| `:ArduinoUpload`       | Compile and upload to the selected port                      |
| `:ArduinoBoard [fqbn]` | Pick a board, or set one directly                            |
| `:ArduinoPort [port]`  | Pick a port, or set one directly                             |
| `:ArduinoMonitor`      | Open the floating serial monitor                             |
| `:ArduinoLog`          | Toggle the log popup                                         |
| `:ArduinoStatus`       | Print the current board and port                             |
| `:ArduinoDeck`         | Open the control deck                                        |
| `:ArduinoLib [query]`  | Library manager: search, install, upgrade, uninstall         |
| `:ArduinoNew [name]`   | Create a sketch from a template                              |
| `:ArduinoGlitch`       | Preview the glitch effect                                    |

If the board or port isn't set yet, compile, upload and monitor will ask for
it automatically.

## 🖥️ Control Deck keys

| Key | Action    | Key | Action     |
| --- | --------- | --- | ---------- |
| `c` | compile   | `u` | upload     |
| `m` | monitor   | `l` | log        |
| `b` | board     | `p` | port       |
| `i` | libraries | `n` | new sketch |
| `q` / `<Esc>` | close |  |  |

## 🔍 Picker keys

| Key                                | Action        |
| ---------------------------------- | ------------- |
| *type*                             | Filter list   |
| `<Down>` `<C-n>` `<Tab>` `<C-j>`   | Move down     |
| `<Up>` `<C-p>` `<S-Tab>` `<C-k>`   | Move up       |
| `<CR>`                             | Select        |
| `<Esc>` `<C-c>`                    | Cancel        |

Log popup: `q` closes it. Serial monitor: `<C-q>` closes it.

## 📚 Library manager

`:ArduinoLib` opens a menu: **Search & install**, **Installed libraries**
(upgrade or uninstall), **Update index** and **Upgrade all**.
`:ArduinoLib servo` jumps straight to search results for "servo".

## 🧪 Sketch templates

`:ArduinoNew [name]` creates `<sketchbook>/<name>/<name>.ino` and opens it.
Templates: Blank, Blink, Serial Hello, Button, Analog Read, Fade, Servo Sweep
and NeoPixel (needs the Adafruit NeoPixel library).

## ⚙️ Configuration

Defaults:

```lua
require("arduino").setup({
  cli = "arduino-cli",   -- path to the arduino-cli binary
  fqbn = nil,            -- default board, e.g. "arduino:avr:uno"
  port = nil,            -- default port, e.g. "/dev/ttyACM0" or "COM3"
  baudrate = 9600,       -- serial monitor baud rate
  open_log = true,       -- open the log popup on compile/upload
  qf_on_error = true,    -- open quickfix when errors are found
  glitch = true,         -- glitch flash on failed jobs
  glitch_ms = 450,       -- glitch duration in milliseconds
  sketchbook = nil,      -- where :ArduinoNew creates sketches (default "~/Arduino")
  colors = {
    primary = "#1f51ff", -- neon blue (borders, titles)
    accent = "#00f0ff",  -- cyan (text)
    ok = "#39ff14",      -- neon green (success)
    err = "#ff2a6d",     -- neon pink (errors)
    -- bg = "#0a0a12",   -- optional popup background
  },
})
```

## 📊 Statusline

### lualine (native component)

```lua
require("lualine").setup({
  sections = {
    lualine_x = { "arduino", "encoding", "filetype" },
  },
})
```

Shows `⚡ uno @ ttyACM0`, with a spinner while a job runs and `✔` / `✖`
after it. Colors follow your arduino.nvim theme and the component only
appears in `.ino` buffers. Override with `cond` or `color` as usual.

### Plain statusline

```vim
set statusline+=%{v:lua.require'arduino'.statusline()}
```

### Other plugins

Use `require("arduino").statusline()` for the text and
`require("arduino").statusline_state()` (`"busy"`, `"ok"`, `"fail"`,
`"idle"`) for coloring.

## 🎹 Suggested keymaps

```lua
vim.keymap.set("n", "<leader>ad", "<cmd>ArduinoDeck<cr>",    { desc = "Arduino deck" })
vim.keymap.set("n", "<leader>ac", "<cmd>ArduinoCompile<cr>", { desc = "Arduino compile" })
vim.keymap.set("n", "<leader>au", "<cmd>ArduinoUpload<cr>",  { desc = "Arduino upload" })
vim.keymap.set("n", "<leader>am", "<cmd>ArduinoMonitor<cr>", { desc = "Arduino monitor" })
vim.keymap.set("n", "<leader>al", "<cmd>ArduinoLib<cr>",     { desc = "Arduino libraries" })
vim.keymap.set("n", "<leader>an", "<cmd>ArduinoNew<cr>",     { desc = "Arduino new sketch" })
```

## 🩺 Troubleshooting

Run `:checkhealth arduino` first. It checks Neovim, `arduino-cli`, installed
cores, your sketchbook and serial permissions.

- **`arduino-cli not found in PATH`**: install it, or set `cli = "/full/path/to/arduino-cli"`.
- **`No boards found`**: install a core, e.g. `arduino-cli core install arduino:avr`.
- **`No serial ports detected`**: check the cable, and on Linux make sure your
  user is in the `dialout` group (`sudo usermod -aG dialout $USER`, then re-login).
- **Upload fails with "permission denied"**: same `dialout` fix as above.
- **`Current buffer is not an Arduino sketch`**: run the command from a `.ino`
  or `.pde` buffer.
- **Border glyphs look broken**: use a font with box-drawing and geometric shapes.

## 🗺️ Roadmap

- [x] Library manager popup
- [x] Native lualine component
- [x] Glitch flash on build errors
- [x] Sketch templates (`:ArduinoNew`)
- [x] `:checkhealth arduino`
- [ ] Telescope / fzf-lua pickers (optional)
- [ ] Per-project config (`.arduino.nvim.json`)

## 🤝 Contributing

Issues and pull requests are welcome. Please run `:checkhealth arduino` and
include your Neovim and `arduino-cli` versions when reporting a bug.

## 📄 License

MIT. See [LICENSE](LICENSE).
