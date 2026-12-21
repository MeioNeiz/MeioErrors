-- Catches Lua errors, blocked actions and Lua warnings from the moment it loads (the "!"
-- folder sorts it before almost every addon). One entry per distinct message, counted.
-- Entry fields match BugGrabber's (message, stack, locals, time, session, counter) and stay
-- flat, so tools/buggrabber.py reads both files with one parser.
-- Two modes: our own error handler (the one before us still runs, as a tail call so its
-- stack levels move as little as possible), or, when another addon keeps the handler
-- (seterrorhandler refused), BugGrabber's errors read through its public callback.
local ADDON, ns = ...

local PREFIX = "|cffb090ffMeioErrors:|r "
local MAX_ERRORS, KEEP_SESSIONS = 1000, 50
-- an error storm with changing messages: later new ones are only counted
local NEW_PER_SESSION = 300
local MAX_MESSAGE, MAX_STACK, MAX_LOCALS = 2000, 4000, 6000
local ANNOUNCE_GAP = 2
local SOUND = 12867 -- SOUNDKIT.ALARM_CLOCK_WARNING_2

local db, session
local byMessage = {}
local listeners = {}
local newThisSession, loggedIn = 0, false
local pending, lastNew, lastAnnounce, announceQueued = 0, nil, -math.huge, false
local prev
ns.dropped = 0

function ns.Print(msg) print(PREFIX .. msg) end

------------------------------------------------------------------------------ store

