-- oink.industries
-- lua source: addons/mutiny/lua/mines/networking/client.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local function ReadMultiplier()
    return math.floor(net.ReadFloat() * 10000 + 0.5) / 10000
end

net.Receive("Mines.GameCreated", function()
    local success = net.ReadBool()

    if success then
        local gameId = net.ReadString()
        hook.Run("Mines.GameStarted", gameId)
    else
        local error = net.ReadString()
        UnifiedGambling.Notify(error, "error", 4)
        hook.Run("Mines.GameCreateFailed", error)
    end
end)

net.Receive("Mines.TileRevealed", function()
    local success = net.ReadBool()

    if success then
        local data = {}
        data.isMine = net.ReadBool()
        data.gameOver = net.ReadBool()
        data.won = net.ReadBool()
        data.multiplier = ReadMultiplier()

        if net.ReadBool() then
            data.tilesRevealed = net.ReadUInt(8)
        end

        data.nextMultiplier = ReadMultiplier()
        data.winnings = net.ReadUInt(32)

        if net.ReadBool() then
            local count = net.ReadUInt(8)
            local mines = {}
            for i = 1, count do
                mines[i] = net.ReadUInt(5)
            end
            data.mines = mines
        end

        data.tileIndex = net.ReadUInt(8)
        hook.Run("Mines.TileRevealed", data)
    else
        local error = net.ReadString()
        hook.Run("Mines.TileRevealFailed", error)
        UnifiedGambling.Notify(error, "error", 4)
    end
end)

net.Receive("Mines.CashOut", function()
    local success = net.ReadBool()

    if success then
        local data = {
            multiplier = ReadMultiplier(),
            winnings = net.ReadUInt(32),
            mines = {}
        }

        if net.ReadBool() then
            local count = net.ReadUInt(8)
            for i = 1, count do
                data.mines[i] = net.ReadUInt(5)
            end
        end

        hook.Run("Mines.CashedOut", data)
    else
        local error = net.ReadString()
        UnifiedGambling.Notify(error, "error", 4)
        hook.Run("Mines.CashOutFailed", error)
    end
end)

net.Receive("Mines.RequestHistory", function()
    local count = net.ReadUInt(16)
    local history = {}
    for i = 1, count do
        history[i] = {
            bet_amount = net.ReadUInt(32),
            mine_count = net.ReadUInt(8),
            tiles_revealed = net.ReadUInt(8),
            multiplier = ReadMultiplier(),
            won_amount = net.ReadUInt(32),
            currency = net.ReadString(),
            time = net.ReadUInt(32)
        }
    end
    hook.Run("Mines.HistoryReceived", history)
end)

net.Receive("Mines.RequestLeaderboard", function()
    local count = net.ReadUInt(8)
    local leaderboard = {}
    for i = 1, count do
        leaderboard[i] = {
            sid64 = net.ReadString(),
            profit = net.ReadInt(32),
            games_played = net.ReadUInt(16),
            games_won = net.ReadUInt(16),
            highest_multiplier = ReadMultiplier(),
            most_tiles_revealed = net.ReadUInt(16)
        }
    end
    hook.Run("Mines.LeaderboardReceived", leaderboard)
end)

net.Receive("Mines.ActiveGameData", function()
    local hasActiveGame = net.ReadBool()

    if hasActiveGame then
        local data = {
            bet = net.ReadUInt(32),
            mineCount = net.ReadUInt(8),
            currency = net.ReadString(),
            tilesRevealed = net.ReadUInt(8),
            currentMultiplier = ReadMultiplier(),
            revealedTiles = {}
        }

        local revealedCount = net.ReadUInt(8)
        for i = 1, revealedCount do
            local tile = net.ReadUInt(8)
            data.revealedTiles[tile] = true
        end

        hook.Run("Mines.ActiveGameLoaded", data)
    else
        hook.Run("Mines.NoActiveGame")
    end
end)

local function Menu()
    if UnifiedGambling and UnifiedGambling.OpenMenu then
        UnifiedGambling.OpenMenu("mines")
        return
    end

    if IsValid(Mines.Frame) then
        Mines.Frame:Remove()
    end

    local frame = vgui.Create("Mines.Frame")
    local width = math.min(ScrW() * 0.8, 1200)
    local height = math.min(ScrH() * 0.85, 800)
    frame:SetSize(width, height)
    frame:Center()
    frame:MakePopup()
    frame:SetTitle(Mines.Config.MenuTitle)

    net.Start("Mines.CheckActiveGame")
    net.SendToServer()
end

net.Receive("Mines.Menu", Menu)
concommand.Add("xenin_mines", Menu)

