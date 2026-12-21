# MeioErrors

## 1.2.1

- Clearer line on blocked actions: it now says the game blocked the action, and that the
  warning does not mean your account is banned. It no longer calls every one harmless

## 1.2.0

- The error window distinguishes addon errors, macros and errors in the Blizzard UI.
  When the game names the addon that caused the problem, the window shows its name.

- "Interface action failed because of an AddOn"? A blocked action now says it plainly in
  chat and in the window: not a ban, harmless
- Fixed: on Spanish, Portuguese, Russian, Korean and Chinese clients a blocked action showed
  "?" or BugGrabber in place of the addon behind it
- Settings: "Error popup" fits on one line

## 1.1.0

- Blizzard's Lua error popup stays shut, even with the game's Display Lua Errors on; the
  error is in the MeioErrors window. `/meioerrors popup on` (or the setting) brings it back

## 1.0.0

- First release: catches every Lua error from the first addon loaded, one entry per error with
  counts, stack and locals, in a window you can copy from; chat line and sound for new errors;
  reads BugGrabber's errors when it is installed
