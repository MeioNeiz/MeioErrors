# Meio Errors

Tired of Lua error popups? Blizzard's stays shut, and every error goes into one window: which addon, how often, and the text for a bug report.

For WoW Forever. Does one job: every Lua error in one window.

![Before: Blizzard's Lua Error popup, one error of 4 at a time with only a file path; with Meio Errors, the four listed by addon (BagSorter x4, QuestLines x3, RaidAlerts, ChatTweaks) and the chosen one's message, stack and locals](docs/before-after.png)

## What it does

Catches Lua errors from almost the first addon loaded, without Blizzard's popup. `/meioerrors` opens the list.

- One entry per error, with how many times it happened this session and in all
- The stack and locals, in a box you can select and copy into a bug report
- This session or every kept session (the last 50), newest first
- A chat line and a sound for each new error, both can be turned off
- No Blizzard error popup, even with the game's Display Lua Errors on: the error is in the window instead
- "Interface action failed because of an AddOn" is not a ban: blocked actions say so plainly, in chat and in the window
- Replaces BugGrabber and BugSack in one addon: turn them off and it catches errors itself. Left on, it reads their errors and stays quiet

Settings: Esc > Options > AddOns > MeioErrors, or `/meioerrors settings`. New extras start off.

- `/meioerrors` - open or close the error window
- `/meioerrors chat on|off` - a chat line for each new error
- `/meioerrors sound on|off` - a sound for each new error
- `/meioerrors popup on|off` - Blizzard's error popup as well (off by default)
- `/meioerrors clear` - empty the list (asks first)
- `/meioerrors reset` - put the window back

## Install

Use your addon manager (CurseForge, Wago), or unzip a GitHub release into
`World of Warcraft\_forever_\Interface\AddOns` and restart WoW fully.

## Feedback

Bugs, ideas or just a thumbs up: leave a comment on the CurseForge or Wago page you got it from. [GitHub issues](https://github.com/MeioNeiz/MeioErrors/issues) are welcome too.

## More Meio addons

[Meio Trainer Compare](https://www.curseforge.com/wow/addons/trainercompare) | [Meio Next Stop](https://www.curseforge.com/wow/addons/leavebutton) | [Meio Auto Rank](https://www.curseforge.com/wow/addons/meio-autorank) | [Meio Meter Hover](https://www.curseforge.com/wow/addons/meterhover) | [Meio Map](https://addons.wago.io/addons/meiomap) | [Meio Alts](https://addons.wago.io/addons/meioalts) | [Meio DPS](https://addons.wago.io/addons/meiodps) | [Meio Nameplates](https://addons.wago.io/addons/meioplates) | [Meio Hub](https://addons.wago.io/addons/meiohub) | [Meio Pets](https://addons.wago.io/addons/meiopets) | [Meio Stats](https://addons.wago.io/addons/meiostats) | [Meio Bags](https://addons.wago.io/addons/meiobags) | [Meio Fixes](https://addons.wago.io/addons/meiofixes) | [Meio Flight Times](https://addons.wago.io/addons/meioflighttimes) | [Meio Tooltips](https://addons.wago.io/addons/meiotooltipfold) | [Meio Autorun](https://addons.wago.io/addons/meioautorunturn) | [Meio Mail](https://addons.wago.io/addons/meiomail) | [Meio QoL](https://addons.wago.io/addons/meioqol) | [Meio TSM Browse](https://addons.wago.io/addons/tsmbrowse) | [Meionomics](https://www.curseforge.com/wow/addons/meionomics) | [Meio Spike Check](https://addons.wago.io/addons/meiospikecheck) | [Meio BiS Extras](https://addons.wago.io/addons/meiobisextras) | [Meio Buff Thanks](https://addons.wago.io/addons/meiobuffthanks) | [Meio Flare Fixes](https://addons.wago.io/addons/meioflarefixes) | [Meio Flare Questie](https://addons.wago.io/addons/meioflarequestie) | [Meio Shards](https://addons.wago.io/addons/meioshards) | [Meio Deaths](https://addons.wago.io/addons/meiodeaths) | [Meio Ding](https://addons.wago.io/addons/meioding) | [Meio Dungeons](https://addons.wago.io/addons/meiodungeons) | [Meio Escort](https://addons.wago.io/addons/meioescort) | [Meio Guild Race](https://addons.wago.io/addons/meioguildrace) | [Meio Notes](https://addons.wago.io/addons/meionotes) | [Meio Quests](https://addons.wago.io/addons/meioquests) | [Meio Rares](https://addons.wago.io/addons/meiorares) | [Meio Rolls](https://addons.wago.io/addons/meiorolls)

## Licence

[MIT](LICENSE)
