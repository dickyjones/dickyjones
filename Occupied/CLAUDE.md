# OCCUPIED: working summary

First-person investigation horror for PC. Unreal Engine 5, C++. January 1993, Brule Siding, Nebraska.

**Source of truth:** `Docs/DESIGN.md`, the full design and script. It is not in Git, because this repository
is public and that file gives away the whole story. If it is missing, ask for it before doing story,
dialogue or level work. Never commit it, quote its plot, or name the killer in a commit message, comment,
data file or document while the repository is public.

**Current milestone:** M0. Read `PROGRESS.md` first, and update it at the end of each session.

## Hard rules

- No supernatural events, dreams, hallucinations or unreliable reality.
- Exactly five jump scares, the ones marked STARTLE in the script. Nowhere else.
- No clue highlighting, quest arrows, detective vision or "correct" sounds. Never confirm a deduction.
- Killings happen off screen. No gore, torture or sexual violence.
- The killer is never explained. He never teleports, spawns behind the player or cheats.
- All names, lines, scenes and designs are original.
- Every date, weekday and tank reading must match the design's section 2.

## Working method

- Milestones in order. Plan in 10 lines or fewer, build, run, test, commit, then stop for a playtest.
- Give at most three things to test, with what they should feel or look like.
- Say what is untested, faked or placeholder. Never claim something works without running it.
- If the same fix fails twice, revert, explain in plain words, and try another way.
- Ask before deleting files, adding plugins or third-party assets, changing engine version or spending money.
- New ideas go in `IDEAS.md`. When two parts of the design conflict, stop and ask.
- The director uses the editor but does not read C++. Give exact clicks and names.

## Layout

| Folder | What is in it |
|---|---|
| `Source/Occupied/Rules` | Plain C++ with no Unreal types, tested on any computer |
| `Source/Occupied/Player`, `World`, `UI` | The Unreal side |
| `Content/Data` | JSON the game reads. Editable without C++ |
| `Tests` | Tests for `Rules` and `Content/Data`, plus dates and tank readings in `Tests/facts` |
| `Tools` | Build script behind the `.bat` files |

`Rules` must stay free of Unreal types and exceptions. Run `Tests/run_tests.sh` after touching it or any data file.
