-- oink.industries
-- lua source: addons/mutiny/lua/abt/feedback/sh_feedback.lua
ABT.Feedback = ABT.Feedback or {}
local F = ABT.Feedback
F.Version = "20261010.1"
F.Keys = {"cluster", "impact", "stun", "tracking", "ricochet", "barbed", "burrowing", "explosive", "cryo", "poisoned", "piercing", "homing"}
F.IDs = {}
for id, key in ipairs(F.Keys) do F.IDs[key] = id end
F.StatusOrder = {"burrowing", "stun", "tracking", "cryo", "poisoned", "barbed"}
F.Status = {
    burrowing = {label = "Charge", duration = 3},
    stun = {label = "Dazzled", duration = 3},
    tracking = {label = "Tracked", duration = 3},
    cryo = {label = "Chilled", duration = 3},
    poisoned = {label = "Poisoned", duration = 10},
    barbed = {label = "Bleeding", duration = 5}
}
F.Network = "ABT.CrystalFeedback"

function F.Colour(key)
    local cfg = ABT.Config.Types[key]
    return cfg and cfg.color or color_white
end

function F.NWKey(key, field)
    return "ABTFX." .. key .. "." .. field
end

if SERVER then
    AddCSLuaFile()
    AddCSLuaFile("abt/feedback/cl_feedback.lua")
    AddCSLuaFile("abt/feedback/cl_hud.lua")
    include("abt/feedback/sv_feedback.lua")
else
    include("abt/feedback/cl_feedback.lua")
    include("abt/feedback/cl_hud.lua")
end

