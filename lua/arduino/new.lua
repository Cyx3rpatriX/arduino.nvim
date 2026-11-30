-- :ArduinoNew - create a sketch from a template
local config = require("arduino.config")
local ui = require("arduino.ui")
local templates = require("arduino.templates")

local M = {}
local WARN = vim.log.levels.WARN
local ERR = vim.log.levels.ERROR

local function sketchbook()
  return vim.fn.expand(config.options.sketchbook or "~/Arduino")
end

-- letters, digits, _ - . (max 63 chars), as arduino-cli expects
local function valid_name(name)
  return #name > 0 and #name <= 63 and name:match("^[%w_][%w_%-%.]*$") ~= nil
end

local function open(file)
  vim.cmd.edit(vim.fn.fnameescape(file))
end

local function create(name, tpl)
  local dir = sketchbook() .. "/" .. name
  local file = dir .. "/" .. name .. ".ino"

  local function write()
    local code = tpl.code:gsub("{{name}}", function() return name end)
    if vim.fn.mkdir(dir, "p") == 0 and vim.fn.isdirectory(dir) == 0 then
      return ui.notify("Could not create " .. dir, ERR)
    end
    local ok = pcall(vim.fn.writefile, vim.split(code, "\n", { plain = true }), file)
    if not ok then return ui.notify("Could not write " .. file, ERR) end
    open(file)
    ui.notify(("Created %s (%s)"):format(name, tpl.name))
    if tpl.needs then
      ui.notify("This template needs the '" .. tpl.needs .. "' library. Try :ArduinoLib", WARN)
    end
  end

  if vim.uv.fs_stat(file) then
    return ui.select({
      { label = "Open existing sketch", fn = function() open(file) end },
      { label = "Cancel", fn = function() end },
    }, {
      prompt = name:upper() .. " ALREADY EXISTS",
      format_item = function(i) return i.label end,
    }, function(choice)
      if choice then choice.fn() end
    end)
  end

  write()
end

local function pick_template(name)
  ui.select(templates, {
    prompt = "TEMPLATE · " .. name,
    format_item = function(t)
      return ("%-13s %s%s"):format(t.name, t.desc, t.needs and ("  [needs " .. t.needs .. "]") or "")
    end,
  }, function(tpl)
    if tpl then create(name, tpl) end
  end)
end

function M.start(name)
  if name and name ~= "" then
    name = vim.trim(name)
    if not valid_name(name) then
      return ui.notify("Invalid name. Use letters, digits, _ - . (max 63 chars)", WARN)
    end
    return pick_template(name)
  end

  ui.input({ prompt = "NEW SKETCH NAME" }, function(input)
    if not input then return end
    input = vim.trim(input)
    if not valid_name(input) then
      return ui.notify("Invalid name. Use letters, digits, _ - . (max 63 chars)", WARN)
    end
    pick_template(input)
  end)
end

return M
