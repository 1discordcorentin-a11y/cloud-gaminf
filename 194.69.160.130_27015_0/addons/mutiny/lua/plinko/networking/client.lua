-- oink.industries
-- lua source: addons/mutiny/lua/plinko/networking/client.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local function ReadPath(rows)
    local pathBits = net.ReadUInt(rows)
    local path = {}
    for b = 1, rows do
        path[b] = bit.band(bit.rshift(pathBits, b - 1), 1)
    end
    return path
end

net.Receive("Plinko.BallDropped", function()
    local success = net.ReadBool()

    if success then
        local slot = net.ReadUInt(5)
        local rows = net.ReadUInt(5)
        local winnings = net.ReadDouble()
        local betAmount = net.ReadUInt(32)
        local multiplier = net.ReadFloat()
        local won = net.ReadBool()
        local path = ReadPath(rows)
        hook.Run("Plinko.BallDropped", {
            slot = slot,
            rows = rows,
            winnings = winnings,
            betAmount = betAmount,
            multiplier = multiplier,
            won = won,
            path = path,
            ballId = net.ReadUInt(32),
            currency = net.ReadString()
        })
    else
        local error = net.ReadString()
        UnifiedGambling.Notify(error, "error", 4)
        hook.Run("Plinko.DropRejected", error)
    end
end)

net.Receive("Plinko.BallLanded", function()
    local success = net.ReadBool()
    if success then
        local winnings = net.ReadDouble()
        local multiplier = net.ReadFloat()
        local won = net.ReadBool()
        hook.Run("Plinko.WinningsReceived", {
            winnings = winnings,
            multiplier = multiplier,
            won = won
        })
    end
end)

net.Receive("Plinko.SocialBall", function()
    local ply = net.ReadEntity()
    local slot = net.ReadUInt(5)
    local rows = net.ReadUInt(5)
    if not IsValid(ply) then return end
    hook.Run("Plinko.SocialBallDropped", ply, slot, rows)
end)

net.Receive("Plinko.MassDropped", function()
    local success = net.ReadBool()
    if success then
        local massId = net.ReadUInt(32)
        local betAmount = net.ReadUInt(32)
        local rows = net.ReadUInt(5)
        local count = net.ReadUInt(8)
        local results = {}
        for i = 1, count do
            local slot = net.ReadUInt(5)
            local multiplier = net.ReadFloat()
            local winnings = net.ReadDouble()
            results[i] = {
                slot = slot,
                multiplier = multiplier,
                winnings = winnings,
                won = winnings > betAmount,
                path = ReadPath(rows)
            }
        end
        hook.Run("Plinko.MassDropped", {
            massId = massId,
            betAmount = betAmount,
            rows = rows,
            results = results
        })
    else
        local error = net.ReadString()
        UnifiedGambling.Notify(error, "error", 4)
        hook.Run("Plinko.MassDropRejected", error)
    end
end)

net.Receive("Plinko.SocialMassDrop", function()
    local ply = net.ReadEntity()
    local rows = net.ReadUInt(5)
    local count = net.ReadUInt(8)
    local slots = {}
    for i = 1, count do
        slots[i] = net.ReadUInt(5)
    end
    if not IsValid(ply) then return end
    hook.Run("Plinko.SocialMassDropped", ply, slots, rows)
end)

local function Menu()
    if UnifiedGambling and UnifiedGambling.OpenMenu then
        UnifiedGambling.OpenMenu("plinko")
        return
    end

    if IsValid(Plinko.Frame) then return end

    local frame = vgui.Create("Plinko.Frame")
    local width = math.min(ScrW() * 0.85, 1500)
    local height = math.min(ScrH() * 0.85, 850)
    frame:SetSize(width, height)
    frame:Center()
    frame:MakePopup()
    frame:SetTitle(Plinko.Config.MenuTitle)
end

net.Receive("Plinko.Menu", Menu)

concommand.Add("xenin_plinko", function()
    Menu()
end)

