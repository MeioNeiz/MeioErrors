-- The /meioerrors window: errors newest first on the left (this session, or every kept
-- session), the chosen one's message, stack and locals on the right in a box that can be
-- selected and copied.
local _, ns = ...

local WIDTH, HEIGHT = 780, 470
local LIST_W, ROW_H = 250, 36
local TITLE_H, FRAME_PAD, PAD = 24, 6, 8
local MUTED, GOLD, WHITE = "|cff999999", "|cffffd100", "|cffffffff"

local window, selected
local showAll = false

local function Entries()
  local out, order = {}, {}
  local session = MeioErrors.GetSession()
  for i, e in ipairs(MeioErrors.GetErrors()) do
    if showAll or e.session == session then
      out[#out + 1] = e
      order[e] = i
    end
  end
  table.sort(out, function(a, b)
    if (a.time or 0) ~= (b.time or 0) then return (a.time or 0) > (b.time or 0) end
    return order[a] > order[b]
  end)
  return out
end

local function Count(e)
  local session = MeioErrors.GetSession()
  local now = e.session == session and (e.sessionCounter or 1) or 0
  return now, tonumber(e.counter) or 1
end

local function When(e)
  return e.time and date("%d %b %H:%M", e.time) or "?"
end

local function DetailText(e)
  local parts = { e.message or "" }
  local note = ns.BlameNote(e)
  if note then table.insert(parts, 1, note .. "\n") end
  if ns.IsBlocked(e) then table.insert(parts, 1, ns.NOT_A_BAN .. (note and "" or "\n")) end
  if e.stack and e.stack ~= "" then parts[#parts + 1] = "\nStack:\n" .. e.stack end
  if e.locals and e.locals ~= "" then parts[#parts + 1] = "\nLocals:\n" .. e.locals end
  return table.concat(parts, "\n")
end

------------------------------------------------------------------------------ list rows

local function SetRow(row, e)
  row.entry = e
  local now, all = Count(e)
  local n = showAll and all or now
  local who = ns.Who(e)
  local blame = ns.Blame(e)
  row.source:SetText((blame == "addon" or blame == "tainted") and who or (MUTED .. who .. "|r"))
  row.count:SetText(n > 1 and ("x" .. n) or "")
  row.msg:SetText(ns.Short(e.message, 80))
  row.sel:SetShown(e == selected)
  row:Show()
end

---@class MeioErrorsRow: Button
---@field entry table?

local function Row(i)
  local L = window.list
  local row = L.rows[i]
  if row then return row end
  row = CreateFrame("Button", nil, L.child) --[[@as MeioErrorsRow]]
  row:SetHeight(ROW_H)
  row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
  row:SetPoint("RIGHT", L.child, "RIGHT")
  row.sel = row:CreateTexture(nil, "BACKGROUND")
  row.sel:SetAllPoints()
  row.sel:SetColorTexture(0.69, 0.56, 1, 0.18)
  local hl = row:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, 0.08)
  row.source = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  row.source:SetPoint("TOPLEFT", 4, -3)
  row.source:SetPoint("RIGHT", -40, 0)
  row.source:SetJustifyH("LEFT")
  row.source:SetWordWrap(false)
  row.count = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  row.count:SetPoint("TOPRIGHT", -4, -4)
  row.msg = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  row.msg:SetPoint("TOPLEFT", row.source, "BOTTOMLEFT", 0, -3)
  row.msg:SetPoint("RIGHT", -4, 0)
  row.msg:SetJustifyH("LEFT")
  row.msg:SetWordWrap(false)
  row:SetScript("OnClick", function()
    selected = row.entry
    ns.Refresh()
  end)
  L.rows[i] = row
  return row
end

------------------------------------------------------------------------------ detail

local function ShowDetail(e)
  local d = window.detail
  local text
  if not e then
    d.title:SetText("")
    d.sub:SetText("")
    text = MUTED .. (showAll and "No errors kept." or "No errors this session.") .. "|r"
  else
    local now, all = Count(e)
    d.title:SetText(ns.Who(e))
    local seen = now > 0 and ("x%d this session"):format(now) or "not this session"
    d.sub:SetText(("%s%s - x%d in all - session %s - last %s|r"):format(WHITE, seen, all,
      tostring(e.session), When(e)))
    text = DetailText(e)
  end
  d.box.text = text
  d.box:SetText(text)
  d.box:SetCursorPosition(0)
  d.scroll:SetVerticalScroll(0)
end

local function ModeText()
  local mode = ns.Mode()
  if mode == "own" then return "Catching errors itself" end
  if mode == "buggrabber" then return "Reading BugGrabber's errors (it keeps the error handler)" end
  return "Not catching: another addon keeps the error handler"
end

function ns.Refresh()
  if not (window and window:IsShown()) then return end
  local list = Entries()
  local found = false
  for _, e in ipairs(list) do
    if e == selected then found = true end
  end
  if not found then selected = list[1] end
  local L = window.list
  for i, e in ipairs(list) do SetRow(Row(i), e) end
  for i = #list + 1, #L.rows do L.rows[i]:Hide() end
  L.child:SetHeight(math.max(1, #list * ROW_H))
  local dropped = MeioErrors.Dropped()
  window.count:SetText(("%d %s%s"):format(#list, showAll and "kept" or "this session",
    dropped > 0 and (MUTED .. (" - %d more not kept|r"):format(dropped)) or ""))
  window.toggle:SetText(showAll and "This session" or "All sessions")
  window.mode:SetText(MUTED .. ModeText() .. " - Ctrl+A, Ctrl+C copies|r")
  window.clear:SetEnabled(#MeioErrors.GetErrors() > 0)
  ShowDetail(selected)
end

------------------------------------------------------------------------------ window

local function SavePosition()
  local db = ns.db()
  local point, _, relPoint, x, y = window:GetPoint(1)
  db.posPoint, db.posRel, db.posX, db.posY = point, relPoint, x, y
end

local function Place()
  local db = ns.db()
  window:ClearAllPoints()
  if db.posPoint then
    window:SetPoint(db.posPoint, UIParent, db.posRel or db.posPoint, db.posX or 0, db.posY or 0)
  else
    window:SetPoint("CENTER")
  end
end

local function Create()
  local f = CreateFrame("Frame", "MeioErrorsFrame", UIParent, "ButtonFrameTemplate")
  window = f
  ButtonFrameTemplate_HidePortrait(f)
  if f.SetTitle then f:SetTitle("MeioErrors") end
  f:SetSize(WIDTH, HEIGHT)
  f:SetFrameStrata("DIALOG")
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  if f.SetDontSavePosition then f:SetDontSavePosition(true) end
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(self) self:StartMoving() end)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    SavePosition()
  end)
  tinsert(UISpecialFrames, f:GetName())
  f.Inset:ClearAllPoints()
  f.Inset:SetPoint("TOPLEFT", FRAME_PAD, -TITLE_H)
  f.Inset:SetPoint("BOTTOMRIGHT", -FRAME_PAD, FRAME_PAD + 20)

  f.mode = f:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  f.mode:SetPoint("BOTTOMLEFT", FRAME_PAD + 4, FRAME_PAD + 5)

  f.clear = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  f.clear:SetSize(80, 22)
  f.clear:SetPoint("BOTTOMRIGHT", -FRAME_PAD, FRAME_PAD - 2)
  f.clear:SetText("Clear")
  f.clear:SetScript("OnClick", function() ns.AskClear() end)
  f.clear:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Clear the list")
    GameTooltip:AddLine("Removes every error MeioErrors kept, all sessions. BugGrabber and "
      .. "BugSack keep theirs.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  f.clear:SetScript("OnLeave", GameTooltip_Hide)

  f.toggle = CreateFrame("Button", nil, f.Inset, "UIPanelButtonTemplate")
  f.toggle:SetSize(110, 22)
  f.toggle:SetPoint("TOPLEFT", PAD, -PAD)
  f.toggle:SetScript("OnClick", function()
    showAll = not showAll
    selected = nil
    ns.Refresh()
  end)
  f.count = f.Inset:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  f.count:SetPoint("LEFT", f.toggle, "RIGHT", 8, 0)
  f.count:SetWidth(LIST_W - 118)
  f.count:SetJustifyH("LEFT")

  local L = { rows = {} }
  L.scroll = CreateFrame("ScrollFrame", nil, f.Inset, "UIPanelScrollFrameTemplate")
  L.scroll:SetPoint("TOPLEFT", f.toggle, "BOTTOMLEFT", 0, -6)
  L.scroll:SetPoint("BOTTOMLEFT", PAD, PAD)
  L.scroll:SetWidth(LIST_W - 22)
  L.child = CreateFrame("Frame", nil, L.scroll)
  L.child:SetSize(LIST_W - 22, 1)
  L.scroll:SetScrollChild(L.child)
  f.list = L

  local line = f.Inset:CreateTexture(nil, "ARTWORK")
  line:SetColorTexture(1, 1, 1, 0.12)
  line:SetWidth(1)
  line:SetPoint("TOPLEFT", LIST_W + PAD + 4, -PAD)
  line:SetPoint("BOTTOMLEFT", LIST_W + PAD + 4, PAD)

  local d = {}
  d.title = f.Inset:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  d.title:SetPoint("TOPLEFT", LIST_W + PAD + 14, -PAD - 2)
  d.title:SetPoint("RIGHT", -PAD, 0)
  d.title:SetJustifyH("LEFT")
  d.sub = f.Inset:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  d.sub:SetPoint("TOPLEFT", d.title, "BOTTOMLEFT", 0, -4)
  d.sub:SetPoint("RIGHT", -PAD, 0)
  d.sub:SetJustifyH("LEFT")
  d.scroll = CreateFrame("ScrollFrame", nil, f.Inset, "UIPanelScrollFrameTemplate")
  d.scroll:SetPoint("TOPLEFT", d.sub, "BOTTOMLEFT", 0, -8)
  d.scroll:SetPoint("BOTTOMRIGHT", -PAD - 22, PAD)
  local boxW = WIDTH - 2 * FRAME_PAD - LIST_W - 3 * PAD - 14 - 22
  d.box = CreateFrame("EditBox", nil, d.scroll)
  d.box:SetMultiLine(true)
  d.box:SetAutoFocus(false)
  d.box:SetFontObject(GameFontHighlightSmall)
  d.box:SetWidth(boxW)
  -- grows with its text; starting at the view's height keeps short text at the top
  d.box:SetHeight(HEIGHT - 120)
  d.box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  -- read only: typing puts the text back
  d.box:SetScript("OnTextChanged", function(self, user)
    if user then self:SetText(self.text or "") end
  end)
  d.scroll:SetScrollChild(d.box)
  f.detail = d

  f:SetScript("OnShow", ns.Refresh)
  f:Hide()
  Place()
end

StaticPopupDialogs.MEIOERRORS_CLEAR = {
  text = "Clear all %d errors MeioErrors kept?\nBugGrabber and BugSack keep theirs.",
  button1 = YES or "Yes",
  button2 = NO or "No",
  OnAccept = function()
    local n = ns.Clear()
    ns.Print(("cleared %d %s"):format(n, n == 1 and "error" or "errors"))
  end,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
  preferredIndex = 3,
}

function ns.AskClear()
  local n = #MeioErrors.GetErrors()
  if n == 0 then return ns.Print("no errors kept, nothing to clear") end
  StaticPopup_Show("MEIOERRORS_CLEAR", n)
end

function ns.Toggle()
  if not window then Create() end
  window:SetShown(not window:IsShown())
end

function ns.ResetPosition()
  local db = ns.db()
  db.posPoint, db.posRel, db.posX, db.posY = nil, nil, nil, nil
  if window then Place() end
end

function MeioErrors_OnAddonCompartmentClick() ns.Toggle() end
