-- arduino.nvim library manager (wraps `arduino-cli lib ...`)
local cli = require("arduino.cli")
local ui = require("arduino.ui")

local M = {}

local ERR = vim.log.levels.ERROR
local WARN = vim.log.levels.WARN

local function trunc(s, n)
  s = ((s or ""):gsub("%s+", " "))
  if vim.fn.strdisplaywidth(s) > n then return vim.fn.strcharpart(s, 0, n - 1) .. "…" end
  return s
end

-- parsers (handle newer and older arduino-cli JSON shapes) ----------------

local function parse_installed(data)
  local list = (data and data.installed_libraries) or data or {}
  local out = {}
  for _, e in ipairs(list) do
    local lib = e.library or e
    if lib.name then
      table.insert(out, {
        name = lib.name,
        version = lib.version or "?",
        author = lib.author or "",
        sentence = lib.sentence or "",
      })
    end
  end
  table.sort(out, function(a, b) return a.name:lower() < b.name:lower() end)
  return out
end

local function parse_search(data)
  local list = (data and data.libraries) or {}
  local out = {}
  for _, l in ipairs(list) do
    local latest = l.latest
    if not latest and l.releases then
      local versions = vim.tbl_keys(l.releases)
      table.sort(versions)
      latest = l.releases[versions[#versions]]
    end
    latest = latest or {}
    if l.name then
      table.insert(out, {
        name = l.name,
        version = latest.version or "?",
        author = latest.author or "",
        sentence = latest.sentence or "",
      })
    end
  end
  return out
end

local function fmt(l)
  return ("%s  v%s  %s"):format(l.name, l.version, trunc(l.sentence, 44))
end

-- job runner (log popup + progress bar) -----------------------------------

local function run(label, args, after)
  local app = require("arduino")
  if app.is_busy() then return ui.notify("A job is already running", WARN) end
  app.set_busy(true)

  ui.log_open(label)
  ui.log_append("$ arduino-cli " .. table.concat(args, " "))
  ui.progress_start(label)

  local function on_data(data) ui.log_append(data) end

  cli.run(args, {
    on_stdout = on_data,
    on_stderr = on_data,
    on_exit = function(res)
      app.set_busy(false)
      local ok = res.code == 0
      app.set_result(ok)
      ui.log_status(ok, label .. (ok and " · DONE" or " · FAILED"))
      ui.progress_stop(ok, ok and "COMPLETE" or "FAILED")
      if not ok then ui.glitch() end
      if ok and after then after() end
    end,
  })
end

-- actions -------------------------------------------------------------------

function M.update_index()
  run("LIB INDEX", { "lib", "update-index" })
end

function M.upgrade_all()
  run("LIB UPGRADE ALL", { "lib", "upgrade" })
end

local function installed_actions(lib)
  ui.select({
    { label = "⇪  Upgrade", fn = function() run("UPGRADE " .. lib.name, { "lib", "upgrade", lib.name }) end },
    { label = "✖  Uninstall", fn = function() run("UNINSTALL " .. lib.name, { "lib", "uninstall", lib.name }) end },
    { label = "↩  Back", fn = function() M.installed() end },
  }, {
    prompt = lib.name:upper() .. " v" .. lib.version,
    format_item = function(i) return i.label end,
  }, function(choice)
    if choice then choice.fn() end
  end)
end

function M.installed()
  ui.notify("Reading installed libraries…")
  cli.json({ "lib", "list" }, function(data, err)
    if err then return ui.notify(err, ERR) end
    local libs = parse_installed(data)
    if #libs == 0 then return ui.notify("No libraries installed yet. Try :ArduinoLib <name>", WARN) end
    ui.select(libs, { prompt = "INSTALLED LIBRARIES", format_item = fmt }, function(choice)
      if choice then installed_actions(choice) end
    end)
  end)
end

function M.search(query)
  if not query or query == "" then
    return ui.input({ prompt = "LIB SEARCH" }, function(q)
      if q and q ~= "" then M.search(q) end
    end)
  end

  ui.notify("Searching '" .. query .. "'…")
  cli.json({ "lib", "search", query }, function(data, err)
    if err then return ui.notify(err, ERR) end
    local libs = parse_search(data)
    if #libs == 0 then return ui.notify("No libraries match '" .. query .. "'", WARN) end
    ui.select(libs, {
      prompt = ("RESULTS · %s (%d)"):format(query, #libs),
      format_item = fmt,
    }, function(choice)
      if choice then run("INSTALL " .. choice.name, { "lib", "install", choice.name }) end
    end)
  end)
end

function M.open(query)
  if not cli.available() then
    return ui.notify("arduino-cli not found in PATH", ERR)
  end
  if query and query ~= "" then return M.search(query) end

  ui.select({
    { label = "⌕  Search & install", fn = function() M.search() end },
    { label = "▤  Installed libraries", fn = function() M.installed() end },
    { label = "⟳  Update index", fn = function() M.update_index() end },
    { label = "⇪  Upgrade all", fn = function() M.upgrade_all() end },
  }, {
    prompt = "LIBRARY MANAGER",
    format_item = function(i) return i.label end,
  }, function(choice)
    if choice then choice.fn() end
  end)
end

return M
