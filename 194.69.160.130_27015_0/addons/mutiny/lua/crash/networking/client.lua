-- oink.industries
-- lua source: addons/mutiny/lua/crash/networking/client.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

Crash.GameState = "waiting"
Crash.CurrentMultiplier = 1.00
Crash.CrashPoint = 0
Crash.RoundID = 0
Crash.CountdownTime = 0
Crash.Players = {}
Crash.TotalPot = 0
Crash.StartTime = 0
Crash.RecentCrashes = Crash.RecentCrashes or {}

net.Receive("Crash.FullState", function()
    Crash.GameState = net.ReadString()
    Crash.RoundID = net.ReadUInt(16)
    Crash.StartTime = net.ReadFloat()
    Crash.CountdownTime = net.ReadUInt(8)

    if Crash.GameState == "crashed" then
        Crash.CrashPoint = net.ReadFloat()
    else
        Crash.CrashPoint = 0
    end

    local playerCount = net.ReadUInt(8)
    Crash.Players = {}
    for i = 1, playerCount do
        local sid64 = net.ReadString()
        Crash.Players[sid64] = {
            nick = net.ReadString(),
            bet = net.ReadUInt(32),
            cashedOut = net.ReadBool(),
            cashoutMultiplier = net.ReadFloat(),
            currency = net.ReadString()
        }
    end

    Crash.TotalPot = net.ReadUInt(32)

    hook.Run("Crash.StateUpdated")
end)

net.Receive("Crash.StateChange", function()
    local oldState = Crash.GameState
    Crash.GameState = net.ReadString()
    Crash.RoundID = net.ReadUInt(16)
    Crash.StartTime = net.ReadFloat()
    Crash.CountdownTime = net.ReadUInt(8)

    if Crash.GameState == "crashed" then
        Crash.CrashPoint = net.ReadFloat()
        Crash.CurrentMultiplier = Crash.CrashPoint
    else
        Crash.CrashPoint = 0
        if Crash.GameState == "active" then
            Crash.CurrentMultiplier = 1.00
        end
    end

    if oldState != "active" and Crash.GameState == "active" then
        hook.Run("Crash.GameStarted")
    elseif oldState != "crashed" and Crash.GameState == "crashed" then
        hook.Run("Crash.GameCrashed")
    end

    hook.Run("Crash.StateUpdated")
end)

net.Receive("Crash.PlayersUpdate", function()
    local playerCount = net.ReadUInt(8)
    Crash.Players = {}
    for i = 1, playerCount do
        local sid64 = net.ReadString()
        Crash.Players[sid64] = {
            nick = net.ReadString(),
            bet = net.ReadUInt(32),
            cashedOut = net.ReadBool(),
            cashoutMultiplier = net.ReadFloat(),
            currency = net.ReadString()
        }
    end

    Crash.TotalPot = net.ReadUInt(32)

    hook.Run("Crash.PlayersUpdated")
end)

net.Receive("Crash.PlayerDelta", function()
    local sid64 = net.ReadString()
    Crash.Players[sid64] = {
        nick = net.ReadString(),
        bet = net.ReadUInt(32),
        cashedOut = net.ReadBool(),
        cashoutMultiplier = net.ReadFloat(),
        currency = net.ReadString()
    }
    Crash.TotalPot = net.ReadUInt(32)

    hook.Run("Crash.PlayersUpdated")
end)

net.Receive("Crash.CountdownUpdate", function()
    Crash.CountdownTime = net.ReadUInt(8)
    hook.Run("Crash.CountdownUpdated")
end)

net.Receive("Crash.PlayerCashOut", function()
    local sid64 = net.ReadString()
    local cashoutMultiplier = net.ReadFloat()

    if Crash.Players[sid64] then
        Crash.Players[sid64].cashedOut = true
        Crash.Players[sid64].cashoutMultiplier = cashoutMultiplier

        if sid64 == LocalPlayer():SteamID64() then
            Crash.AutoCashoutArmed = 0
        end

        hook.Run("Crash.PlayerCashedOut", sid64, cashoutMultiplier)
    end
end)

hook.Add("Crash.GameCrashed", "Crash.ClearAutoArmed", function()
    Crash.AutoCashoutArmed = 0
end)

net.Receive("Crash.RecentCrashes", function()
    local count = net.ReadUInt(8)
    local list = {}
    for i = 1, count do
        list[i] = {
            roundId = net.ReadUInt(16),
            crashPoint = net.ReadFloat()
        }
    end
    Crash.RecentCrashes = list
    hook.Run("Crash.RecentCrashesUpdated")
end)

net.Receive("Crash.AutoCashoutConfirmed", function()
    local applied = net.ReadFloat()
    Crash.AutoCashoutArmed = applied >= 1.01 and applied or 0
    hook.Run("Crash.AutoCashoutConfirmed", Crash.AutoCashoutArmed)
end)

hook.Add("Think", "Crash.UpdateMultiplier", function()
    if Crash.GameState == "active" and Crash.StartTime > 0 then
        local elapsed = CurTime() - Crash.StartTime
        local growthRate = 0.06
        Crash.CurrentMultiplier = math.pow(math.exp(1), growthRate * elapsed)

        if Crash.CurrentMultiplier > (Crash.Config and Crash.Config.MaxMultiplier or 10000) then
            Crash.CurrentMultiplier = Crash.Config.MaxMultiplier or 10000
        end
    end
end)

net.Receive("Crash.RequestHistory", function()
    local count = net.ReadUInt(16)
    local history = {}

    for i = 1, count do
        table.insert(history, {
            round_id = net.ReadUInt(16),
            crash_point = net.ReadFloat(),
            bet_amount = net.ReadUInt(32),
            cashout_multiplier = net.ReadFloat(),
            won_amount = net.ReadUInt(32),
            currency = net.ReadString()
        })
    end

    hook.Run("Crash.HistoryReceived", history)
end)

net.Receive("Crash.RequestLeaderboard", function()
    local count = net.ReadUInt(8)
    local leaderboard = {}

    for i = 1, count do
        table.insert(leaderboard, {
            sid64 = net.ReadString(),
            profit = net.ReadInt(32),
            games_played = net.ReadUInt(16),
            games_won = net.ReadUInt(16),
            highest_multiplier = net.ReadFloat()
        })
    end

    hook.Run("Crash.LeaderboardReceived", leaderboard)
end)

local function Menu()
    if UnifiedGambling and UnifiedGambling.OpenMenu then
        UnifiedGambling.OpenMenu("crash")
        return
    end

    if IsValid(Crash.Frame) then return end

    local frame = vgui.Create("Crash.Frame")
    local width = math.min(ScrW() * 0.7, 1100)
    local height = math.min(ScrH() * 0.8, 700)
    frame:SetSize(width, height)
    frame:Center()
    frame:MakePopup()
    frame:SetTitle(Crash.Config.MenuTitle)
end

net.Receive("Crash.Menu", Menu)
concommand.Add("xenin_crash", Menu)

