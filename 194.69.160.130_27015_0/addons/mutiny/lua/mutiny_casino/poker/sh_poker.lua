-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/poker/sh_poker.lua
MutinyPoker = MutinyPoker or {}

MutinyPoker.Colors = {
    background = Color(13, 13, 13, 220),
    backgroundLight = Color(26, 26, 26, 240),
    navbar = Color(20, 20, 20, 250),
    primary = Color(59, 130, 246),
    accent = Color(88, 209, 187),
    success = Color(46, 204, 113),
    error = Color(239, 68, 68),
    warning = Color(241, 196, 15),
    text = Color(255, 255, 255),
    textMuted = Color(150, 150, 150),
    textDark = Color(100, 100, 100),
    money = Color(46, 204, 113),
    gold = Color(255, 215, 0),
}

MutinyPoker.Config = {
    MaxBet = 1000000000,
    MinBet = 1,
    MaxPlayers = 6,
    DefaultEntryFee = 100000,
}

MutinyPoker.HandStrength = {
    [0] = "High Card",
    [1] = "Pair",
    [2] = "Two Pair",
    [3] = "Three of a Kind",
    [4] = "Straight",
    [5] = "Flush",
    [6] = "Full House",
    [7] = "Four of a Kind",
    [8] = "Straight Flush",
    [9] = "Royal Flush"
}

MutinyPoker.HandDesc = {
    [0] = "Your highest card determines your hand",
    [1] = "Two cards of the same rank",
    [2] = "Two different pairs",
    [3] = "Three cards of the same rank",
    [4] = "Five cards in sequence",
    [5] = "Five cards of the same suit",
    [6] = "Three of a kind plus a pair",
    [7] = "Four cards of the same rank",
    [8] = "Five sequential cards of the same suit",
    [9] = "A, K, Q, J, 10 all of the same suit"
}

MutinyPoker.RankNames = {
    [0] = "2", [1] = "3", [2] = "4", [3] = "5", [4] = "6",
    [5] = "7", [6] = "8", [7] = "9", [8] = "10",
    [9] = "J", [10] = "Q", [11] = "K", [12] = "A"
}

MutinyPoker.RankNamesLong = {
    [0] = "Two", [1] = "Three", [2] = "Four", [3] = "Five", [4] = "Six",
    [5] = "Seven", [6] = "Eight", [7] = "Nine", [8] = "Ten",
    [9] = "Jack", [10] = "Queen", [11] = "King", [12] = "Ace"
}

MutinyPoker.SuitNames = {
    [0] = "Clubs", [1] = "Diamonds", [2] = "Hearts", [3] = "Spades"
}

MutinyPoker.SuitSymbols = {
    [0] = "♣", [1] = "♦", [2] = "♥", [3] = "♠"
}

MutinyPoker.SuitColors = {
    [0] = Color(50, 50, 50),
    [1] = Color(220, 50, 50),
    [2] = Color(220, 50, 50),
    [3] = Color(50, 50, 50)
}

MutinyPoker.BotNames = {"Alex", "Jordan", "Sam", "Taylor", "Morgan", "Casey", "Riley", "Quinn", "Avery", "Drew", "Blake", "Reese", "Skyler", "Jamie", "Cameron", "Parker"}

MutinyPoker.GameStates = {
    [1] = {
        text = "Entry Fee",
        func = function(e) if CLIENT then return end e:entryFee() end
    },
    [2] = {
        text = "Dealing Cards...",
        func = function(e) if CLIENT then return end e:beginRound() end
    },
    [3] = {
        text = "Pre-Flop",
        func = function(e) if CLIENT then return end e:bettingRound() end
    },
    [4] = {
        text = "The Flop",
        func = function(e) if CLIENT then return end e:revealCommunityCards({1,2,3}) end
    },
    [5] = {
        text = "Flop Betting",
        func = function(e) if CLIENT then return end e:bettingRound() end
    },
    [6] = {
        text = "The Turn",
        func = function(e) if CLIENT then return end e:revealCommunityCards(4) end
    },
    [7] = {
        text = "Turn Betting",
        func = function(e) if CLIENT then return end e:bettingRound() end
    },
    [8] = {
        text = "The River",
        func = function(e) if CLIENT then return end e:revealCommunityCards(5) end
    },
    [9] = {
        text = "River Betting",
        func = function(e) if CLIENT then return end e:bettingRound() end
    },
    [10] = {
        text = "Showdown",
        func = function(e) if CLIENT then return end e:revealCards() end,
        final = true
    },
    [11] = {
        text = function(e)
            if not IsValid(e) then return "Winner!" end
            local w = e.players[e:GetWinner()]
            if not w then return "Winner!" end
            local ent = Entity(w.ind)
            if not IsValid(ent) then return "Winner!" end
            local name = ent:IsPlayer() and ent:Nick() or ("[Bot] " .. ent:GetBotName())
            return name .. " Wins!"
        end,
        func = function(e) if CLIENT then return end e:finishRound() end
    }
}

MutinyPoker.CardNum = 2
MutinyPoker.CommunityCardNum = 5

MutinyPoker.BetModels = {
    [1] = {mdl = Model("models/items/currencypack_small.mdl"), val = 500, scale = 0.4},
    [2] = {mdl = Model("models/items/currencypack_medium.mdl"), val = 5000, scale = 0.5},
    [3] = {mdl = Model("models/items/currencypack_large.mdl"), val = 999999999, scale = 0.6}
}

