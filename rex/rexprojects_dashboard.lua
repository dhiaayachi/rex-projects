-- The rex-projects dashboard as a Rex Lua block: draws what `rex-proj dash <project> --model` prints.
local style = rex.tui.style
local styles = {}

local function sty(bold, dim, fg, reverse)
  local key = (bold and "b" or "") .. (dim and "d" or "") .. (reverse and "r" or "") .. tostring(fg)
  if not styles[key] then
    styles[key] = style{ bold = bold or nil, dim = dim or nil, fg = fg, reverse = reverse or nil }
  end
  return styles[key]
end

-- rex-proj renders lines with SGR codes; turn them into styled spans.
local function spans(line, selected)
  local out, bold, dim, fg, pos = {}, false, false, nil, 1
  while true do
    local s, e, codes = line:find("\27%[([%d;]*)m", pos)
    local text = line:sub(pos, (s or 0) - 1)
    if text ~= "" then out[#out + 1] = sty(bold, dim, fg, selected)(text) end
    if not s then break end
    local list = {}
    for c in codes:gmatch("%d+") do list[#list + 1] = tonumber(c) end
    if #list == 0 then list = { 0 } end
    local i = 1
    while i <= #list do
      local c = list[i]
      if c == 0 then bold, dim, fg = false, false, nil
      elseif c == 1 then bold = true
      elseif c == 2 then dim = true
      elseif c == 22 then bold, dim = false, false
      elseif c >= 30 and c <= 37 then fg = c - 30
      elseif c == 39 then fg = nil
      elseif c >= 90 and c <= 97 then fg = c - 82
      elseif c == 38 and list[i + 1] == 5 and list[i + 2] then fg = list[i + 2]; i = i + 2
      end
      i = i + 1
    end
    pos = e + 1
  end
  return out
end

local function width(line)
  return #(line:gsub("\27%[[%d;]*m", ""):gsub("[\128-\191]", ""))
end

local function row_key(row)
  return row.task and ("task:" .. row.task) or ("url:" .. tostring(row.url))
end

local function login_env(self)
  if self.cache.env == nil then
    local ok, path = pcall(rex.exec.login_path)
    self.cache.env = (ok and type(path) == "string" and path ~= "") and { PATH = path } or false
  end
  return self.cache.env or nil
end

local function changed(self)
  self.state.updated = (self.state.updated or 0) + 1
end

-- Runs `rex-proj dash <project> --model` once. A plugin's commands end with the callback that started
-- them, and a callback that waits holds up the block's keys, so the block polls instead of streaming.
local function poll(self, refresh)
  local o = self.options or {}
  if not o.project or not o.bin then
    self.cache.error = "the block needs the options project and bin; reopen it with rex-proj init"
    return changed(self)
  end
  local argv = { o.bin, "dash", o.project, "--model" }
  if refresh then argv[#argv + 1] = "--refresh" end
  local r, err = rex.exec(argv, { env = login_env(self), timeout = 60 })
  local problem
  if not r then
    problem = "cannot run rex-proj: " .. tostring(err)
  elseif r.code ~= 0 then
    problem = "rex-proj dash failed: " .. ((r.stderr or ""):gsub("%s+$", ""):match("[^\n]*$") or ("exit " .. tostring(r.code)))
  elseif r.stdout ~= self.cache.raw then
    local ok, m = pcall(rex.json.decode, r.stdout)
    if ok and type(m) == "table" and m.variants then
      self.cache.model, self.cache.raw = m, r.stdout
      changed(self)
    else
      problem = "rex-proj dash printed something that is not a dashboard"
    end
  end
  if problem ~= self.cache.error then
    self.cache.error = problem
    changed(self)
  end
end

-- Rex restores the block itself after a server restart, but its coordinator comes back without its watch:
-- ask it to reconcile, retrying while its agent is still starting.
local function wake(self, try)
  local o = self.options or {}
  local r = rex.exec({ o.bin, "wake", o.project }, { env = login_env(self), timeout = 30 })
  if r and (r.stdout or ""):find("no agent runs") and try < 6 then
    self:after(20, function() wake(self, try + 1) end)
  end
end

local function after_server_restart(self)
  local status = rex.call("server.status", {})
  local instance = type(status) == "table" and status.instance_id or nil
  if not instance then return end
  local before = self.state.server
  self.state.server = instance
  if before and before ~= instance and self.options and self.options.bin then
    self:after(20, function() wake(self, 1) end)
  end
end

local function visible(self)
  local m = self.cache.model
  return (self.cache.variant and self.cache.variant.rows) or (m and m.variants and m.variants[1].rows) or {}
end

local function selectable(self)
  local rows, keys = visible(self), {}
  for i, row in pairs(rows) do keys[#keys + 1] = { n = tonumber(i), row = row } end
  table.sort(keys, function(a, b) return a.n < b.n end)
  return keys
end

local function move(self, step)
  local list = selectable(self)
  if #list == 0 then return end
  local at = 0
  for i, item in ipairs(list) do if row_key(item.row) == self.state.sel then at = i end end
  at = at + step
  if at < 1 then at = #list elseif at > #list then at = 1 end
  self.state.sel = row_key(list[at].row)
end

local function flash(self, text)
  self.cache.flash = text
  changed(self)
  self:after(4, function() if self.cache.flash == text then self.cache.flash = nil; changed(self) end end)
end

local function focus(self, session, block, what)
  if not session or not block then return flash(self, what .. " has no pane") end
  local ok, res, err = pcall(rex.call, "session.focus_block", { session_id = session, block_id = block })
  if not ok or res == nil then flash(self, "cannot open " .. what .. ": " .. tostring(ok and err or res)) end
end

local function open(self, row)
  if row.task then
    focus(self, row.session, row.block, row.name or row.task)
  elseif row.url then
    local ok, r = pcall(rex.exec, { "rex", "open", row.url }, { env = login_env(self) })
    if not ok or type(r) ~= "table" or r.code ~= 0 then flash(self, row.url) end
  end
end

local function selected_row(self)
  for _, item in ipairs(selectable(self)) do
    if row_key(item.row) == self.state.sel then return item.row end
  end
end

local function jump(n)
  return {
    title = "Open worker " .. n, keys = { tostring(n) },
    run = function(self)
      local workers = {}
      for _, item in ipairs(selectable(self)) do if item.row.task then workers[#workers + 1] = item.row end end
      if workers[n] then open(self, workers[n]) end
    end,
  }
end

local methods = {
  down = { title = "Select next", keys = { "j", "down" }, run = function(self) move(self, 1) end },
  up = { title = "Select previous", keys = { "k", "up" }, run = function(self) move(self, -1) end },
  open = { title = "Open the selected worker or PR", keys = { "enter" },
           run = function(self) local row = selected_row(self); if row then open(self, row) end end },
  coordinator = { title = "Open the coordinator", keys = { "c" }, run = function(self)
    local c = (self.cache.model or {}).coordinator or {}
    focus(self, c.session, c.block, "the coordinator")
  end },
  refresh = { title = "Re-read every PR now", keys = { "r" }, run = function(self) poll(self, true) end },
}
for n = 1, 9 do methods["worker" .. n] = jump(n) end

local function draw(self, frame)
  local body, bottom = frame:cut_bottom(1)
  local hints = { { key = "j/k", label = "select" }, { key = "enter", label = "open" }, { key = "c", label = "coordinator" },
                  { key = "?", label = "keys" } }
  if self.cache.flash then hints = { { key = "!", label = self.cache.flash } } end
  bottom:hints(hints)
  local m = self.cache.model
  if not m then
    body:print(1, 1, self.cache.error or ("reading " .. tostring((self.options or {}).project) .. " ..."))
    return
  end
  local room = body.height - (self.cache.error and 1 or 0)
  local v
  for _, cand in ipairs(m.variants or {}) do
    v = cand
    if #cand.lines <= room then break end
  end
  if not v then return end
  self.cache.variant = v
  if not self.state.sel or not selected_row(self) then
    local first = selectable(self)[1]
    self.state.sel = first and row_key(first.row) or nil
  end
  local y, shown = 1, #v.lines
  if shown > room then shown = room - 1 end
  for i = 1, shown do
    local line, row = v.lines[i], v.rows[tostring(i - 1)]
    local selected = row and row_key(row) == self.state.sel
    local parts = spans(line, selected)
    if #parts > 0 then body:print(1, y, unpack(parts)) end
    if selected then
      local w = width(line)
      if w < body.width then body:print(w + 1, y, sty(false, false, nil, true)(string.rep(" ", body.width - w))) end
    end
    y = y + 1
  end
  if shown < #v.lines then
    body:print(1, y, sty(false, true, nil, false)("... " .. (#v.lines - shown) .. " more lines, enlarge the pane"))
    y = y + 1
  end
  if self.cache.error then body:print(1, body.height, sty(true, false, 1, false)(self.cache.error)) end
end

rex.block_type{
  name = "dev.rexprojects.dashboard",
  title = "Project dashboard",
  description = "Live dashboard of a rex-projects project: what needs you, running workers, PRs and what is next.",
  create = function(self)
    self:after(0.1, function() poll(self); after_server_restart(self) end)
    self:every(2, function() poll(self) end)
  end,
  methods = methods,
  draw = draw,
}
