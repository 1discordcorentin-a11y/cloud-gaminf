-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/police/cl_gov_glow.lua
local govColor = Color(30, 100, 255)
local cpCache = {}
local govPlayers = {}
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local maxDistSqr = 1500 * 1500

net.Receive("GovGlow", function()
    local full = net.ReadBool()
    if full then
        local count = net.ReadUInt(8)
        table.Empty(cpCache)
        for i = 1, count do
            cpCache[i] = Entity(net.ReadUInt(8))
        end
    else
        local ply = Entity(net.ReadUInt(8))
        local added = net.ReadBool()
        if added then
            cpCache[#cpCache + 1] = ply
        else
            for i, cp in ipairs(cpCache) do
                if cp == ply then
                    table.remove(cpCache, i)
                    break
                end
            end
        end
    end
end)

hook.Add("InitPostEntity", "GovernmentBlueGlow", function()
    net.Start("GovGlow")
    net.SendToServer()
end)

local drawnAt = setmetatable({}, { __mode = "k" })
local FrameNumber = FrameNumber

hook.Add("PostPlayerDraw", "GovernmentBlueGlow.Seen", function(ply)
    drawnAt[ply] = FrameNumber()
end)

hook.Add("PreDrawHalos", "GovernmentBlueGlow", function()
    if cpCache[1] == nil then return end
    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    local lpPos = EntGetPos(lp)
    local frame = FrameNumber()
    local count = 0
    for _, ply in ipairs(cpCache) do
        if drawnAt[ply] == frame and IsValid(ply) and ply:Alive() and VecDistToSqr(lpPos, EntGetPos(ply)) < maxDistSqr and ply:GetColor().a == 255 then
            count = count + 1
            govPlayers[count] = ply
        end
    end
    for i = count + 1, #govPlayers do
        govPlayers[i] = nil
    end
    if count > 0 then
        halo.Add(govPlayers, govColor, 2, 2, 1, true, false)
    end
end)

if IsValid(LocalPlayer()) then
    net.Start("GovGlow")
    net.SendToServer()
end

