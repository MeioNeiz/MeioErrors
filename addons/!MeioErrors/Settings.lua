-- Esc > Options > AddOns > MeioErrors, and /meioerrors. Settings write straight into
-- MeioErrorsDB.
local _, ns = ...

local category

function ns.RegisterSettings()
  if category or not (Settings and Settings.RegisterVerticalLayoutCategory) then return end
  category = Settings.RegisterVerticalLayoutCategory("MeioErrors")
  local db = ns.db()

  local chat = Settings.RegisterAddOnSetting(category, "MEIOERRORS_CHAT", "chat", db,
    Settings.VarType.Boolean, "Chat line", true)
  Settings.CreateCheckbox(category, chat, "When an error happens for the first time this "
    .. "session, one chat line names the addon behind it and the message. Repeats of the "
    .. "same error are only counted. Quiet while BugSack is loaded: it alerts already.")

  local sound = Settings.RegisterAddOnSetting(category, "MEIOERRORS_SOUND", "sound", db,
    Settings.VarType.Boolean, "Sound", true)
  Settings.CreateCheckbox(category, sound, "Plays a short alarm when an error happens for "
    .. "the first time this session, even with sound effects off. Quiet while BugSack is "
    .. "loaded: it alerts already.")

  local popup = Settings.RegisterAddOnSetting(category, "MEIOERRORS_POPUP", "popup", db,
    Settings.VarType.Boolean, "Blizzard's error popup", false)
  Settings.CreateCheckbox(category, popup, "Off: Blizzard's Lua error popup stays shut "
    .. "even with the game's Display Lua Errors option on; errors are in this addon's "
    .. "window. On: the popup opens as well.")

  local layout = SettingsPanel and SettingsPanel.GetLayout and SettingsPanel:GetLayout(category)
  if layout and CreateSettingsButtonInitializer then
    layout:AddInitializer(CreateSettingsButtonInitializer("", "Open window", ns.Toggle,
      "Opens the error window (/meioerrors).", true))
    layout:AddInitializer(CreateSettingsButtonInitializer("", "Reset position",
      ns.ResetPosition, "Puts the error window back in the middle of the screen.", true))
  end

  Settings.RegisterAddOnCategory(category)
end

local function OpenSettings()
  if not category then return false end
  Settings.OpenToCategory(category:GetID())
  return true
end

local function OnOff(v) return v and "|cff80ff80on|r" or "|cffff8080off|r" end
local function Now(v) return v and "on" or "off" end

local function Help()
  local db = ns.db()
  ns.Print("catches every Lua error, with stack and locals, in one window")
  print("  |cffffd100/meioerrors|r - open or close the error window")
  print(("  |cffffd100/meioerrors chat on||off|r - a chat line for each new error (now %s)")
    :format(Now(db.chat)))
  print(("  |cffffd100/meioerrors sound on||off|r - a sound for each new error (now %s)")
    :format(Now(db.sound)))
  if ns.BugSackAlerts() then
    print("  |cff999999No chat line or sound while BugSack is loaded: it alerts already|r")
  end
  print(("  |cffffd100/meioerrors popup on||off|r - Blizzard's error popup as well "
    .. "(now %s)"):format(Now(db.popup)))
  print("  |cffffd100/meioerrors clear|r - empty MeioErrors' list (asks first; BugGrabber "
    .. "keeps its own)")
  print("  |cffffd100/meioerrors reset|r - put the window back")
  print("  Settings: Esc > Options > AddOns > MeioErrors (|cffffd100/meioerrors settings|r)")
end

SLASH_MEIOERRORS1 = "/meioerrors"
SlashCmdList.MEIOERRORS = function(msg)
  local db = ns.db()
  local cmd = strtrim(msg or ""):lower()
  local what, state = cmd:match("^(%a+) (o[nf]f?)$")
  if cmd == "" then
    ns.Toggle()
  elseif (what == "chat" or what == "sound") and (state == "on" or state == "off") then
    db[what] = state == "on"
    ns.Print(("%s for each new error %s"):format(what == "chat" and "chat line" or "sound",
      OnOff(db[what])))
  elseif what == "popup" and (state == "on" or state == "off") then
    db.popup = state == "on"
    ns.Print("Blizzard's error popup " .. OnOff(db.popup))
  elseif cmd == "clear" then
    ns.AskClear()
  elseif cmd == "reset" then
    ns.ResetPosition()
    ns.Print("window back in the middle of the screen")
  elseif cmd == "settings" or cmd == "options" then
    if not OpenSettings() then Help() end
  elseif cmd == "help" or cmd == "?" then
    Help()
  else
    ns.Print(('unknown command "%s"'):format(cmd))
    Help()
  end
end
