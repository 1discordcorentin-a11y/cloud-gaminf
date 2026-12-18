-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sv/zpiz_player.lua
if CLIENT then return end
zpiz = zpiz or {}
zpiz.f = zpiz.f or {}

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

zpiz_NW_TIMEOUT = 0.25
function zpiz.f.NW_Player_Timeout(ply)
    local Timeout = false

    if ply.zpiz_NWTimeout and ply.zpiz_NWTimeout > CurTime() then
        Timeout = true
    end

    ply.zpiz_NWTimeout = CurTime() + zpiz_NW_TIMEOUT

    return Timeout
end

if zpiz_PlayerList == nil then
    zpiz_PlayerList = {}
end

function zpiz.f.Add_Player(ply)
    zpiz_PlayerList[ply:SteamID()] = ply
end

MutinyNet.Receive("zpiz_Player_Initialize", {}, function(ply)
    if ply.zpiz_HasInitialized then
        return
    else
        ply.zpiz_HasInitialized = true
    end

    if zpiz.f.NW_Player_Timeout(ply) then return end

    if IsValid(ply) then
        zpiz.f.Add_Player(ply)
    end
end, { rate = 1, burst = 5 })

gameevent.Listen("player_disconnect")
hook.Add("player_disconnect", "zpiz_player_disconnect", function(data)
    local steamid = data.networkid

    zpiz_PlayerList[steamid] = nil
end)

timer.Create("zpiz_PlayerMove", 0.5, 0, function()
    local players = player.GetAll()
    for i = 1, #players do
        local ply = players[i]
        local dough = ply._zpiz_dough
        local fridge = ply._zpiz_fridge
        local hasDough = IsValid(dough)
        local hasFridge = IsValid(fridge)
        if hasDough or hasFridge then
            local pos = ply:GetPos()
            if hasDough and zpiz.f.InDistance(pos, dough:GetPos(), 100) == false then
                zpiz.f.Pizza_ForceCloseUI(dough, ply)
            end
            if hasFridge and zpiz.f.InDistance(pos, fridge:GetPos(), 100) == false then
                zpiz.f.Fridge_ForceCloseUI(ply)
            end
        end
    end
end)

hook.Add("PostPlayerDeath", "zpiz_PostPlayerDeath", function(ply, text)
    if (IsValid(ply._zpiz_dough)) then
        zpiz.f.Pizza_ForceCloseUI(ply._zpiz_dough,ply)
    end
    if (IsValid(ply._zpiz_fridge)) then
        zpiz.f.Fridge_ForceCloseUI(ply)
    end
end)

hook.Add("PlayerSilentDeath", "zpiz_PlayerSilentDeath", function(ply, text)
    if (IsValid(ply._zpiz_dough)) then
        zpiz.f.Pizza_ForceCloseUI(ply._zpiz_dough,ply)
    end
    if (IsValid(ply._zpiz_fridge)) then
        zpiz.f.Fridge_ForceCloseUI(ply)
    end
end)

hook.Add("PlayerDeath", "zpiz_PlayerDeath", function(victim, inflictor, attacker)
    if (IsValid(victim._zpiz_dough)) then
        zpiz.f.Pizza_ForceCloseUI(victim._zpiz_dough,victim)
    end
    if (IsValid(victim._zpiz_fridge)) then
        zpiz.f.Fridge_ForceCloseUI(victim)
    end
end)

hook.Add("PlayerDisconnected", "zpiz_OnDisconnnect", function(ply)
    if (IsValid(ply._zpiz_dough)) then
        zpiz.f.Pizza_ForceCloseUI(ply._zpiz_dough,ply)
    end
    if (IsValid(ply._zpiz_fridge)) then
        zpiz.f.Fridge_ForceCloseUI(ply)
    end
end)

