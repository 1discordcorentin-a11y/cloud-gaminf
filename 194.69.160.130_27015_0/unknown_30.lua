-- oink.industries
-- lua source: mutiny/casino.web.mines
local UG = UnifiedGambling

local CURRENCY = {DarkRP = "cash", Credits = "credits"}
local REVEAL_WAIT = 3

local function grid()
    return Mines.Config.GridSize or 25
end

local function whole(value, lo, hi)
    if type(value) ~= "number" or value ~= value or value ~= math.floor(value) or value < lo or value > hi then return nil end
    return value
end

local function list(values)
    local out = {__array = true}
    for i, v in ipairs(istable(values) and values or {}) do out[i] = v end
    return out
end

local function currencyId()
    local W = UG.Wallet
    if W and W.XeninCurrencyId then return W.XeninCurrencyId() end
    return Mines:GetCurrencyIfNil()
end

local function settle(s)
    s.state.tile, s.state.tileAt = nil, nil
end

return {
    config = function()
        local C = Mines.Config
        return {grid = grid(), minBet = C.MinBet or 1000, maxBet = C.MaxBet or 100000000, tax = C.ServerTax or 0, mines = {min = 1, max = grid() - 1, start = 3}}
    end,

    open = function(s)
        if not s:Gate("sync", 0.25) then return end
        net.Start("Mines.CheckActiveGame")
        net.SendToServer()
    end,

    intents = {
        start = function(s, d)
            local bet, count = whole(d.bet, 1, 4294967295), whole(d.mines, 1, grid() - 1)
            if not bet or not count or not s:Gate("start", 1.1) then return s:Push("refused", {action = "start"}) end
            local currency = currencyId()
            s.state.currency = currency
            net.Start("Mines.CreateGame")
                net.WriteUInt(bet, 32)
                net.WriteUInt(count, 8)
                net.WriteString(currency)
            net.SendToServer()
        end,

        reveal = function(s, d)
            local tile = whole(d.tile, 0, grid() - 1)
            local waiting = s.state.tile ~= nil and RealTime() - s.state.tileAt < REVEAL_WAIT
            if not tile or waiting or not s:Gate("reveal", 0.3) then return s:Push("refused", {action = "reveal", tile = tile}) end
            s.state.tile, s.state.tileAt = tile, RealTime()
            net.Start("Mines.RevealTile")
                net.WriteUInt(tile, 8)
            net.SendToServer()
        end,

        cashout = function(s)
            if not s:Gate("cashout", 1) then return s:Push("refused", {action = "cashout"}) end
            net.Start("Mines.CashOut")
            net.SendToServer()
        end,

        sync = function(s)
            if not s:Gate("sync", 0.5) then return end
            net.Start("Mines.CheckActiveGame")
            net.SendToServer()
        end,
    },

    hooks = {
        ["Mines.GameStarted"] = function(s)
            settle(s)
            s:Push("started", {currency = CURRENCY[s.state.currency] or s:Mode()})
        end,
        ["Mines.GameCreateFailed"] = function(s)
            s:Release("start")
            s:Push("refused", {action = "start"})
        end,
        ["Mines.TileRevealed"] = function(s, d)
            settle(s)
            s:Push("revealed", {
                tile = d.tileIndex, mine = d.isMine == true, over = d.gameOver == true, won = d.won == true,
                mult = d.multiplier or 0, next = d.nextMultiplier or 0, tiles = d.tilesRevealed, win = d.winnings or 0, mines = list(d.mines),
            })
        end,
        ["Mines.TileRevealFailed"] = function(s)
            settle(s)
            s:Push("refused", {action = "reveal"})
        end,
        ["Mines.CashedOut"] = function(s, d)
            settle(s)
            s:Push("cashed", {mult = d.multiplier or 0, win = d.winnings or 0, mines = list(d.mines)})
        end,
        ["Mines.CashOutFailed"] = function(s)
            s:Release("cashout")
            s:Push("refused", {action = "cashout"})
        end,
        ["Mines.ActiveGameLoaded"] = function(s, d)
            settle(s)
            local revealed = {__array = true}
            for tile in SortedPairs(d.revealedTiles or {}) do revealed[#revealed + 1] = tile end
            s:Push("active", {bet = d.bet, mines = d.mineCount, currency = CURRENCY[d.currency] or "cash", tiles = d.tilesRevealed, mult = d.currentMultiplier, revealed = revealed})
        end,
        ["Mines.NoActiveGame"] = function(s)
            settle(s)
            s:Push("idle", {})
        end,
    },
}

