-- oink.industries
-- lua source: addons/mutiny/lua/russianroulette/networking/client.lua

local IsValid = IsValid
local pairs = pairs

local function ActiveCurrency()
    local Wallet = UnifiedGambling and UnifiedGambling.Wallet
    if (Wallet and Wallet.XeninCurrencyId) then
        return Wallet.XeninCurrencyId()
    end
    return RussianRoulette:GetCurrencyIfNil()
end

net.Receive("RussianRoulette.Create", function(len)
    local id = net.ReadUInt(24)
    local author = net.ReadEntity()
    local money = net.ReadUInt(32)
    local lives = net.ReadUInt(8)
    local announceCreation = net.ReadBool()
    local currency = net.ReadString()

    RussianRoulette.Games[id] = {
        author = author,
        bet = money,
        lives = lives,
        authorLives = lives,
        challengerLives = lives,
        currency = currency
    }

    if (announceCreation and IsValid(author)) then
        chat.AddText(
            RussianRoulette.Config.ChatPrefixColor, RussianRoulette.Config.ChatPrefix,
            author,
            color_white, " created a Russian Roulette for ",
            Color(100, 255, 100), RussianRoulette:GetCurrency(currency):Format(money),
            color_white, " with ",
            Color(255, 200, 100), lives .. " lives"
        )
    end

    hook.Run("RussianRoulette.Created", id)
end)

net.Receive("RussianRoulette.Remove", function(len)
    local id = net.ReadUInt(24)

    RussianRoulette.Games[id] = nil

    hook.Run("RussianRoulette.Removed", id)
end)

net.Receive("RussianRoulette.Join", function(len)
    local id = net.ReadUInt(24)
    local lives = net.ReadUInt(8)

    hook.Run("RussianRoulette.Join", id, lives)
    RussianRoulette.Games[id] = nil
    hook.Run("RussianRoulette.Removed", id)
end)

net.Receive("RussianRoulette.Join.Error", function(len)
    local str = net.ReadString()

    UnifiedGambling.Notify(str, "error", 5)

    hook.Run("RussianRoulette.Join.Error", str)
end)

net.Receive("RussianRoulette.PlayerJoined", function(len)
    local id = net.ReadUInt(24)
    local challenger = net.ReadEntity()
    local lives = net.ReadUInt(8)

    hook.Run("RussianRoulette.PlayerJoined", id, challenger, lives)
    RussianRoulette.Games[id] = nil
    hook.Run("RussianRoulette.Removed", id)
end)

net.Receive("RussianRoulette.AnnounceWinner", function(len)
    local winner = net.ReadEntity()
    local money = net.ReadUInt(32)
    local loser = net.ReadEntity()
    local currency = net.ReadString()
    if (!IsValid(winner)) then return end
    if (!IsValid(loser)) then return end

    chat.AddText(
        RussianRoulette.Config.ChatPrefixColor, RussianRoulette.Config.ChatPrefix,
        winner,
        color_white, " won ",
        Color(100, 255, 100), RussianRoulette:GetCurrency(currency):Format(money),
        color_white, " in Russian Roulette against ",
        loser
    )
end)

hook.Add("RussianRoulette.Join", "RussianRoulette", function(id, lives)
    local tbl = RussianRoulette.Games[id]
    if (!tbl) then
        tbl = {
            author = nil,
            bet = 0,
            lives = lives,
            currency = ActiveCurrency()
        }
    end
    tbl.gameId = id
    RussianRoulette:CreateGameUI(id, LocalPlayer(), lives, tbl)
end)

hook.Add("RussianRoulette.PlayerJoined", "RussianRoulette", function(id, challenger, lives)
    local tbl = RussianRoulette.Games[id]
    if (!tbl) then
        tbl = {
            author = LocalPlayer(),
            bet = 0,
            lives = lives,
            currency = ActiveCurrency()
        }
    end
    tbl.gameId = id
    RussianRoulette:CreateGameUI(id, challenger, lives, tbl)
end)

function RussianRoulette:CreateGameUI(id, challenger, lives, tbl)
    if hook.Run("RussianRoulette.ShowGame", id, challenger, lives, tbl) == true then return end
    if UnifiedGambling and IsValid(UnifiedGambling.Frame) then
        UnifiedGambling.Frame:SetVisible(false)
        RussianRoulette.HiddenUnifiedGambling = true
    end

    if IsValid(RussianRoulette.Frame) then
        RussianRoulette.Frame:SetVisible(false)
        RussianRoulette.HiddenStandaloneMenu = true
    end

    local frame = vgui.Create("RussianRoulette.Game")
    frame:SetInfo({
        author = tbl.author or LocalPlayer(),
        challenger = challenger,
        money = tbl.bet * 2,
        currency = tbl.currency,
        lives = lives,
        authorLives = lives,
        challengerLives = lives,
        gameId = id
    })

    RussianRoulette.ActiveGameUI = frame
end

local function Menu()
    if UnifiedGambling and UnifiedGambling.OpenMenu then
        UnifiedGambling.OpenMenu("russianroulette")
        return
    end

    if (IsValid(RussianRoulette.Frame)) then return end

    local frame = vgui.Create("RussianRoulette.Frame")
    local width = math.min(ScrW(), 960)
    local height = math.min(ScrH(), 720)
    frame:SetSize(width, height)
    frame:Center()
    frame:MakePopup()
    frame:SetTitle(RussianRoulette.Config.MenuTitle)
end

net.Receive("RussianRoulette.Menu", Menu)
concommand.Add("xenin_russianroulette", Menu)

