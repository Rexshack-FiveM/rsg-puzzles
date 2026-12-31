# rsg-puzzles

> **For FiveM for GTA V Enhanced only.** Not tested on a live server.

Two hacking puzzles that other resources use. Both follow the ones in GTA Online's Agents of Sabotage, drawn new in the style of the framework.

- **Circuit board:** move the blocks up and down until one line runs from the start to the end, then test it. A test lights the line as far as the current gets.
- **Password:** put the letters in the right order. After a wrong guess the right letters stay, and the wrong places are marked.

They are played with the keyboard, and push-to-talk keeps working. The number of tries and the time are limited.

## Where they are used
| Heist | Where |
|---|---|
| rsg-casinoheist 1.2.0 | Each gate in the vault has a fingerprint, a circuit or a password at random |
| rsg-kortzheist 1.1.0 | The laser panel: switches or a circuit. The vault door: a fingerprint or a password |
| rsg-jewelheist 1.2.0 | The alarm's circuit board on the roof, for 20 more seconds at the cases |
| rsg-paletoheist 1.2.0 | The computer behind the counter: the sheriffs come 45 seconds later |

The heists also run without this resource, with the puzzles they had before.

## Install
1. Requires rsg-core.
2. Add `ensure rsg-puzzles` to server.cfg after rsg-core and before the heists.
3. No tables and no items.

Difficulty: `Config.Levels` in `shared/config.lua` says what easy, normal and hard are. Each heist picks its level in its own config. Passwords: `shared/words.lua`, one list for each language. Language: `setr rsg_locale "en"` (en, de, el, es, fr, ja, nl, pl, pt-br, ro; Japanese uses the English words).

To practise (permission `rsg.admin`): `/puzzle circuit` or `/puzzle password`, with `easy`, `normal` or `hard` behind it.

See DOCS.md for how to use them in your own resource.

## Discord log
None. Solving a puzzle changes nothing by itself; the heists log what comes of it.

## 1.0.1: fixes
`positions = 2` for the circuit board could freeze the server, because a board can start in only one way then. Such a board is now made again.

## Support
- https://buymeacoffee.com/rexshack
- https://rexshack.tebex.store

## License
Copyright (C) 2026 RexShack. Released under the [GNU General Public License v3.0](LICENSE) (GPLv3).