if CLIENT then
    MutinyPoker.CardMaterials = {}
    for suit = 0, 3 do
        MutinyPoker.CardMaterials[suit] = {}
        for rank = 0, 12 do
            MutinyPoker.CardMaterials[suit][rank] = Material("gpoker/cards/" .. suit .. rank .. ".png", "smooth")
        end
    end
    MutinyPoker.CardBack = Material("gpoker/cards/back.png", "smooth")

    local blurMat = Material("pp/blurscreen")
    local gradientMat = Material("gui/gradient")

    function MutinyPoker.ShadowText(text, font, x, y, col, alignX, alignY)
        draw.SimpleText(text, font, x + 1, y + 1, Color(0, 0, 0, 180), alignX, alignY)
        draw.SimpleText(text, font, x, y, col, alignX, alignY)
    end

    function MutinyPoker.DrawBlur(panel, amount)
        amount = amount or 3
        local x, y = panel:LocalToScreen(0, 0)
        local w, h = panel:GetSize()

        surface.SetDrawColor(255, 255, 255)
        surface.SetMaterial(blurMat)

        for i = 1, amount do
            blurMat:SetFloat("$blur", (i / amount) * 4)
            blurMat:Recompute()
            render.UpdateScreenEffectTexture()
            render.SetScissorRect(x, y, x + w, y + h, true)
            surface.DrawTexturedRect(-x, -y, ScrW(), ScrH())
            render.SetScissorRect(0, 0, 0, 0, false)
        end
    end

    function MutinyPoker.DrawGradientBox(x, y, w, h, accentColor)
        surface.SetDrawColor(accentColor.r, accentColor.g, accentColor.b, 75)
        surface.SetMaterial(gradientMat)
        surface.DrawTexturedRectRotated(x + w / 2, y + h / 2, h, w, 90)
    end

    function MutinyPoker.PanelPaint(panel, w, h, accentColor)
        MutinyPoker.DrawBlur(panel, 3)
        MutinyPoker.DrawGradientBox(0, 0, w, h, accentColor or MutinyPoker.Colors.primary)
        draw.RoundedBox(8, 0, 0, w, h, MutinyPoker.Colors.background)
        draw.RoundedBox(0, 0, h - 3, w, 3, accentColor or MutinyPoker.Colors.primary)
    end
end

function MutinyPoker.GetTableFromPlayer(p)
    p = p or (CLIENT and LocalPlayer())
    if not IsValid(p) then return nil end
    for _, ent in ipairs(ents.FindByClass("ent_poker_game")) do
        if IsValid(ent) and ent:getPlayerKey(p) then
            return ent
        end
    end
    return nil
end

function MutinyPoker.FormatMoney(amount)
    amount = math.floor(amount)
    if amount >= 1000000000 then
        return string.format("$%.1fB", amount / 1000000000)
    elseif amount >= 1000000 then
        return string.format("$%.1fM", amount / 1000000)
    elseif amount >= 1000 then
        return string.format("$%.1fK", amount / 1000)
    end
    return "$" .. tostring(amount)
end

function MutinyPoker.GetStrengthColor(strength)
    if strength >= 8 then return MutinyPoker.Colors.gold end
    if strength >= 6 then return MutinyPoker.Colors.success end
    if strength >= 4 then return MutinyPoker.Colors.primary end
    if strength >= 2 then return MutinyPoker.Colors.accent end
    return MutinyPoker.Colors.textMuted
end

function MutinyPoker.FancyHandName(st, vl)
    if st == 0 then
        return "High Card, " .. MutinyPoker.RankNamesLong[vl]
    elseif st == 1 then
        return "Pair of " .. MutinyPoker.RankNamesLong[vl] .. "s"
    elseif st == 2 then
        local highPair = math.floor(vl)
        local lowPair = math.Round((vl - highPair) * 100)
        return "Two Pair, " .. MutinyPoker.RankNamesLong[highPair] .. "s and " .. MutinyPoker.RankNamesLong[lowPair] .. "s"
    elseif st == 3 then
        return "Three of a Kind, " .. MutinyPoker.RankNamesLong[vl] .. "s"
    elseif st == 4 then
        return "Straight, " .. MutinyPoker.RankNamesLong[vl] .. " high"
    elseif st == 5 then
        return "Flush, " .. MutinyPoker.RankNamesLong[vl] .. " high"
    elseif st == 6 then
        local threeKind = math.floor(vl)
        local pair = math.Round((vl - threeKind) * 100)
        return "Full House, " .. MutinyPoker.RankNamesLong[threeKind] .. "s over " .. MutinyPoker.RankNamesLong[pair] .. "s"
    elseif st == 7 then
        return "Four of a Kind, " .. MutinyPoker.RankNamesLong[vl] .. "s"
    elseif st == 8 then
        return "Straight Flush, " .. MutinyPoker.RankNamesLong[vl] .. " high"
    else
        return "Royal Flush"
    end
end

function MutinyPoker.GetMoney(ent)
    if not IsValid(ent) then return 0 end
    if ent:IsPlayer() then
        return ent:getDarkRPVar("money") or 0
    end
    return ent.GetBotMoney and ent:GetBotMoney() or 0
end

function MutinyPoker.CanAfford(ent, amount)
    if not IsValid(ent) then return false end
    if amount <= 0 then return true end
    return MutinyPoker.GetMoney(ent) >= amount
end

