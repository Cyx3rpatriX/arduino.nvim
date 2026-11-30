-- arduino.nvim UI layer: cyberpunk popups, progress, glitch, deck, picker, input
local config = require("arduino.config")
local M = {}

local S = { buf = nil, win = nil, title = "IDLE", timer = nil, base = nil, glitching = false }

-- chamfered neon border: TL, T, TR, R, BR, B, BL, L
M.border = { "◢", "━", "◣", "┃", "◤", "━", "◥", "┃" }

local SPIN = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
local NS = vim.api.nvim_create_namespace("arduino_ui")

local function hl()
  local c = config.options.colors
  local bg = c.bg or "#0a0a12"
  local set = vim.api.nvim_set_hl
  set(0, "ArduinoBorder", { fg = c.primary, bg = bg })
  set(0, "ArduinoNormal", { fg = c.accent, bg = bg })
  set(0, "ArduinoTitle", { fg = bg, bg = c.primary, bold = true })
  set(0, "ArduinoOk", { fg = bg, bg = c.ok, bold = true })
  set(0, "ArduinoErr", { fg = bg, bg = c.err, bold = true })
  set(0, "ArduinoFooter", { fg = c.accent, bg = bg, bold = true })
  set(0, "ArduinoLabel", { fg = "#5f7fff", bg = bg })
  set(0, "ArduinoValue", { fg = "#e6f1ff", bg = bg })
  set(0, "ArduinoKey", { fg = c.err, bg = bg, bold = true })
  set(0, "ArduinoDim", { fg = "#3a4580", bg = bg })
  set(0, "ArduinoOkText", { fg = c.ok, bg = bg, bold = true })
  set(0, "ArduinoTitleText", { fg = c.primary, bg = bg, bold = true })
  set(0, "ArduinoSel", { fg = bg, bg = c.accent, bold = true })
  set(0, "ArduinoErrText", { fg = c.err, bold = true })
  set(0, "ArduinoWarnText", { fg = "#ffd400" })
end

local function valid_win() return S.win and vim.api.nvim_win_is_valid(S.win) end
local function valid_buf() return S.buf and vim.api.nvim_buf_is_valid(S.buf) end

local function title(text, group)
  return { { " ⚡ CYX://ARDUINO · " .. text .. " ", group or "ArduinoTitle" } }
end

local WINHL = "Normal:ArduinoNormal,FloatBorder:ArduinoBorder,CursorLine:ArduinoSel"

function M.notify(msg, level)
  vim.notify("[arduino] " .. msg, level or vim.log.levels.INFO)
end

-- LOG POPUP ---------------------------------------------------------------

function M.log_open(label, keep)
  hl()
  if not valid_buf() then
    S.buf = vim.api.nvim_create_buf(false, true)
    vim.bo[S.buf].bufhidden = "hide"
    vim.bo[S.buf].filetype = "arduinolog"
    vim.keymap.set("n", "q", M.log_close, { buffer = S.buf, nowait = true })
  end
  if not valid_win() then
    local w = math.floor(vim.o.columns * 0.7)
    local h = math.floor(vim.o.lines * 0.4)
    local col = math.floor((vim.o.columns - w) / 2)
    local row = vim.o.lines - h - 4
    S.base = { row = row, col = col }
    S.win = vim.api.nvim_open_win(S.buf, false, {
      relative = "editor",
      width = w,
      height = h,
      col = col,
      row = row,
      style = "minimal",
      border = M.border,
      title = title(label or S.title),
      title_pos = "center",
    })
    vim.wo[S.win].winhighlight = WINHL
    vim.wo[S.win].wrap = true
  else
    M.log_title(label or S.title)
  end
  if not keep then
    vim.api.nvim_buf_clear_namespace(S.buf, NS, 0, -1)
    vim.bo[S.buf].modifiable = true
    vim.api.nvim_buf_set_lines(S.buf, 0, -1, false, {})
    vim.bo[S.buf].modifiable = false
  end
