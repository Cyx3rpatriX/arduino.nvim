-- :checkhealth arduino
local M = {}
local h = vim.health

local function run(cmd)
  local ok, res = pcall(function() return vim.system(cmd, { text = true }):wait(8000) end)
  if not ok or not res then return nil end
  return res
end

function M.check()
  h.start("arduino.nvim")

  -- Neovim
  local v = vim.version()
  local vstr = ("%d.%d.%d"):format(v.major, v.minor, v.patch)
  if vim.fn.has("nvim-0.10") == 1 then
    h.ok("Neovim " .. vstr)
  else
    h.error("Neovim " .. vstr .. " is too old", { "arduino.nvim needs Neovim 0.10 or newer" })
  end
  if vim.fn.has("nvim-0.11") == 0 then
    h.info("Neovim 0.11+ is recommended (uses termopen fallback on 0.10)")
  end

  -- arduino-cli
  local config = require("arduino.config")
  local exe = config.options.cli
  if vim.fn.executable(exe) == 0 then
    h.error("`" .. exe .. "` not found", {
      "Install arduino-cli: https://arduino.github.io/arduino-cli/latest/installation/",
      "Or set `cli = '/full/path/to/arduino-cli'` in setup()",
    })
    return
  end
  local ver = run({ exe, "version" })
  if ver and ver.code == 0 then
    h.ok(vim.trim(ver.stdout or exe))
  else
    h.warn("Could not read `" .. exe .. " version`")
  end

  -- cores
  local cores = run({ exe, "core", "list", "--format", "json" })
  if cores and cores.code == 0 then
    local okj, data = pcall(vim.json.decode, cores.stdout or "")
    local list = okj and ((data and data.platforms) or data) or {}
    if type(list) == "table" and #list > 0 then
      local ids = {}
      for _, p in ipairs(list) do
        ids[#ids + 1] = ("%s@%s"):format(p.id or "?", p.installed_version or p.installed or "?")
      end
      h.ok("Installed cores: " .. table.concat(ids, ", "))
    else
      h.warn("No board cores installed", {
        "arduino-cli core update-index",
        "arduino-cli core install arduino:avr",
      })
    end
  else
    h.warn("Could not list cores")
  end

  -- config
  if config.options.fqbn then
    h.ok("Default board: " .. config.options.fqbn)
  else
    h.info("No default board set (you will be asked on first use)")
  end
  local sb = vim.fn.expand(config.options.sketchbook or "~/Arduino")
  if vim.fn.isdirectory(sb) == 1 then
    h.ok("Sketchbook: " .. sb)
  else
    h.info("Sketchbook " .. sb .. " does not exist yet (created on first :ArduinoNew)")
  end

  -- serial permissions (Linux)
  if vim.fn.has("linux") == 1 then
    local groups = run({ "id", "-nG" })
    local g = groups and groups.stdout or ""
    if g:find("dialout", 1, true) or g:find("uucp", 1, true) then
      h.ok("User can access serial ports (dialout/uucp group)")
    else
      h.warn("User is not in the `dialout` group; uploads may fail with 'permission denied'", {
        "sudo usermod -aG dialout $USER   (then log out and back in)",
      })
    end
  end

  -- optional
  if pcall(require, "lualine") then
    h.ok("lualine found: add `'arduino'` to a lualine section")
  else
    h.info("lualine not found (optional). Use require('arduino').statusline() instead")
  end
end

return M
