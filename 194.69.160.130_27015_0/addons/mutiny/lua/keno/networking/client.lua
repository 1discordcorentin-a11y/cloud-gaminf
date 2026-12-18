-- oink.industries
-- lua source: addons/mutiny/lua/keno/networking/client.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

Keno.LastResults = Keno.LastResults or {}

net.Receive("Keno.PlayResult", function()
    local success = net.ReadBool()

    if success then
        local risk = net.ReadString()

        local pickCount = net.ReadUInt(4)
        local picks = {}
        for i = 1, pickCount do
            picks[i] = net.ReadUInt(6)
        end

        local drawCount = net.ReadUInt(4)
        local drawn = {}
        for i = 1, drawCount do
            drawn[i] = net.ReadUInt(6)
        end

        local data = {
            risk = risk,
            picks = picks,
            drawn = drawn,
            hits = net.ReadUInt(4),
            won = net.ReadBool(),
            multiplier = net.ReadFloat(),
            wonAmount = net.ReadDouble(),
            roundId = net.ReadUInt(32)
        }

        table.insert(Keno.LastResults, 1, data)
        if #Keno.LastResults > 20 then
            table.remove(Keno.LastResults)
        end

        hook.Run("Keno.PlayResult", data)
    else
        local error = net.ReadString()
        UnifiedGambling.Notify(error, "error", 4)
        hook.Run("Keno.PlayFailed", error)
    end
end)

net.Receive("Keno.RequestHistory", function()
    local count = net.ReadUInt(16)
    local history = {}

    for i = 1, count do
        table.insert(history, {
            bet_amount = net.ReadDouble(),
            risk = net.ReadString(),
            spots = net.ReadUInt(4),
            hits = net.ReadUInt(4),
            multiplier = net.ReadFloat(),
            won_amount = net.ReadDouble(),
            currency = net.ReadString(),
            time = net.ReadUInt(32)
        })
    end

    hook.Run("Keno.HistoryReceived", history)
end)

net.Receive("Keno.RequestLeaderboard", function()
    local count = net.ReadUInt(8)
    local leaderboard = {}

    for i = 1, count do
        table.insert(leaderboard, {
            sid64 = net.ReadString(),
            profit = net.ReadDouble(),
            games_played = net.ReadUInt(16),
            games_won = net.ReadUInt(16),
            highest_multiplier = net.ReadFloat()
        })
    end

    hook.Run("Keno.LeaderboardReceived", leaderboard)
end)

local function Menu()
    if UnifiedGambling and UnifiedGambling.OpenMenu then
        UnifiedGambling.OpenMenu("keno")
        return
    end

    if IsValid(Keno.Frame) then
        Keno.Frame:Remove()
    end

    local frame = vgui.Create("Keno.Frame")
    local width = math.min(ScrW() * 0.8, 1200)
    local height = math.min(ScrH() * 0.85, 800)
    frame:SetSize(width, height)
    frame:Center()
    frame:MakePopup()
    frame:SetTitle(Keno.Config.MenuTitle)
end

net.Receive("Keno.Menu", Menu)
concommand.Add("xenin_keno", Menu)


net.Receive("Keno.DrawSettled", function()
    local id, balance = net.ReadUInt(32), net.ReadDouble()
    Keno.LastDrawSettlement = {id = id, balance = balance}
    hook.Run("Keno.DrawSettled", id, balance)
end)

