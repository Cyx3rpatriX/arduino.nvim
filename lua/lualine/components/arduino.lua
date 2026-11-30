-- lualine component for arduino.nvim
local M = require("lualine.component"):extend()

local function default_color()
  local ok, config = pcall(require, "arduino.config")
  local c = ok and config.options.colors
    or { primary = "#1f51ff", accent = "#00f0ff", ok = "#39ff14", err = "#ff2a6d" }
  local state = require("arduino").statusline_state()
  local map = { busy = c.accent, ok = c.ok, fail = c.err, idle = c.primary }
  return { fg = map[state] or c.primary, gui = "bold" }
end

local function default_cond()
  return vim.bo.filetype == "arduino" or vim.fn.expand("%:e") == "ino"
end

function M:init(options)
  options = options or {}
  options.color = options.color or default_color
  options.cond = options.cond or default_cond
  M.super.init(self, options)
end

function M:update_status()
  return require("arduino").statusline()
end

return M