end

function M.log_title(text, group)
  S.title = text
  if valid_win() then
    vim.api.nvim_win_set_config(S.win, { title = title(text, group), title_pos = "center" })
  end
end

function M.log_append(text)
  if not valid_buf() then return end
  local lines = type(text) == "table" and text or vim.split(text, "\r?\n", { trimempty = true })
  if #lines == 0 then return end

  local start = vim.api.nvim_buf_line_count(S.buf)
  vim.bo[S.buf].modifiable = true
  vim.api.nvim_buf_set_lines(S.buf, -1, -1, false, lines)
  vim.bo[S.buf].modifiable = false

  for i, l in ipairs(lines) do
    local group
    if l:find("error", 1, true) or l:find("Error", 1, true) then
      group = "ArduinoErrText"
    elseif l:find("warning", 1, true) then
      group = "ArduinoWarnText"
    end
    if group then
      vim.api.nvim_buf_set_extmark(S.buf, NS, start + i - 1, 0, { line_hl_group = group })
    end
  end

  if valid_win() then
    vim.api.nvim_win_set_cursor(S.win, { vim.api.nvim_buf_line_count(S.buf), 0 })
  end
end

function M.log_status(ok, label)
  M.log_title(label or (ok and "SUCCESS" or "FAILED"), ok and "ArduinoOk" or "ArduinoErr")
end

function M.log_close()
  if valid_win() then vim.api.nvim_win_close(S.win, true) end
  S.win = nil
end

function M.log_toggle()
  if valid_win() then
    M.log_close()
  elseif valid_buf() then
    M.log_open(S.title, true)
  else
    M.notify("Nothing logged yet")
  end
end

-- PROGRESS (animated footer on the log popup) ------------------------------

