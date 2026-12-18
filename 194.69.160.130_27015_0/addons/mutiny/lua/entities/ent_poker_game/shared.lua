-- oink.industries
-- lua source: addons/mutiny/lua/entities/ent_poker_game/shared.lua
ENT.Type = "anim"
ENT.PrintName = "MUTINY Poker Table"
ENT.Spawnable = true
ENT.Category = "Fun + Games"
ENT.Base = "base_gmodentity"

ENT.intermission = 10
ENT.communityDeck = {}
ENT.players = {}

function ENT:getPlayerKey(p)
    for k, v in pairs(self.players) do
        if v.ind and Entity(v.ind) == p then return k end
    end
    return nil
end

function ENT:getPlayersAmount()
    local count = 0
    for k, v in pairs(self.players) do
        if not v.bot then count = count + 1 end
    end
    return count
end

function ENT:getBotsAmount()
    local count = 0
    for k, v in pairs(self.players) do
        if v.bot then count = count + 1 end
    end
    return count
end

function ENT:getReadyPlayersCount()
    local count = 0
    local minChips = math.max(self:GetBigBlind(), 1)
    for k, v in pairs(self.players) do
        if (v.chipStack or 0) >= minChips then
            count = count + 1
        end
    end
    return count
end

function ENT:SetupDataTables()
    self:NetworkVar("Int", 0, "MaxPlayers")
    self:NetworkVar("Float", 0, "EntryBet")
    self:NetworkVar("Int", 1, "GameState")
    self:NetworkVar("Float", 1, "Pot")
    self:NetworkVar("Float", 2, "Bet")
    self:NetworkVar("Bool", 0, "Check")
    self:NetworkVar("Int", 2, "Dealer")
    self:NetworkVar("Int", 3, "Turn")
    self:NetworkVar("Int", 4, "Winner")
    self:NetworkVar("Entity", 0, "TableOwner")
    self:NetworkVar("Float", 3, "RakePercent")
    self:NetworkVar("Float", 4, "SmallBlind")
    self:NetworkVar("Float", 5, "BigBlind")
    self:NetworkVar("Float", 6, "TurnStartTime")
    self:NetworkVar("Int", 5, "SmallBlindPlayer")
    self:NetworkVar("Int", 6, "BigBlindPlayer")

    self:NetworkVarNotify("GameState", function(ent, name, old, new)
        if new == 0 then
            timer.Create("MutinyPoker_intermission" .. self:EntIndex(), self.intermission, 1, function()
                if SERVER and IsValid(self) and #self.players > 1 then
                    self:SetGameState(1)
                    MutinyPoker.GameStates[1].func(self)
                end
            end)
        elseif old == 0 and new == -1 then
            timer.Remove("MutinyPoker_intermission" .. self:EntIndex())
        end

        if CLIENT then
            if old < 1 and new > 0 then
                self.localDeck = {}
                self.communityDeck = {}
                if IsValid(self.deckPot) then
                    self.deckPot:SetModel(MutinyPoker.BetModels[1].mdl)
                    self.deckPot:SetModelScale(MutinyPoker.BetModels[1].scale)
                end
            elseif old > 0 and new < 1 then
                if IsValid(self.deckPot) then
                    self.deckPot:SetModel("models/cards/stack.mdl")
                    self.deckPot:SetModelScale(1.75)
                end
                self.localDeck = {}
                self.communityDeck = {}
            end
        end
    end)

    if CLIENT then
        self:NetworkVarNotify("Pot", function(ent, name, old, new)
            if not IsValid(self.deckPot) then return end
            if self:GetGameState() < 1 then return end

            local matched = false
            for i = 1, #MutinyPoker.BetModels do
                if new < MutinyPoker.BetModels[i].val then
                    self.deckPot:SetModel(MutinyPoker.BetModels[i].mdl)
                    self.deckPot:SetModelScale(MutinyPoker.BetModels[i].scale)
                    matched = true
                    break
                end
            end
            if not matched then
                local last = MutinyPoker.BetModels[#MutinyPoker.BetModels]
                if last then
                    self.deckPot:SetModel(last.mdl)
                    self.deckPot:SetModelScale(last.scale)
                end
            end
        end)
    end

    if SERVER then
        self:NetworkVarNotify("Turn", function(ent, name, old, new)
            timer.Remove("MutinyPoker_TurnTimeout" .. self:EntIndex())

            local state = self:GetGameState()
            if not (state == 3 or state == 5 or state == 7 or state == 9) or new == 0 then
                self:SetTurnStartTime(0)
                return
            end

            if not self.players[new] then return end

            local player = self.players[new]

            local ply = Entity(player.ind)
            if not IsValid(ply) or player.fold or player.ready then
                return
            end

            self:SetTurnStartTime(CurTime())

            if player.bot then
                self:simulateBotAction(new)
                return
            end

            timer.Create("MutinyPoker_TurnTimeout" .. self:EntIndex(), 30, 1, function()
                if not IsValid(self) then return end
                if self:GetTurn() ~= new then return end
                if not self.players[new] then return end

                self.players[new].fold = true
                self.players[new].lastAction = "Folded (timeout)"
                self.players[new].ready = true
                self:updatePlayersTable()

                local plyName = "Unknown"
                local plyEnt = Entity(self.players[new].ind)
                if IsValid(plyEnt) and plyEnt:IsPlayer() then
                    plyName = plyEnt:Nick()
                end
                MutinyPoker.SendNotification(self, plyName .. " folded (timeout)", "warning")

                self:proceed()
            end)

            local canCheck = self:GetCheck()
            local currentBet = self:GetBet()
            local playerPaidBet = player.paidBet or 0

            if playerPaidBet >= currentBet and currentBet > 0 then
                canCheck = true
            end

            net.Start("MutinyPoker.BettingAction", false)
                net.WriteEntity(self)
                net.WriteBool(canCheck)
                net.WriteFloat(currentBet)
            net.Send(ply)
        end)
    end
end

function ENT:getDeckValue(deck)
    local strength = 0
    local value = 0

    local ranks = {}
    local suits = {}
    local suitCards = {[0] = {}, [1] = {}, [2] = {}, [3] = {}}

    local high = nil
    local pair = {}
    local threeKind = nil
    local fourKind = nil
    local straight = nil
    local flush = nil
    local straightFlush = nil

    for i = 0, 12 do
        ranks[i] = 0
        if i >= 0 and i <= 3 then suits[i] = 0 end
    end

    for k, v in pairs(deck) do
        ranks[v.rank] = ranks[v.rank] + 1
        suits[v.suit] = suits[v.suit] + 1
        suitCards[v.suit][#suitCards[v.suit] + 1] = v.rank
    end

    for i = 12, 0, -1 do
        if ranks[i] == 4 then
            fourKind = i
        elseif ranks[i] == 3 then
            threeKind = i
        elseif ranks[i] == 2 then
            pair[#pair + 1] = i
        end

        if high == nil and ranks[i] > 0 then high = i end
    end

    if #deck >= 5 then
        for k, v in pairs(suits) do
            if v >= 5 then flush = k break end
        end

        local sequence = 0
        for i = 0, 12 do
            if ranks[i] > 0 then
                sequence = sequence + 1
                if sequence >= 5 then straight = i end
            else
                sequence = 0
            end
        end

        if ranks[12] > 0 and ranks[0] > 0 and ranks[1] > 0 and ranks[2] > 0 and ranks[3] > 0 then
            if straight == nil or straight < 3 then
                straight = 3
            end
        end

        if flush ~= nil then
            local flushRanks = {}
            for i = 0, 12 do flushRanks[i] = false end
            for _, r in ipairs(suitCards[flush]) do
                flushRanks[r] = true
            end

            local sfSequence = 0
            for i = 0, 12 do
                if flushRanks[i] then
                    sfSequence = sfSequence + 1
                    if sfSequence >= 5 then straightFlush = i end
                else
                    sfSequence = 0
                end
            end

            if flushRanks[12] and flushRanks[0] and flushRanks[1] and flushRanks[2] and flushRanks[3] then
                if straightFlush == nil or straightFlush < 3 then
                    straightFlush = 3
                end
            end
        end
    end

    if straightFlush ~= nil and straightFlush == 12 then
        strength = 9
        value = flush
    elseif straightFlush ~= nil then
        strength = 8
        value = straightFlush
    elseif fourKind ~= nil then
        strength = 7
        value = fourKind
    elseif threeKind ~= nil and #pair > 0 then
        strength = 6
        value = threeKind + pair[1] * 0.01
    elseif flush ~= nil then
        strength = 5
        value = high
    elseif straight ~= nil then
        strength = 4
        value = straight
    elseif threeKind ~= nil then
        strength = 3
        value = threeKind
    elseif #pair >= 2 then
        strength = 2
        value = pair[1] + pair[2] * 0.01
    elseif #pair == 1 then
        strength = 1
        value = pair[1]
    else
        strength = 0
        value = high
    end

    return strength, value
end

function ENT:evaluateFullHand(deck)
    local rankCount = {}
    local suitRanks = {[0] = {}, [1] = {}, [2] = {}, [3] = {}}
    local allRanks = {}

    for i = 0, 12 do rankCount[i] = 0 end

    for _, card in pairs(deck) do
        if card.rank ~= nil and card.suit ~= nil then
            rankCount[card.rank] = rankCount[card.rank] + 1
            table.insert(suitRanks[card.suit], card.rank)
            table.insert(allRanks, card.rank)
        end
    end

    table.sort(allRanks, function(a, b) return a > b end)

    local quads, trips, pairs_ = {}, {}, {}
    for r = 12, 0, -1 do
        if rankCount[r] == 4 then table.insert(quads, r)
        elseif rankCount[r] == 3 then table.insert(trips, r)
        elseif rankCount[r] == 2 then table.insert(pairs_, r) end
    end

    local flushRanks = nil
    for s = 0, 3 do
        if #suitRanks[s] >= 5 then
            flushRanks = {}
            for _, r in ipairs(suitRanks[s]) do table.insert(flushRanks, r) end
            table.sort(flushRanks, function(a, b) return a > b end)
            break
        end
    end

    local rankSet = {}
    for r, c in pairs(rankCount) do if c > 0 then rankSet[r] = true end end

    local function findStraight(set)
        for hi = 12, 4, -1 do
            local ok = true
            for i = 0, 4 do
                if not set[hi - i] then ok = false; break end
            end
            if ok then return hi end
        end
        if set[12] and set[0] and set[1] and set[2] and set[3] then return 3 end
        return nil
    end

    local straightHigh = findStraight(rankSet)
    local straightFlushHigh = nil
    if flushRanks then
        local sfSet = {}
        for _, r in ipairs(flushRanks) do sfSet[r] = true end
        straightFlushHigh = findStraight(sfSet)
    end

    local function topN(n, exclude)
        exclude = exclude or {}
        local res = {}
        for _, r in ipairs(allRanks) do
            local skip = false
            for _, e in ipairs(exclude) do if e == r then skip = true; break end end
            if not skip then
                table.insert(res, r)
                if #res >= n then break end
            end
        end
        while #res < n do table.insert(res, -1) end
        return res
    end

    if straightFlushHigh == 12 then
        return 9, {12, 11, 10, 9, 8}
    end

    if straightFlushHigh ~= nil then
        local hi = straightFlushHigh
        if hi == 3 then return 8, {3, 2, 1, 0, 12} end
        return 8, {hi, hi - 1, hi - 2, hi - 3, hi - 4}
    end

    if #quads > 0 then
        local q = quads[1]
        local k = topN(1, {q})[1]
        return 7, {q, q, q, q, k}
    end

    if #trips > 0 and (#pairs_ > 0 or #trips > 1) then
        local t = trips[1]
        local p = pairs_[1] or trips[2]
        return 6, {t, t, t, p, p}
    end

    if flushRanks then
        return 5, {flushRanks[1] or -1, flushRanks[2] or -1, flushRanks[3] or -1, flushRanks[4] or -1, flushRanks[5] or -1}
    end

    if straightHigh ~= nil then
        local hi = straightHigh
        if hi == 3 then return 4, {3, 2, 1, 0, 12} end
        return 4, {hi, hi - 1, hi - 2, hi - 3, hi - 4}
    end

    if #trips > 0 then
        local t = trips[1]
        local k = topN(2, {t})
        return 3, {t, t, t, k[1], k[2]}
    end

    if #pairs_ >= 2 then
        local hi, lo = pairs_[1], pairs_[2]
        local k = topN(1, {hi, lo})[1]
        return 2, {hi, hi, lo, lo, k}
    end

    if #pairs_ == 1 then
        local p = pairs_[1]
        local k = topN(3, {p})
        return 1, {p, p, k[1], k[2], k[3]}
    end

    return 0, {allRanks[1] or -1, allRanks[2] or -1, allRanks[3] or -1, allRanks[4] or -1, allRanks[5] or -1}
end

