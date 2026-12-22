# Progress

## Current milestone: M0, Foundation

M0 is written but **not finished**. It is done when a clean checkout builds in Unreal and the player can walk
in a grey room. Nobody has built it in Unreal yet.

### Written

- Unreal project, C++ only. No map or asset files are needed to run it.
- Start and pause menu, usable with mouse, keyboard or gamepad. Placeholder look.
- Grey room and short hall at real scale, built from `Content/Data/rooms/grey_room.json`.
- Walking at 180 cm/s and looking, on keyboard and mouse or gamepad.
- Keys are set in `Content/Data/input_bindings.json`. There is no remapping screen yet.
- `Build.bat`, `Play.bat` and `Editor.bat`, which find the installed Unreal version.
- Git LFS rules for the art files to come.

### Tested, away from Unreal

- The rules code and every data file, with `Tests/run_tests.sh`.
- The grey room has no holes, and the player fits through the doorway and can reach every corner that matters.
- Case dates fall on the right weekdays, and the tank readings add up.
- The build script, on Linux with a pretend Unreal folder.

### Not tested

- **The Unreal code has never been compiled by Unreal.** It was only checked against hand-written stand-ins for
  Unreal's functions, so the first real build may turn up errors.
- Everything you see or feel: light level, walking feel, mouse direction and speed, gamepad, menu.

## First run on the PC

1. Install Unreal Engine 5 from the Epic Games Launcher, and Visual Studio with "Desktop development with C++"
   and "Game development with C++" ticked.
2. Get this branch and open the `Occupied` folder.
3. Put the design file at `Occupied/Docs/DESIGN.md`. Git ignores it on purpose.
4. Double-click `Play.bat`. The first start takes several minutes.

## Test these

1. **Walk to the end of the hall and back.** It should feel like an unhurried adult walking. The doorway
   should feel snug, not tight.
2. **Stand by the counter and the table.** They should look like normal kitchen heights, and the room like a real one.
3. **Repeat with a gamepad, and open the menu with Esc or Start.** Looking up should look up on both.
   In the editor's own Play window Esc stops the game instead, which is normal.

## Known problems

- Exposure is Unreal's default, which brightens dark rooms. The design wants real darkness. Set in M5.
- The player's height (168 cm) and eye height (157 cm) are assumed. The design gives neither.

## Questions for the director

Places where the design disagrees with itself. None blocks M0. Numbers are design sections or scenes.

1. **Before M5.** Section 8 has the thermostat found at 74 in chapter 1. Section 2 and scene 1.2 have it turned
   down to 50 four days earlier. Suggestion: it reads 50, and 74 comes from a Jan 14 Polaroid.
2. **Before M2.** The tank log is collected in scene 1.3, but scene 1.6 needs it still on the fridge.
   Suggestion: she photographs it and leaves it there.
3. **Before M4.** Section 11 allows him to run only in scene 7.4. Scene 7.5 has him hurry as well.
4. **Before M9.** Section 7 says shooting an unarmed person ends the investigation. Scene 7.5 offers exactly that
   as a route to an ending. Suggestion: scene 7.5 is the exception.

## Next step

Get M0 building in Unreal and fix whatever comes up. Then M1, Hands.