function M.progress_start(label)
  M.progress_stop()
  local i, width = 0, 24
  local span = width - 4
  S.timer = vim.uv.new_timer()
  S.timer:start(0, 80, vim.schedule_wrap(function()
    if not S.timer or not valid_win() then return end
    i = i + 1
    local pos = i % (span * 2)
    if pos > span then pos = span * 2 - pos end
    local bar = {}
    for k = 0, width - 1 do
      bar[#bar + 1] = (k >= pos and k < pos + 4) and "▰" or "▱"
    end
    local text = (" %s %s %s "):format(SPIN[i % #SPIN + 1], label, table.concat(bar))
    pcall(vim.api.nvim_win_set_config, S.win, {
      footer = { { text, "ArduinoFooter" } },
      footer_pos = "center",
    })
  end))
end

function M.progress_stop(ok, label)
  if S.timer then
    S.timer:stop()
    S.timer:close()
    S.timer = nil
  end
  if valid_win() and label then
    local bar = string.rep(ok and "▰" or "▱", 24)
    pcall(vim.api.nvim_win_set_config, S.win, {
      footer = { { (" %s %s "):format(label, bar), ok and "ArduinoOk" or "ArduinoErr" } },
      footer_pos = "center",
    })
  end
end

-- GLITCH FLASH --------------------------------------------------------------

local GLYPHS = vim.fn.split("▓▒░█▌▐╳#@%&$01<>/", [[\zs]])

local function scramble(text, amount)
  local chars = vim.fn.split(text, [[\zs]])
  for i, ch in ipairs(chars) do
    if ch ~= " " and math.random() < amount then
      chars[i] = GLYPHS[math.random(#GLYPHS)]
    end
  end
  return table.concat(chars)
end

function M.glitch()
  if not config.options.glitch or not valid_win() or S.glitching then return end
  S.glitching = true
  math.randomseed(vim.uv.hrtime() % 2147483647)

  local c = config.options.colors
  local bg = c.bg or "#0a0a12"
  local palette = { c.err, c.err, c.primary, c.accent, "#ffffff" }
  local base = S.base or { row = 0, col = 0 }
  local frames = math.max(4, math.floor((config.options.glitch_ms or 450) / 45))
  local n = 0
  local timer = vim.uv.new_timer()

  local function finish()
    if timer then
      timer:stop()
      timer:close()
      timer = nil
    end
    S.glitching = false
    hl()
    if valid_win() then
      pcall(vim.api.nvim_win_set_config, S.win, { relative = "editor", row = base.row, col = base.col })
      M.log_title(S.title, "ArduinoErr")
    end
  end

  timer:start(0, 45, vim.schedule_wrap(function()
    if not valid_win() then return finish() end
    n = n + 1
    if n > frames then return finish() end

    vim.api.nvim_set_hl(0, "ArduinoBorder", { fg = palette[math.random(#palette)], bg = bg })

    local dcol = (n % 2 == 0) and 0 or math.random(-2, 2)
    local drow = (math.random() < 0.25) and math.random(-1, 1) or 0
    pcall(vim.api.nvim_win_set_config, S.win, {
      relative = "editor",
      row = base.row + drow,
      col = base.col + dcol,
      title = { { scramble(" ⚡ CYX://ARDUINO · " .. S.title .. " ", 0.3), "ArduinoErr" } },
      title_pos = "center",
    })
  end))
end

-- SERIAL TERMINAL ----------------------------------------------------------

function M.terminal(cmd, label)
  hl()
  local buf = vim.api.nvim_create_buf(false, true)
  local w = math.floor(vim.o.columns * 0.7)
  local h = math.floor(vim.o.lines * 0.5)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = w,
    height = h,
    col = math.floor((vim.o.columns - w) / 2),
    row = math.floor((vim.o.lines - h) / 2),
    style = "minimal",
    border = M.border,
    title = title(label or "TERMINAL"),
    title_pos = "center",
    footer = { { " <C-q> close ", "ArduinoFooter" } },
    footer_pos = "center",
  })
  vim.wo[win].winhighlight = WINHL

  local jobopts = {
    on_exit = function()
      if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
    end,
  }
  if vim.fn.has("nvim-0.11") == 1 then
    jobopts.term = true
    vim.fn.jobstart(cmd, jobopts)
  else
    vim.fn.termopen(cmd, jobopts)
  end

  vim.keymap.set("t", "<C-q>", function()
    if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
  end, { buffer = buf, desc = "Close serial monitor" })
  vim.cmd("startinsert")
end

-- CONTROL DECK (dashboard) -------------------------------------------------

local function render(buf, rows)
  local lines = {}
  for i, row in ipairs(rows) do
    local s = ""
    for _, seg in ipairs(row) do s = s .. seg[1] end
    lines[i] = s
  end
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(buf, NS, 0, -1)
  for i, row in ipairs(rows) do
    local col = 0
    for _, seg in ipairs(row) do
      local len = #seg[1]
      if seg[2] and len > 0 then
        vim.api.nvim_buf_set_extmark(buf, NS, i - 1, col, { end_col = col + len, hl_group = seg[2] })
      end
      col = col + len
    end
  end
end

function M.dashboard(info, actions)
  hl()
  local state_txt, state_hl = "● READY", "ArduinoOkText"
  if info.busy then state_txt, state_hl = "⟳ BUSY", "ArduinoKey" end

  local function kv(k, v, vhl)
    return { { "  " .. ("%-8s"):format(k), "ArduinoLabel" }, { v, vhl or "ArduinoValue" } }
  end
  local function key(k, label)
    return { { "[" .. k .. "]", "ArduinoKey" }, { " " .. ("%-10s"):format(label), "ArduinoValue" } }
  end
  local function pair(a, b)
    local r = { { "  ", nil } }
    vim.list_extend(r, a)
    vim.list_extend(r, b)
    return r
  end

  local rows = {
    {},
    { { "   ░▒▓ CONTROL DECK ▓▒░", "ArduinoTitleText" } },
    {},
    kv("SKETCH", (info.sketch and info.sketch ~= "") and info.sketch or "—"),
    kv("BOARD", info.fqbn or "— not set —"),
    kv("PORT", info.port or "— not set —"),
    kv("BAUD", tostring(info.baud or 9600)),
    kv("STATE", state_txt, state_hl),
    {},
    { { "  " .. string.rep("─", 42), "ArduinoDim" } },
    pair(key("c", "compile"), key("u", "upload")),
    pair(key("m", "monitor"), key("l", "log")),
    pair(key("b", "board"), key("p", "port")),
    pair(key("i", "libraries"), key("n", "new sketch")),
    pair(key("q", "close"), {}),
    {},
  }

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  render(buf, rows)

  local w, h = 48, #rows
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = w,
    height = h,
    col = math.floor((vim.o.columns - w) / 2),
    row = math.floor((vim.o.lines - h) / 2),
    style = "minimal",
    border = M.border,
    title = title("DECK"),
    title_pos = "center",
  })
  vim.wo[win].winhighlight = WINHL

  local function close()
    if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
  end
  vim.keymap.set("n", "q", close, { buffer = buf, nowait = true })
  vim.keymap.set("n", "<Esc>", close, { buffer = buf, nowait = true })
  for k, fn in pairs(actions or {}) do
    vim.keymap.set("n", k, function()
      close()
      vim.schedule(fn)
    end, { buffer = buf, nowait = true })
  end
end

-- THEMED PICKER (fuzzy filter) ---------------------------------------------

function M.select(items, opts, on_choice)
  hl()
  opts = opts or {}
  local fmt = opts.format_item or tostring
  local labels, longest = {}, 24
  for i, item in ipairs(items) do
    labels[i] = fmt(item)
    longest = math.max(longest, vim.fn.strdisplaywidth(labels[i]))
  end

  local width = math.min(longest + 4, vim.o.columns - 8)
  local height = math.max(1, math.min(#items, 14))
  local row = math.max(0, math.floor((vim.o.lines - height - 6) / 2))
  local col = math.floor((vim.o.columns - width) / 2)

  local ibuf = vim.api.nvim_create_buf(false, true)
  local lbuf = vim.api.nvim_create_buf(false, true)
  vim.bo[ibuf].bufhidden = "wipe"
  vim.bo[lbuf].bufhidden = "wipe"

  local iwin = vim.api.nvim_open_win(ibuf, true, {
    relative = "editor", width = width, height = 1, row = row, col = col,
    style = "minimal", border = M.border,
    title = title(opts.prompt or "SELECT"), title_pos = "center",
  })
  local lwin = vim.api.nvim_open_win(lbuf, false, {
    relative = "editor", width = width, height = height, row = row + 3, col = col,
    style = "minimal", border = M.border, focusable = false,
  })
  vim.wo[iwin].winhighlight = WINHL
  vim.wo[lwin].winhighlight = WINHL
  vim.wo[lwin].cursorline = true
  vim.wo[lwin].wrap = false

  local filtered, sel, done = {}, 1, false

  local function refresh()
    local q = (vim.api.nvim_buf_get_lines(ibuf, 0, 1, false)[1] or ""):lower()
    local terms = vim.split(q, "%s+", { trimempty = true })
    filtered = {}
    for i, l in ipairs(labels) do
      local ll, ok = l:lower(), true
      for _, t in ipairs(terms) do
        if not ll:find(t, 1, true) then
          ok = false
          break
        end
      end
      if ok then filtered[#filtered + 1] = i end
    end
    sel = math.max(1, math.min(sel, #filtered))

    local lines = {}
    for n, i in ipairs(filtered) do lines[n] = "  " .. labels[i] end
    if #lines == 0 then lines = { "  // NO MATCHES" } end

    vim.bo[lbuf].modifiable = true
    vim.api.nvim_buf_set_lines(lbuf, 0, -1, false, lines)
    vim.bo[lbuf].modifiable = false
    pcall(vim.api.nvim_win_set_cursor, lwin, { sel, 0 })
    pcall(vim.api.nvim_win_set_config, lwin, {
      footer = { { (" %d/%d · ↑↓ move · ⏎ select · esc "):format(#filtered, #items), "ArduinoFooter" } },
      footer_pos = "center",
    })
  end

  local function move(d)
    if #filtered == 0 then return end
    sel = math.max(1, math.min(sel + d, #filtered))
    pcall(vim.api.nvim_win_set_cursor, lwin, { sel, 0 })
  end

  local function close()
    if done then return false end
    done = true
    vim.cmd("stopinsert")
    for _, w in ipairs({ iwin, lwin }) do
      if vim.api.nvim_win_is_valid(w) then vim.api.nvim_win_close(w, true) end
    end
    return true
  end

  local function confirm()
    local idx = filtered[sel]
    if not idx then return end
    if close() then vim.schedule(function() on_choice(items[idx], idx) end) end
  end

  local function cancel()
    if close() then vim.schedule(function() on_choice(nil, nil) end) end
  end

  local function map(modes, lhs, fn)
    vim.keymap.set(modes, lhs, fn, { buffer = ibuf, nowait = true })
  end
  map({ "i", "n" }, "<CR>", confirm)
  map({ "i", "n" }, "<Esc>", cancel)
  map({ "i", "n" }, "<C-c>", cancel)
  for _, k in ipairs({ "<Down>", "<C-n>", "<Tab>", "<C-j>" }) do map({ "i", "n" }, k, function() move(1) end) end
  for _, k in ipairs({ "<Up>", "<C-p>", "<S-Tab>", "<C-k>" }) do map({ "i", "n" }, k, function() move(-1) end) end
  map("n", "q", cancel)
  map("n", "j", function() move(1) end)
  map("n", "k", function() move(-1) end)

  vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, { buffer = ibuf, callback = refresh })
  vim.api.nvim_create_autocmd("BufLeave", {
    buffer = ibuf,
    once = true,
    callback = function() vim.schedule(cancel) end,
  })

  refresh()
  vim.cmd("startinsert")
end

-- THEMED INPUT -------------------------------------------------------------

function M.input(opts, on_confirm)
  hl()
  opts = opts or {}
  local width = math.min(56, vim.o.columns - 8)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  if opts.default then vim.api.nvim_buf_set_lines(buf, 0, -1, false, { opts.default }) end

  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = 1,
    row = math.floor(vim.o.lines / 2) - 2,
    col = math.floor((vim.o.columns - width) / 2),
    style = "minimal",
    border = M.border,
    title = title(opts.prompt or "INPUT"),
    title_pos = "center",
    footer = { { " ⏎ confirm · esc cancel ", "ArduinoFooter" } },
    footer_pos = "center",
  })
  vim.wo[win].winhighlight = WINHL

  local done = false
  local function close()
    if done then return false end
    done = true
    vim.cmd("stopinsert")
    if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
    return true
  end
  local function confirm()
    local text = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] or ""
    if close() then vim.schedule(function() on_confirm(text) end) end
  end
  local function cancel()
    if close() then vim.schedule(function() on_confirm(nil) end) end
  end

  vim.keymap.set({ "i", "n" }, "<CR>", confirm, { buffer = buf, nowait = true })
  for _, lhs in ipairs({ "<Esc>", "<C-c>" }) do
    vim.keymap.set({ "i", "n" }, lhs, cancel, { buffer = buf, nowait = true })
  end
  vim.api.nvim_create_autocmd("BufLeave", {
    buffer = buf,
    once = true,
    callback = function() vim.schedule(cancel) end,
  })

  vim.cmd("startinsert!")
end

return M
