-- Makes the puzzles and checks the answers. A resource asks for a puzzle for a player (Create), its client shows it (Play), and its server
-- then asks how it ended (Result). The client is never asked whether a puzzle was solved.
local OPEN_MS = 30000        -- a puzzle nobody opened in this time is gone
local GRACE_MS = 3000        -- for the way of the last answer
local LEAST_MS = 1500        -- nobody solves one faster than this
local games = {}             -- [src] = the puzzle of a player, one at a time: { id, kind, cfg, made, at, tries, state }
local nextId = 0

local function int(v, min, max)
    v = math.tointeger(v)
    return v and v >= min and v <= max and v or nil
end
local function setting(v, min, max) return math.max(min, math.min(max, math.floor(tonumber(v) or min))) end
local function shuffle(list)
    for i = #list, 2, -1 do
        local j = math.random(i)
        list[i], list[j] = list[j], list[i]
    end
    return list
end

---------------------------------------------------------------- the circuit board
-- Every block has lines from its left to its right edge, and can be moved up and down. Rows count from 0 at the top. A line that enters at
-- `a` on a block moved down by `at` meets the previous block's line that leaves on row a + at.
local HEIGHT = 6 -- rows on a block

-- Whether the current runs from the start to the end.
local function flows(g, moved)
    local row = g.from
    for i, lines in ipairs(g.blocks) do
        local out
        for _, line in ipairs(lines) do if line[1] + moved[i] == row then out = line[2] + moved[i] end end
        if not out then return false end
        row = out
    end
    return row == g.to
end

