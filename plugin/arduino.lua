if vim.g.loaded_arduino_nvim then return end
vim.g.loaded_arduino_nvim = true

if vim.fn.has("nvim-0.10") == 0 then
  vim.notify("arduino.nvim requires Neovim >= 0.10", vim.log.levels.ERROR)
  return
end

local function cmd(name, fn, opts)
  vim.api.nvim_create_user_command(name, function(o) fn(o) end, opts or {})
end

local function arg(o) return o.args ~= "" and o.args or nil end

cmd("ArduinoCompile", function() require("arduino").compile() end, { desc = "Compile sketch" })
cmd("ArduinoUpload", function() require("arduino").upload() end, { desc = "Compile + upload sketch" })
cmd("ArduinoBoard", function(o) require("arduino").set_board(arg(o)) end,
  { nargs = "?", desc = "Select board (or pass an FQBN)" })
cmd("ArduinoPort", function(o) require("arduino").set_port(arg(o)) end,
  { nargs = "?", desc = "Select serial port" })
cmd("ArduinoMonitor", function() require("arduino").monitor() end, { desc = "Open serial monitor" })
cmd("ArduinoLog", function() require("arduino").toggle_log() end, { desc = "Toggle log popup" })
cmd("ArduinoStatus", function() require("arduino").show_status() end, { desc = "Show board/port" })
cmd("ArduinoDeck", function() require("arduino").dashboard() end, { desc = "Open control deck" })
cmd("ArduinoLib", function(o) require("arduino").lib(arg(o)) end,
  { nargs = "*", desc = "Library manager (optional search query)" })
cmd("ArduinoNew", function(o) require("arduino").new(arg(o)) end,
  { nargs = "?", desc = "Create a sketch from a template" })
cmd("ArduinoGlitch", function() require("arduino").glitch_test() end,
  { desc = "Preview the glitch effect" })
