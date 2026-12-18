-- oink.industries
-- lua source: addons/mutiny/lua/dice/networking/client.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

Dice.LastResults = Dice.LastResults or {}

net.Receive("Dice.RollResult", function()
    local success = net.ReadBool()

    if success then
        local data = {
            rollResult = net.ReadFloat(),
            won = net.ReadBool(),
            multiplier = net.ReadFloat(),
            wonAmount = net.ReadUInt(32),
            target = net.ReadFloat(),
            mode = net.ReadString()
        }

        table.insert(Dice.LastResults, 1, data)
        if #Dice.LastResults > 20 then
            table.remove(Dice.LastResults)
        end

        hook.Run("Dice.RollResult", data)
    else
        local error = net.ReadString()
        UnifiedGambling.Notify(error, "error", 4)
        hook.Run("Dice.RollDenied")
    end
end)

net.Receive("Dice.RequestHistory", function()
    local count = net.ReadUInt(16)
    local history = {}

    for i = 1, count do
        table.insert(history, {
            bet_amount = net.ReadUInt(32),
            target = net.ReadFloat(),
            mode = net.ReadString(),
            roll_result = net.ReadFloat(),
            multiplier = net.ReadFloat(),
            won_amount = net.ReadUInt(32),
            currency = net.ReadString(),
            time = net.ReadUInt(32)
        })
    end

    hook.Run("Dice.HistoryReceived", history)
end)

net.Receive("Dice.RequestLeaderboard", function()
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

    hook.Run("Dice.LeaderboardReceived", leaderboard)
end)

local function Menu()
    if UnifiedGambling and UnifiedGambling.OpenMenu then
        UnifiedGambling.OpenMenu("dice")
        return
    end

    if IsValid(Dice.Frame) then
        Dice.Frame:Remove()
    end

    local frame = vgui.Create("Dice.Frame")
    local width = math.min(ScrW() * 0.8, 1200)
    local height = math.min(ScrH() * 0.85, 800)
    frame:SetSize(width, height)
    frame:Center()
    frame:MakePopup()
    frame:SetTitle(Dice.Config.MenuTitle)
end

net.Receive("Dice.Menu", Menu)
concommand.Add("xenin_dice", Menu)

