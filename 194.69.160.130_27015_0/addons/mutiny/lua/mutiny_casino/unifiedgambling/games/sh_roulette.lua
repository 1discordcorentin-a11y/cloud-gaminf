-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/unifiedgambling/games/sh_roulette.lua
UnifiedGambling = UnifiedGambling or {}
UnifiedGambling.Roulette = UnifiedGambling.Roulette or {}

local R = UnifiedGambling.Roulette

R.Config = R.Config or {}
R.Config.MinBet = 1000
R.Config.MaxBet = 100000000
R.Config.MaxPayout = 300000000
R.Config.MaxSpots = 48
R.Config.MaxRoundStake = 400000000
R.Config.MaxRoundPayout = 750000000
R.Config.BetTime = 10
R.Config.SpinTime = 8
R.Config.HistorySize = 18
R.Config.AnnounceThreshold = 25000000
R.Config.Chips = {1000, 10000, 100000, 1000000, 10000000, 50000000}

R.PHASE_BETTING = 1
R.PHASE_SPINNING = 2
R.PHASE_PAYOUT = 3

R.KIND_STRAIGHT = 1
R.KIND_SPLIT = 2
R.KIND_STREET = 3
R.KIND_CORNER = 4
R.KIND_LINE = 5
R.KIND_DOZEN = 6
R.KIND_COLUMN = 7
R.KIND_EVEN = 8

R.WheelOrder = {0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26}

R.PocketCount = #R.WheelOrder

R.WheelSlot = {}
for i = 1, #R.WheelOrder do
    R.WheelSlot[R.WheelOrder[i]] = i - 1
end

R.RedNumbers = {}
for _, n in ipairs({1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36}) do
    R.RedNumbers[n] = true
end

function R.IsRed(n)
    return R.RedNumbers[n] == true
end

function R.IsBlack(n)
    return n ~= 0 and not R.RedNumbers[n]
end

function R.GridNumber(col, row)
    return (col - 1) * 3 + (4 - row)
end

function R.GridOf(n)
    if n < 1 or n > 36 then return nil end
    local col = math.floor((n - 1) / 3) + 1
    local row = 4 - (n - (col - 1) * 3)
    return col, row
end

R.Bets = {}
R.ByKey = {}

local function makeKey(kind, nums)
    local sorted = {}
    for i = 1, #nums do sorted[i] = nums[i] end
    table.sort(sorted)
    return kind .. ":" .. table.concat(sorted, ",")
end

local function addBet(kind, pay, nums, label)
    local covers = {}
    for i = 1, #nums do covers[nums[i]] = true end

    local idx = #R.Bets + 1
    R.Bets[idx] = {
        id = idx,
        kind = kind,
        pay = pay,
        nums = nums,
        covers = covers,
        label = label,
        key = makeKey(kind, nums)
    }
    R.ByKey[R.Bets[idx].key] = idx
    return idx
end

addBet(R.KIND_STRAIGHT, 35, {0}, "Straight 0")
for n = 1, 36 do
    addBet(R.KIND_STRAIGHT, 35, {n}, "Straight " .. n)
end

for row = 1, 3 do
    for col = 1, 11 do
        local a = R.GridNumber(col, row)
        local b = R.GridNumber(col + 1, row)
        addBet(R.KIND_SPLIT, 17, {a, b}, "Split " .. a .. "/" .. b)
    end
end

for col = 1, 12 do
    for row = 1, 2 do
        local a = R.GridNumber(col, row)
        local b = R.GridNumber(col, row + 1)
        addBet(R.KIND_SPLIT, 17, {a, b}, "Split " .. math.min(a, b) .. "/" .. math.max(a, b))
    end
end

for _, n in ipairs({1, 2, 3}) do
    addBet(R.KIND_SPLIT, 17, {0, n}, "Split 0/" .. n)
end

for col = 1, 12 do
    local a = R.GridNumber(col, 3)
    addBet(R.KIND_STREET, 11, {a, a + 1, a + 2}, "Street " .. a .. "-" .. (a + 2))
end

addBet(R.KIND_STREET, 11, {0, 1, 2}, "Street 0-1-2")
addBet(R.KIND_STREET, 11, {0, 2, 3}, "Street 0-2-3")

for col = 1, 11 do
    for row = 1, 2 do
        local a = R.GridNumber(col, row + 1)
        local b = R.GridNumber(col, row)
        local c = R.GridNumber(col + 1, row + 1)
        local d = R.GridNumber(col + 1, row)
        addBet(R.KIND_CORNER, 8, {a, b, c, d}, "Corner " .. a .. "-" .. d)
    end
end

addBet(R.KIND_CORNER, 8, {0, 1, 2, 3}, "First Four")

for col = 1, 11 do
    local a = R.GridNumber(col, 3)
    addBet(R.KIND_LINE, 5, {a, a + 1, a + 2, a + 3, a + 4, a + 5}, "Line " .. a .. "-" .. (a + 5))
end

for d = 1, 3 do
    local nums = {}
    for i = 1, 12 do nums[i] = (d - 1) * 12 + i end
    addBet(R.KIND_DOZEN, 2, nums, (d == 1 and "1st" or (d == 2 and "2nd" or "3rd")) .. " Dozen")
end

for row = 1, 3 do
    local nums = {}
    for col = 1, 12 do nums[col] = R.GridNumber(col, row) end
    addBet(R.KIND_COLUMN, 2, nums, "Column " .. (4 - row))
end

do
    local low, high, odd, even, red, black = {}, {}, {}, {}, {}, {}
    for n = 1, 36 do
        if n <= 18 then low[#low + 1] = n else high[#high + 1] = n end
        if n % 2 == 1 then odd[#odd + 1] = n else even[#even + 1] = n end
        if R.IsRed(n) then red[#red + 1] = n else black[#black + 1] = n end
    end

    R.BetLow = addBet(R.KIND_EVEN, 1, low, "1 to 18")
    R.BetEven = addBet(R.KIND_EVEN, 1, even, "Even")
    R.BetRed = addBet(R.KIND_EVEN, 1, red, "Red")
    R.BetBlack = addBet(R.KIND_EVEN, 1, black, "Black")
    R.BetOdd = addBet(R.KIND_EVEN, 1, odd, "Odd")
    R.BetHigh = addBet(R.KIND_EVEN, 1, high, "19 to 36")
end

R.BetCount = #R.Bets

function R.FindBet(kind, nums)
    return R.ByKey[makeKey(kind, nums)]
end

function R.PayoutFor(idx, result, stake)
    local bet = R.Bets[idx]
    if not bet then return 0 end
    if not bet.covers[result] then return 0 end
    return math.floor(stake * (bet.pay + 1))
end

