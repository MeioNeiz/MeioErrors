# MeioErrors

## 1.1.0

- Blizzard's Lua error popup stays shut, even with the game's Display Lua Errors on; the
  error is in the MeioErrors window. `/meioerrors popup on` (or the setting) brings it back

## 1.0.0

- First release: catches every Lua error from the first addon loaded, one entry per error with
  counts, stack and locals, in a window you can copy from; chat line and sound for new errors;
  reads BugGrabber's errors when it is installed
