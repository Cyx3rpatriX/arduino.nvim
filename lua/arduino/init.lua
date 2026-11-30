local config = require("arduino.config")
local cli = require("arduino.cli")
local ui = require("arduino.ui")

local M = {}
local state = { fqbn = nil, port = nil, busy = false, last = nil }

-- gcc-style errors → quickfix
local EFM = table.concat({
  "%f:%l:%c: fatal %trror: %m",
  "%f:%l:%c: %trror: %m",
  "%f:%l:%c: %tarning: %m",
}, ",")

local ERR = vim.log.levels.ERROR

-- busy state + statusline ticker -------------------------------------------

local SPIN = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
local ticker

local function refresh_statusline()
  local ok, lualine = pcall(require, "lualine")
  if ok then pcall(lualine.refresh) end
  vim.cmd("redrawstatus")
end

local function set_busy(v)
  state.busy = v
  if v and not ticker then
    ticker = vim.uv.new_timer()
    ticker:start(0, 120, vim.schedule_wrap(refresh_statusline))
  elseif not v and ticker then
    ticker:stop()
    ticker:close()
    ticker = nil
    refresh_statusline()
  end
end

function M.setup(opts)
  config.setup(opts)
  state.fqbn = config.options.fqbn
  state.port = config.options.port
end

-- helpers ---------------------------------------------------------------

local function sketch_dir()
  if not cli.available() then
    ui.notify("`" .. config.options.cli .. "` not found in PATH", ERR)
    return nil
  end
  local ext = vim.fn.expand("%:e")
  if ext ~= "ino" and ext ~= "pde" then
    ui.notify("Current buffer is not an Arduino sketch (.ino)", ERR)
    return nil
  end
  return vim.fn.expand("%:p:h")
end

function M.pick_board(cb)
  cli.list_boards(function(boards, err)
    if err then return ui.notify(err, ERR) end
    if #boards == 0 then
      return ui.notify("No boards found. Install a core: arduino-cli core install arduino:avr", ERR)
    end
    ui.select(boards, {
      prompt = "SELECT BOARD",
      format_item = function(b) return b.name .. "  [" .. b.fqbn .. "]" end,
    }, function(choice)
      if not choice then return end
      state.fqbn = choice.fqbn
      ui.notify("Board → " .. choice.name)
      if cb then cb() end
    end)
  end)
end

function M.pick_port(cb)
  cli.list_ports(function(ports, err)
    if err then return ui.notify(err, ERR) end
    if #ports == 0 then return ui.notify("No serial ports detected. Plug in your board.", ERR) end
    ui.select(ports, {
      prompt = "SELECT PORT",
      format_item = function(p)
        return p.address .. "  " .. (p.board and ("(" .. p.board .. ")") or p.label)
      end,
    }, function(choice)
      if not choice then return end
      state.port = choice.address
      if choice.fqbn and not state.fqbn then state.fqbn = choice.fqbn end
      ui.notify("Port → " .. choice.address)
      if cb then cb() end
    end)
  end)
end

function M.set_board(fqbn)
  if fqbn then
    state.fqbn = fqbn
    ui.notify("Board → " .. fqbn)
  else
    M.pick_board()
  end
end

function M.set_port(port)
  if port then
    state.port = port
    ui.notify("Port → " .. port)
  else
    M.pick_port()
  end
end

--- Make sure board (and optionally port) are set, then continue.
local function ensure(need_port, cb)
  if not state.fqbn then return M.pick_board(function() ensure(need_port, cb) end) end
  if need_port and not state.port then return M.pick_port(function() ensure(need_port, cb) end) end
  cb()
end

-- jobs ------------------------------------------------------------------

