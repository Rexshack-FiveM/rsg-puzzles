# rsg-puzzles documentation

> **For FiveM for GTA V Enhanced only.**

## Overview
The server makes a puzzle, checks every answer and keeps the result. The client shows it. A player has one puzzle at a time. Source of the ideas: the decompiled scripts `circuitblockhack.c` and `word_hack.c` (mp2024_02). The boards and passwords are made here, and none of the game's pictures are used. The sounds are the game's own.

## Requirements
rsg-core (locale, callbacks, notifications).

## Use it in a resource
1. Server: `local id = exports['rsg-puzzles']:Create(src, 'circuit', 'normal')`, and send `id` to the player's client. `nil` means there is no such puzzle.
2. Client, in a thread: `local how = exports['rsg-puzzles']:Play(id, { at = coords, reach = 3.0 })`. It waits for the end. The puzzle closes when the player is knocked out, falls, or is further than `reach` metres from `at`.
3. Tell your server that it is over. Server: `local how = exports['rsg-puzzles']:Result(src, id)`, and act on that. **Never trust what the client says about the result.**

`how` is `solved`, `failed` (no tries or no time left) or `stopped`. `Result` answers once for each puzzle, then `nil`. A puzzle has to be opened within 30 seconds after `Create`.

## Exports
| Side | Export | Purpose |
|---|---|---|
| Server | `Create(src, kind, level)` | A new puzzle: `circuit` or `password`; `easy`, `normal` (default) or `hard`. Returns its number or nil |
| Server | `Result(src, id)` | How it ended. Can be asked once |
| Server | `Kinds()` | The names of the puzzles |
| Client | `Play(id, opts)` | Shows it and waits for the end |
| Client | `Stop()` | Closes it |
| Client | `IsPlaying()` | Whether one is on the screen |

## Configuration
`shared/config.lua`:
| Option | Purpose |
|---|---|
| `Levels.circuit` | `blocks`, `positions`, `lines`, `tries` and `seconds` for each level |
| `Levels.password` | `length`, `tries` and `seconds` for each level |
| `Reach` | Metres a player may move away when the other resource does not say |
| `Ace`, `TestCommand` | Staff command and its permission |

`shared/words.lua` holds the passwords by language, ten each of 5, 6 and 7 letters. If a list has no word of the length asked for, the English one is used.

## The puzzles
- **Circuit:** every board can be solved, and never starts solved. Extra lines on the blocks lead nowhere or, sometimes, to the end as well. Any line that gets there counts.
- **Password:** the client gets the letters but not the word. With a letter that comes twice, either one fits.

## Keys
Circuit: A and D choose a block, W and S move it, Enter tests. Password: A and D choose a letter, Space places it, Backspace takes one back, Enter checks. X stops. The arrow keys work too.

## Commands
`/puzzle <circuit|password> [easy|normal|hard]` (`Config.TestCommand`, permission `Config.Ace`): to practise. Nothing depends on it.

## Database
None.

## Security
- Answers, tries and time are checked on the server, and nothing is solved in less than 1.5 seconds.
- The circuit board has to be sent to the client, so a changed client could work out the solution. The password is never sent.

## Notes
- Check in game: the sounds, push-to-talk while a puzzle is open, and whether the difficulty is right.
- Languages: en, de, el, es, fr, ja, nl, pl, pt-br, ro.

## Discord log
None. It logs nothing, because solving a puzzle changes nothing by itself.

## 1.0.1: fixes
`positions = 2` for the circuit board could freeze the server, because a board can start in only one way then. Such a board is now made again.

## Support
https://buymeacoffee.com/rexshack · https://rexshack.tebex.store
