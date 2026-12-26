Config = {}

-- How hard the puzzles are. The resource that uses a puzzle picks the level: 'easy', 'normal' or 'hard'.
Config.Levels = {
    -- blocks: columns to line up (3 to 10). positions: places a block can be moved to (2 to 5). lines: lines on each block, only some of
    -- them lead to the end (1 to 4). tries: tests of the circuit. seconds: time for it.
    circuit = {
        easy = { blocks = 5, positions = 3, lines = 2, tries = 5, seconds = 45 },
        normal = { blocks = 6, positions = 4, lines = 2, tries = 4, seconds = 45 },
        hard = { blocks = 8, positions = 5, lines = 2, tries = 4, seconds = 60 },
    },
    -- length: letters in the password (5 to 7, or what shared/words.lua has). tries: guesses. seconds: time for it.
    password = {
        easy = { length = 5, tries = 5, seconds = 40 },
        normal = { length = 6, tries = 4, seconds = 45 },
        hard = { length = 7, tries = 4, seconds = 60 },
    },
}

Config.Reach = 3.5            -- metres a player can move away from where a puzzle is before it closes, when the other resource does not say

Config.Ace = 'rsg.admin'      -- permission for the staff command
Config.TestCommand = 'puzzle' -- /puzzle <circuit|password> [easy|normal|hard]: a puzzle to practise, nothing depends on it (false for none)
