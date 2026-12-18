-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/util/sh_animation.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs
local math = math

zpn = zpn or {}
zpn.Animation = zpn.Animation or {}

if SERVER then
    util.AddNetworkString("zpn_anim_net")
    function zpn.Animation.Play(ent, anim, speed,force,loop)

        zclib.Animation.Play(ent,anim, speed)

        net.Start("zpn_anim_net")
        net.WriteUInt(ent:LookupSequence(anim),16)
        net.WriteUInt(math.Clamp(math.Round((speed or 1) * 4),1,63),6)
        net.WriteEntity(ent)
		net.WriteBool(force == true)
		net.WriteBool(loop == true)
        net.Broadcast()
    end
end

if CLIENT then
    net.Receive("zpn_anim_net", function(len, ply)

        local anim = net.ReadUInt(16)
        local speed = net.ReadUInt(6) / 4
        local ent = net.ReadEntity()
		local force = net.ReadBool()
		local loop = net.ReadBool()

        if not IsValid(ent) then return end
        if anim == nil then return end
        if speed == nil then return end

        local loopid = "zpn_anim_loop_" .. ent:EntIndex()
        zclib.Timer.Remove(loopid)

        if loop then
            local dur = ent:SequenceDuration(anim)
            if dur and dur > 0 then
                local interval = math.max(0.1, dur / math.max(speed,1))
                zclib.Timer.Create(loopid, interval, 0, function()
                    if not IsValid(ent) then
                        zclib.Timer.Remove(loopid)
                        return
                    end
                    zclib.Animation.Play(ent,ent:GetSequenceName(anim), speed)
                end)
            end
        end

        local index = ent:GetSequence()
        if not force and index == anim then
            return
        end

        zclib.Animation.Play(ent,ent:GetSequenceName(anim), speed)
    end)
end

