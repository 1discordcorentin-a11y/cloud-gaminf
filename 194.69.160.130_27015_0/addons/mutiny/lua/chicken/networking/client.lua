-- oink.industries
-- lua source: addons/mutiny/lua/chicken/networking/client.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

Chicken.LastResults = Chicken.LastResults or {}

local function readObstacles()
    local count = net.ReadUInt(8)
    local obstacles = {}
    for i = 1, count do
        obstacles[i] = net.ReadBool()
    end
    return obstacles
end

net.Receive("Chicken.GameCreated", function()
    local success = net.ReadBool()

    if success then
        local data = {
            difficulty = net.ReadString(),
            lanes = net.ReadUInt(8),
            multipliers = {}
        }
        local count = net.ReadUInt(8)
        for i = 1, count do
            data.multipliers[i] = net.ReadFloat()
        end

        hook.Run("Chicken.GameCreated", data)
    else
        local err = net.ReadString()
        UnifiedGambling.Notify(err, "error", 4)
        hook.Run("Chicken.GameCreateFailed", err)
    end
end)

net.Receive("Chicken.StepResult", function()
    local success = net.ReadBool()

    if success then
        local data = {
            died = net.ReadBool(),
            lane = net.ReadUInt(8),
            multiplier = net.ReadFloat(),
            nextMultiplier = net.ReadFloat(),
            winnings = net.ReadUInt(32),
            finished = net.ReadBool()
        }

        local hasObstacles = net.ReadBool()
        if hasObstacles then
            data.obstacles = readObstacles()
        end

        if data.died or data.finished then
            table.insert(Chicken.LastResults, 1, {
                won = not data.died,
                lane = data.lane,
                multiplier = data.multiplier,
                winnings = data.winnings
            })
            if #Chicken.LastResults > 20 then
                table.remove(Chicken.LastResults)
            end
        end

        hook.Run("Chicken.StepResult", data)
    else
        local err = net.ReadString()
        UnifiedGambling.Notify(err, "error", 4)
        hook.Run("Chicken.StepFailed", err)
    end
end)

net.Receive("Chicken.CashOutResult", function()
    local success = net.ReadBool()

    if success then
        local data = {
            lane = net.ReadUInt(8),
            multiplier = net.ReadFloat(),
            winnings = net.ReadUInt(32),
            obstacles = readObstacles()
        }

        table.insert(Chicken.LastResults, 1, {
            won = true,
            lane = data.lane,
            multiplier = data.multiplier,
            winnings = data.winnings
        })
        if #Chicken.LastResults > 20 then
            table.remove(Chicken.LastResults)
        end

        hook.Run("Chicken.CashOutResult", data)
    else
        local err = net.ReadString()
        UnifiedGambling.Notify(err, "error", 4)
        hook.Run("Chicken.CashOutFailed", err)
    end
end)

net.Receive("Chicken.RequestHistory", function()
    local count = net.ReadUInt(16)
    local history = {}

    for i = 1, count do
        table.insert(history, {
            bet_amount = net.ReadUInt(32),
            difficulty = net.ReadString(),
            lanes_crossed = net.ReadUInt(8),
            multiplier = net.ReadFloat(),
            won_amount = net.ReadUInt(32),
            currency = net.ReadString(),
            time = net.ReadUInt(32)
        })
    end

    hook.Run("Chicken.HistoryReceived", history)
end)

net.Receive("Chicken.RequestLeaderboard", function()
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

    hook.Run("Chicken.LeaderboardReceived", leaderboard)
end)

local function Menu()
    if UnifiedGambling and UnifiedGambling.OpenMenu then
        UnifiedGambling.OpenMenu("chicken")
        return
    end

    if IsValid(Chicken.Frame) then
        Chicken.Frame:Remove()
    end

    local frame = vgui.Create("Chicken.Frame")
    local width = math.min(ScrW() * 0.8, 1300)
    local height = math.min(ScrH() * 0.85, 800)
    frame:SetSize(width, height)
    frame:Center()
    frame:MakePopup()
    frame:SetTitle(Chicken.Config.MenuTitle)
end

net.Receive("Chicken.Menu", Menu)
concommand.Add("xenin_chicken", Menu)