local function run_job(label, args)
  if state.busy then return ui.notify("A job is already running", vim.log.levels.WARN) end
  set_busy(true)

  local lines = {}
  if config.options.open_log then ui.log_open(label) end
  ui.log_append("$ arduino-cli " .. table.concat(args, " "))
  ui.progress_start(label)

  local function on_data(data)
    ui.log_append(data)
    vim.list_extend(lines, vim.split(data, "\r?\n", { trimempty = true }))
  end

  cli.run(args, {
    on_stdout = on_data,
    on_stderr = on_data,
    on_exit = function(res)
      set_busy(false)
      local ok = res.code == 0
      state.last = ok and "ok" or "fail"
      ui.log_status(ok, ok and (label .. " · DONE") or (label .. " · FAILED"))
      ui.progress_stop(ok, ok and "COMPLETE" or "ERRORS · :copen")
      if not ok then ui.glitch() end

      vim.fn.setqflist({}, " ", { title = "Arduino", lines = lines, efm = EFM })
      local valid = vim.tbl_filter(function(i) return i.valid == 1 end, vim.fn.getqflist())
      if #valid > 0 and config.options.qf_on_error and not ok then vim.cmd("copen") end
    end,
  })
end

function M.compile()
  local dir = sketch_dir()
  if not dir then return end
  ensure(false, function()
    run_job("COMPILE", { "compile", "--fqbn", state.fqbn, "--warnings", "default", dir })
  end)
end

function M.upload()
  local dir = sketch_dir()
  if not dir then return end
  ensure(true, function()
    run_job("UPLOAD", {
      "compile", "--upload", "--fqbn", state.fqbn, "--port", state.port,
      "--warnings", "default", dir,
    })
  end)
end

function M.monitor()
  if not cli.available() then return ui.notify("arduino-cli not found", ERR) end
  ensure(true, function()
    ui.terminal({
      config.options.cli, "monitor", "-p", state.port, "--fqbn", state.fqbn,
      "-c", "baudrate=" .. config.options.baudrate,
    }, "SERIAL " .. state.port .. " @" .. config.options.baudrate)
  end)
end

function M.toggle_log() ui.log_toggle() end

-- used by lib.lua -------------------------------------------------------

function M.is_busy() return state.busy end
M.set_busy = set_busy
function M.set_result(ok) state.last = ok and "ok" or "fail" end

-- features --------------------------------------------------------------

function M.lib(query)
  require("arduino.lib").open(query)
end

function M.new(name)
  require("arduino.new").start(name)
end

function M.dashboard()
  ui.dashboard({
    fqbn = state.fqbn,
    port = state.port,
    baud = config.options.baudrate,
    busy = state.busy,
    sketch = vim.fn.expand("%:t"),
  }, {
    c = M.compile,
    u = M.upload,
    m = M.monitor,
    l = M.toggle_log,
    b = function() M.pick_board(M.dashboard) end,
    p = function() M.pick_port(M.dashboard) end,
    i = function() M.lib() end,
    n = function() M.new() end,
  })
end

function M.glitch_test()
  ui.log_open("GLITCH TEST")
  ui.log_append({
    "$ arduino-cli compile --fqbn demo",
    "Blink.ino:7:3: error: 'foo' was not declared in this scope",
    "Blink.ino:9:1: warning: unused variable 'x'",
  })
  ui.log_status(false, "COMPILE · FAILED")
  ui.progress_stop(false, "ERRORS · :copen")
  ui.glitch()
end

-- status ----------------------------------------------------------------

function M.status()
  local b = state.fqbn or "no board"
  local p = state.port or "no port"
  return ("⚡ %s @ %s%s"):format(b, p, state.busy and " ⟳" or "")
end

function M.show_status() ui.notify(M.status()) end

--- Compact statusline string: "⚡ uno @ ttyACM0 ✔"
function M.statusline()
  local board = state.fqbn and state.fqbn:match("([^:]+)$") or "no board"
  local port = state.port and vim.fn.fnamemodify(state.port, ":t") or "no port"
  local icon = "⚡"
  local tail = ""
  if state.busy then
    icon = SPIN[math.floor(vim.uv.hrtime() / 1e8) % #SPIN + 1]
  elseif state.last == "ok" then
    tail = " ✔"
  elseif state.last == "fail" then
    tail = " ✖"
  end
  return ("%s %s @ %s%s"):format(icon, board, port, tail)
end

--- "busy" | "ok" | "fail" | "idle"
function M.statusline_state()
  if state.busy then return "busy" end
  return state.last or "idle"
end

return M