local function board(g, n, places, count)
    local right, rows = {}, {}
    for i = 1, n do right[i] = math.random(0, places - 1) end
    -- The row on which the line crosses from one block to the next has to be on both of them.
    for i = 0, n do
        local a, b = right[math.max(1, i)], right[math.min(n, i + 1)]
        rows[i] = math.random(math.max(a, b), math.min(a, b) + HEIGHT - 1)
    end
    g.places, g.rows, g.from, g.to, g.blocks = places, HEIGHT + places - 1, rows[0], rows[n], {}
    for i = 1, n do
        local lines, ins, outs = { { rows[i - 1] - right[i], rows[i] - right[i] } }, {}, {}
        for r = 0, HEIGHT - 1 do
            if r ~= lines[1][1] then ins[#ins + 1] = r end
            if r ~= lines[1][2] then outs[#outs + 1] = r end
        end
        shuffle(ins)
        shuffle(outs)
        for k = 1, count - 1 do lines[k + 1] = { ins[k], outs[k] } end
        g.blocks[i] = shuffle(lines)
    end
    g.start = {} -- like the game: no block starts where it belongs
    for i = 1, n do g.start[i] = (right[i] + math.random(1, places - 1)) % places end
end
-- A whole new board when the current already runs: with two positions there is only one way to start.
local function circuit(g, cfg)
    local n, places, count = setting(cfg.blocks, 3, 10), setting(cfg.positions, 2, 5), setting(cfg.lines, 1, 4)
    repeat board(g, n, places, count) until not flows(g, g.start)
end

---------------------------------------------------------------- the password
local function letters(word)
    local list = {}
    for _, c in utf8.codes(word) do list[#list + 1] = utf8.char(c) end
    return list
end
local function words(lang)
    local list = {}
    for _, word in ipairs(Words[lang] or {}) do
        local n = utf8.len(word)
        if n then
            list[n] = list[n] or {}
            list[n][#list[n] + 1] = word
        end
    end
    return list
end
local ENGLISH = words('en')
local byLength = words(GetConvar('rsg_locale', 'en'))

local function password(g, cfg)
    local n = setting(cfg.length, 3, 12)
    local list = byLength[n] or ENGLISH[n] or ENGLISH[6]
    local word = list[math.random(#list)]
    g.word = letters(word)
    repeat g.pool = shuffle(letters(word)) until table.concat(g.pool) ~= word
end

---------------------------------------------------------------- one puzzle
local MAKE = { circuit = circuit, password = password }

-- Makes a puzzle for a player and returns its number, or nil when there is no such kind. It replaces the one they had.
local function create(src, kind, level)
    src = tonumber(src)
    local make, levels = MAKE[kind], Config.Levels[kind]
    local cfg = levels and (levels[level or 'normal'] or levels.normal)
    if not src or not make or not cfg then return nil end
    nextId = nextId + 1
    local g = { id = nextId, kind = kind, made = GetGameTimer(), state = 'new', tries = setting(cfg.tries, 1, 99), seconds = setting(cfg.seconds, 10, 170) }
    make(g, cfg)
    games[src] = g
    return g.id
end
exports('Create', create)

-- How a puzzle ended: 'solved', 'failed' (no tries or no time left), 'stopped' (not finished), or nil when there is no such puzzle.
-- Asking ends it, so every puzzle counts once.
exports('Result', function(src, id)
    src = tonumber(src)
    local g = src and games[src]
    if not g or g.id ~= id then return nil end
    games[src] = nil
    if g.state == 'solved' or g.state == 'failed' then return g.state end
    if g.at and GetGameTimer() - g.at >= g.seconds * 1000 - 500 then return 'failed' end
    return 'stopped'
end)

exports('Kinds', function() return { 'circuit', 'password' } end)

-- The player's game opens it. The time runs from now on.
Callback.register('open', function(src, id)
    local g = games[src]
    if not g or g.id ~= id or g.state ~= 'new' or GetGameTimer() - g.made > OPEN_MS then return { ok = false } end
    g.state, g.at = 'open', GetGameTimer()
    return { ok = true, kind = g.kind, tries = g.tries, seconds = g.seconds, letters = g.pool, blocks = g.blocks, start = g.start, places = g.places, rows = g.rows, from = g.from, to = g.to }
end)

-- An answer. Circuit: how far each block is moved. Password: the numbers of the letters, in order.
local TRY = {
    circuit = function(g, v)
        if #v ~= #g.blocks then return nil end
        local moved = {}
        for i = 1, #g.blocks do
            moved[i] = int(v[i], 0, g.places - 1)
            if not moved[i] then return nil end
        end
        return flows(g, moved)
    end,
    password = function(g, v)
        if #v ~= #g.word then return nil end
        local seen, right, all = {}, {}, true
        for i = 1, #g.word do
            local n = int(v[i], 1, #g.pool)
            if not n or seen[n] then return nil end
            seen[n] = true
            right[i] = g.pool[n] == g.word[i]
            all = all and right[i]
        end
        return all, right
    end,
}
Callback.register('try', function(src, id, value)
    local g = games[src]
    if not g or g.id ~= id or g.state ~= 'open' or type(value) ~= 'table' then return { ok = false, over = true } end
    local took = GetGameTimer() - g.at
    if took > g.seconds * 1000 + GRACE_MS then
        g.state = 'failed'
        return { ok = false, over = true }
    end
    local ok, right = TRY[g.kind](g, value)
    if ok == nil or took < LEAST_MS then return { ok = false, tries = g.tries } end
    if ok then
        g.state = 'solved'
        return { ok = true }
    end
    g.tries = g.tries - 1
    if g.tries <= 0 then g.state = 'failed' end
    return { ok = false, wrong = true, right = right, tries = g.tries, over = g.tries <= 0 }
end)

---------------------------------------------------------------- staff, and players who leave
if Config.TestCommand then
    RegisterCommand(Config.TestCommand, function(src, args)
        if src == 0 then return print('Use this command in game.') end
        local function say(key, kind, ...) exports['rsg-core']:Notify(src, { description = L(key, ...), type = kind, icon = 'info' }) end
        if not IsPlayerAceAllowed(src, Config.Ace) then return say('err_access', 'error') end
        local level = args[2] or 'normal'
        if not MAKE[args[1]] or not Config.Levels[args[1]][level] then return say('usage', 'info', Config.TestCommand) end
        TriggerClientEvent('rsg-puzzles:client:practise', src, create(src, args[1], level))
    end, false)
end

local function gone(src) games[src] = nil end
AddEventHandler('rsg-core:server:playerUnloaded', gone)
AddEventHandler('playerDropped', function() gone(source) end)
