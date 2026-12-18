-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/unifiedgambling/games/sh_baccarat.lua
UnifiedGambling = UnifiedGambling or {}
UnifiedGambling.Baccarat = UnifiedGambling.Baccarat or {}

local B = UnifiedGambling.Baccarat

B.Config = B.Config or {}
B.Config.MinBet = 1000
B.Config.MaxBet = 100000000
B.Config.MaxPayout = 400000000
B.Config.MaxRoundStake = 400000000
B.Config.MaxRoundPayout = 750000000
B.Config.BetTime = 8
B.Config.PayoutTime = 5
B.Config.Decks = 8
B.Config.HistorySize = 60
B.Config.AnnounceThreshold = 25000000
B.Config.Chips = {1000, 10000, 100000, 1000000, 10000000, 50000000}

B.PHASE_BETTING = 1
B.PHASE_DEALING = 2
B.PHASE_PAYOUT = 3

B.BET_PLAYER = 1
B.BET_BANKER = 2
B.BET_TIE = 3
B.BET_PPAIR = 4
B.BET_BPAIR = 5

B.RESULT_PLAYER = 1
B.RESULT_BANKER = 2
B.RESULT_TIE = 3

B.Bets = {
    [B.BET_PLAYER] = {id = B.BET_PLAYER, key = "player", label = "Player", pay = 1, ret = 2.00, commission = false},
    [B.BET_BANKER] = {id = B.BET_BANKER, key = "banker", label = "Banker", pay = 1, ret = 1.95, commission = true},
    [B.BET_TIE] = {id = B.BET_TIE, key = "tie", label = "Tie", pay = 8, ret = 9.00, commission = false},
    [B.BET_PPAIR] = {id = B.BET_PPAIR, key = "ppair", label = "Player Pair", pay = 11, ret = 12.00, commission = false},
    [B.BET_BPAIR] = {id = B.BET_BPAIR, key = "bpair", label = "Banker Pair", pay = 11, ret = 12.00, commission = false}
}

B.BetCount = 5

B.RankChars = {"A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"}
B.SuitChars = {[0] = "S", [1] = "H", [2] = "D", [3] = "C"}

function B.CardValue(rank)
    if rank >= 10 then return 0 end
    return rank
end

function B.HandTotal(cards)
    local total = 0
    for i = 1, #cards do
        total = total + B.CardValue(cards[i].r)
    end
    return total % 10
end

function B.BuildBigRoad(history)
    local grid = {}
    local maxCol = 0

    local function get(c, r)
        return grid[c] and grid[c][r]
    end

    local function set(c, r, v)
        grid[c] = grid[c] or {}
        grid[c][r] = v
        if c > maxCol then maxCol = c end
    end

    local col, row, baseCol, last, lastCell = 0, 1, 0, nil, nil
    local carriedTies = 0

    for i = #history, 1, -1 do
        local entry = history[i]

        if entry.result == B.RESULT_TIE then
            if lastCell then
                lastCell.ties = lastCell.ties + 1
            else
                carriedTies = carriedTies + 1
            end
        else
            if last == nil or entry.result ~= last then
                col = baseCol + 1
                row = 1
                while get(col, row) do col = col + 1 end
                baseCol = col
            elseif row < 6 and not get(col, row + 1) then
                row = row + 1
            else
                col = col + 1
                while get(col, row) do col = col + 1 end
            end

            local cell = {
                result = entry.result,
                ties = carriedTies,
                playerPair = entry.playerPair,
                bankerPair = entry.bankerPair
            }
            carriedTies = 0
            set(col, row, cell)
            lastCell = cell
            last = entry.result
        end
    end

    return grid, maxCol
end

function B.PayoutFor(idx, outcome, stake)
    local bet = B.Bets[idx]
    if not bet then return 0 end

    if idx == B.BET_PPAIR then
        return outcome.playerPair and math.floor(stake * bet.ret) or 0
    end

    if idx == B.BET_BPAIR then
        return outcome.bankerPair and math.floor(stake * bet.ret) or 0
    end

    if idx == B.BET_TIE then
        return outcome.result == B.RESULT_TIE and math.floor(stake * bet.ret) or 0
    end

    if outcome.result == B.RESULT_TIE then
        return stake
    end

    if idx == B.BET_PLAYER and outcome.result == B.RESULT_PLAYER then
        return math.floor(stake * bet.ret)
    end

    if idx == B.BET_BANKER and outcome.result == B.RESULT_BANKER then
        return math.floor(stake * bet.ret)
    end

    return 0
end