local function Prune(list)
  local kept = {}
  for _, e in ipairs(list) do
    if type(e) == "table" and type(e.message) == "string"
      and (tonumber(e.session) or 0) > session - KEEP_SESSIONS then
      kept[#kept + 1] = e
    end
  end
  if #kept > MAX_ERRORS then
    table.sort(kept, function(a, b) return (a.time or 0) > (b.time or 0) end)
    for i = #kept, MAX_ERRORS + 1, -1 do kept[i] = nil end
    table.sort(kept, function(a, b) return (a.time or 0) < (b.time or 0) end)
  end
  return kept
end

local function Open(saved)
  db = saved
  if db.chat == nil then db.chat = true end
  if db.sound == nil then db.sound = true end
  db.session = (tonumber(db.session) or 0) + 1
  session = db.session
  db.errors = Prune(type(db.errors) == "table" and db.errors or {})
  wipe(byMessage)
  for _, e in ipairs(db.errors) do byMessage[e.message] = e end
  MeioErrorsDB = db
end

local function Cap(s, n)
  if type(s) ~= "string" or (issecretvalue and issecretvalue(s)) then return nil end
  if #s > n then s = s:sub(1, n) .. "\n..." end
  return s
end

local function Text(message)
  if issecretvalue and issecretvalue(message) then return "<secret value>" end
  return Cap(tostring(message), MAX_MESSAGE) or "?"
end

------------------------------------------------------------------------------ names

local function FirstAddon(text)
  local blizzard
  for name in text:gmatch("AddOns[/\\]([%w_!%.%-]+)[/\\]") do
    if not name:find("^Blizzard_") then return name end
    blizzard = blizzard or name
  end
  return nil, blizzard
end

-- Blizzard's code failing on a secret value an addon left behind says so in English
-- ("while execution tainted by 'Name'")
local function TaintedBy(msg)
  local name = msg:match("tainted by '([^']+)'")
  if name and not name:find("ForceTaint", 1, true) then return name end
end

-- the addon behind an error: a path in the message, the addon that tainted Blizzard's
-- code, a blocked action's addon, then the stack
function ns.Source(e)
  local msg = e.message or ""
  local found, b1 = FirstAddon(msg)
  if found then return found end
  local tainted = TaintedBy(msg)
  if tainted then return tainted end
  -- BugGrabber words this in the client's language; the event token stays English
  local named = msg:match("^%[ADDON_ACTION_%u+%][^']*'([^']+)'") or msg:match("AddOn '([^']+)'")
  if named then return named end
  local inStack, b2 = FirstAddon(e.stack or "")
  return inStack or b1 or b2 or "?"
end

-- Who is to blame, for players asking "my addon or Blizzard's?":
-- addon (its own file, or named), tainted (Blizzard's code after an addon touched it),
-- forcetaint (Blizzard's taint test: shows with no addons at all), macro (a /run or macro
-- line), blizzard (no addon in the message or stack)
function ns.Blame(e)
  local msg = e.message or ""
  if msg:find("ForceTaint", 1, true) then return "forcetaint" end
  if FirstAddon(msg) then return "addon" end
  if TaintedBy(msg) then return "tainted" end
  if msg:find("^%[ADDON_ACTION_%u+%]") or msg:find("AddOn '") then return "addon" end
  if FirstAddon(e.stack or "") then return "addon" end
  if msg:find('^%[string "') then return "macro" end
  return "blizzard"
end

-- the name shown on rows and in chat
function ns.Who(e)
  local blame = ns.Blame(e)
  if blame == "forcetaint" then return "Blizzard (taint test)" end
  if blame == "macro" then return "Macro or /run" end
  if blame == "blizzard" then
    local name = ns.Source(e)
    if name == "?" then return "Blizzard UI" end
    return "Blizzard: " .. name:gsub("^Blizzard_", "")
  end
  return ns.Source(e)
end

-- one line above the detail, or nil when the addon in the error is the one to tell
function ns.BlameNote(e)
  local blame = ns.Blame(e)
  if blame == "tainted" then
    local name = ns.Source(e)
    return ("Blizzard's code failed on something %s left behind (\"tainted by\"): report it "
      .. "to %s's author, not Blizzard."):format(name, name)
  elseif blame == "forcetaint" then
    return "Blizzard's own code: its taint test (ForceTaint) shows this with no addons at "
      .. "all. No addon to blame, nothing to fix on your side."
  elseif blame == "macro" then
    return "From a macro or a /run line, not an addon."
  elseif blame == "blizzard" then
    return "No addon in this error or its stack: most likely Blizzard's own bug, worth "
      .. "reporting on Blizzard's WoW Forever bug forum."
  end
end

-- players read Blizzard's "Interface action failed because of an AddOn" as a ban warning
function ns.IsBlocked(e)
  return (e.message or ""):find("^%[ADDON_ACTION_%u+%]") ~= nil
end
ns.NOT_A_BAN = "The game blocked this action. "
  .. "This warning does not mean your account is banned."

function ns.Short(message, n)
  n = n or 140
  local s = (message or ""):match("^[^\n]*"):gsub("^.-AddOns[/\\][^/\\]+[/\\]", "")
  if #s > n then s = s:sub(1, n - 3) .. "..." end
  return s
end

------------------------------------------------------------------------------ announce

-- BugSack alerts on the same errors: a second line and alarm would be noise
function ns.BugSackAlerts()
  return C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("BugSack") or false
end

local function Announce()
  announceQueued = false
  if pending == 0 or not loggedIn then return end
  local n, e = pending, lastNew
  pending = 0
  lastAnnounce = GetTime()
  if ns.BugSackAlerts() then return end
  if db.chat then
    local hint = " |cff999999(|cffffd100/meioerrors|cff999999 to see it)|r"
    if n == 1 then
      ns.Print(("new error from %s: %s%s"):format(ns.Who(e), ns.Short(e.message), hint))
    else
      ns.Print(("%d new errors, the last from %s%s"):format(n, ns.Who(e), hint))
    end
    if ns.IsBlocked(e) then ns.Print(ns.NOT_A_BAN) end
  end
  if db.sound then PlaySound(SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_2 or SOUND, "Master") end
end

-- always a timer: chat and sound never run inside the error handler
local function Queue(e)
  pending, lastNew = pending + 1, e
  if announceQueued or not loggedIn then return end
  announceQueued = true
  C_Timer.After(math.max(0, lastAnnounce + ANNOUNCE_GAP - GetTime()), Announce)
end

local function Notify(e, times, isNew)
  for _, fn in ipairs(listeners) do pcall(fn, e, times, isNew) end
  if ns.Refresh then pcall(ns.Refresh) end
end

------------------------------------------------------------------------------ capture

local function Add(message, stack, locals, times)
  times = times or 1
  local e = byMessage[message]
  if e and e.session == session then
    e.counter = (tonumber(e.counter) or 0) + times
    e.sessionCounter = (e.sessionCounter or 0) + times
    e.time = time()
    return Notify(e, times, false)
  end
  if not e then
    if newThisSession >= NEW_PER_SESSION then
      ns.dropped = ns.dropped + times
      return
    end
    newThisSession = newThisSession + 1
    e = { message = message, counter = 0 }
    db.errors[#db.errors + 1] = e
    byMessage[message] = e
  end
  -- an older session's error back again: fresh stack and locals from this code
  e.stack, e.locals = Cap(stack, MAX_STACK), Cap(locals, MAX_LOCALS)
  e.counter = (tonumber(e.counter) or 0) + times
  e.sessionCounter = times
  e.time = time()
  e.session = session
  Queue(e)
  Notify(e, times, true)
end

local busy = false
local function Handler(message, ...)
  if not busy then
    busy = true
    local ok, text = pcall(Text, message)
    if ok then
      local e = byMessage[text]
      if e and e.session == session then
        pcall(Add, text)
      else
        -- level 1 is this handler; 2 the failing function, or error()/assert() whose
        -- caller (3) holds the locals
        local stack = debugstack and debugstack(2) or ""
        local level = type(stack) == "string" and stack:find("^%[C%]") and 3 or 2
        local locals = debuglocals and debuglocals(level)
        pcall(Add, text, stack, locals)
      end
    end
    busy = false
  end
  if prev then return prev(message, ...) end
end

local function OwnHandler() return geterrorhandler() == Handler end

local function Install()
  local current = geterrorhandler()
  if current == Handler then return end
  prev = current
  seterrorhandler(Handler)
end

------------------------------------------------------------------------------ popup

-- Blizzard's popup (only with Display Lua Errors on): hidden as it opens, so its handler
-- still logs and our window has the error
local hooked = false
local function HookPopup()
  local f = _G.ScriptErrorsFrame
  if hooked or not (f and f.HookScript) then return end
  hooked = true
  f:HookScript("OnShow", function(self)
    if not db.popup then self:Hide() end
  end)
end

------------------------------------------------------------------------------ BugGrabber

-- error object -> its counter when last read (BugGrabber counts repeats on one object)
local counted = setmetatable({}, { __mode = "k" })

local function TakeBug(err, times)
  if type(err) ~= "table" or type(err.message) ~= "string" then return end
  Add(Text(err.message), err.stack, err.locals, times)
end

local function FromBugGrabber(_, id)
  if OwnHandler() then return end
  local bg = _G.BugGrabber
  local err = bg and bg.GetErrorByID and bg:GetErrorByID(id)
  if type(err) ~= "table" then return end
  local n = tonumber(err.counter) or 1
  local new = n - (counted[err] or 0)
  counted[err] = n
  if new > 0 then pcall(TakeBug, err, new) end
end

-- what it caught this session before we could hear it; counters it carries from older
-- sessions aren't this session's, so those count once
local function ScanBugGrabber()
  local bg = _G.BugGrabber
  if not (bg and bg.GetDB and bg.GetSessionId) then return end
  local current = bg:GetSessionId()
  for _, err in ipairs(bg:GetDB() or {}) do
    if type(err) == "table" then
      counted[err] = tonumber(err.counter) or 1
      if err.session == current then pcall(TakeBug, err, 1) end
    end
  end
end

------------------------------------------------------------------------------ public

_G.MeioErrors = {
  GetSession = function() return session end,
  GetErrors = function() return db.errors end,
  -- fn(entry, times, isNew): isNew when the entry is new to this session
  Listen = function(fn) listeners[#listeners + 1] = fn end,
  Source = ns.Source,
  -- "addon", "tainted", "forcetaint", "macro" or "blizzard"
  Blame = ns.Blame,
  OwnHandler = OwnHandler,
  Dropped = function() return ns.dropped end,
}
ns.db = function() return db end

-- ours only: BugGrabber and BugSack keep their own lists
function ns.Clear()
  local n = #db.errors
  wipe(db.errors)
  wipe(byMessage)
  ns.dropped, newThisSession = 0, 0
  if ns.Refresh then pcall(ns.Refresh) end
  return n
end

function ns.Mode()
  if OwnHandler() then return "own" end
  if _G.BugGrabber then return "buggrabber" end
  return "none"
end

------------------------------------------------------------------------------ start

Open(MeioErrorsDB or {})
Install()
HookPopup()
if _G.BugGrabber and EventRegistry then
  EventRegistry:RegisterCallback("BugGrabber.BugGrabbed", FromBugGrabber, ns)
end
if not OwnHandler() then pcall(ScanBugGrabber) end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("ADDON_ACTION_BLOCKED")
events:RegisterEvent("ADDON_ACTION_FORBIDDEN")
events:RegisterEvent("LUA_WARNING")
events:SetScript("OnEvent", function(_, event, a, b)
  if event == "ADDON_LOADED" then
    -- a client that loads saved variables after the files: keep what was caught meanwhile
    if a == ADDON and MeioErrorsDB ~= db then
      local early = db.errors
      Open(MeioErrorsDB)
      for _, e in ipairs(early) do Add(e.message, e.stack, e.locals, e.sessionCounter) end
    end
    HookPopup()
  elseif event == "PLAYER_LOGIN" then
    loggedIn = true
    HookPopup()
    if pending > 0 and not announceQueued then
      announceQueued = true
      C_Timer.After(1, Announce)
    end
    if ns.RegisterSettings then
      local ok, err = pcall(ns.RegisterSettings)
      if not ok then geterrorhandler()(err) end
    end
  elseif OwnHandler() then
    -- BugGrabber's wording, so the same error matches across both
    local text
    if event == "LUA_WARNING" then
      text = "LUA_WARNING: " .. tostring(type(b) == "string" and b or a)
    else
      text = ("[%s] AddOn '%s' tried to call the protected function '%s'."):format(event,
        tostring(a), tostring(b))
    end
    pcall(Add, text, debugstack and debugstack(2))
  end
end)
