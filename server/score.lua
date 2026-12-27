-- What a dart scores. x and z are metres from the middle of the board, as the thrower sees it: x to the right, z up.
-- Sizes, the small correction and the order of the numbers are those of the game's own darts (darts.c).
local ORDER = { 20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5 }
Score = {}

-- Returns points, ring ('bull', 'outer', 'triple', 'double', 'single' or 'miss'), number, and the distance to the middle.
function Score.of(x, z)
    x, z = x + 0.0041, z + 0.0002
    local d = math.sqrt(x * x + z * z)
    if d < 0.009 then return 50, 'bull', 25, d end
    if d < 0.021 then return 25, 'outer', 25, d end
    if d >= 0.226 then return 0, 'miss', 0, d end
    local angle = math.deg(math.atan(x, z)) % 360.0 -- clockwise from the top
    local n = ORDER[math.floor((angle + 9.0) / 18.0) % 20 + 1]
    if d > 0.1285 and d < 0.1405 then return n * 3, 'triple', n, d end
    if d > 0.2132 then return n * 2, 'double', n, d end
    return n, 'single', n, d
end

-- What is left after a dart. Returns the new rest and 'on', 'won' or 'bust'.
function Score.take(left, points, ring)
    local rest = left - points
    local out = not Config.DoubleOut or ring == 'double' or ring == 'bull'
    if rest == 0 and out then return 0, 'won' end
    if rest < 0 or rest == 0 or Config.DoubleOut and rest == 1 then return left, 'bust' end
    return rest, 'on'
end

-- A random number around 0 that is mostly small (normal distribution, never more than three times the size).
function Score.scatter(size)
    local r = math.min(3.0, math.sqrt(-2.0 * math.log(1.0 - math.random())))
    return r * math.cos(2.0 * math.pi * math.random()) * size
end
