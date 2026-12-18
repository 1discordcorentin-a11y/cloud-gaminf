-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/util/sh_debug.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

zpn = zpn or {}

if SERVER then
	concommand.Add("zpn_candyadd", function(ply, cmd, args)
	    if zclib.Player.IsAdmin(ply) then
	        local amount = args[1]

	        if amount == nil then return end
	        amount = tonumber(amount)
	        if isnumber(amount) == false then return end
	        if amount <= 0 then return end
	        local tr = ply:GetEyeTrace()

	        if tr.Hit and IsValid(tr.Entity) and tr.Entity:IsPlayer() and tr.Entity:Alive() then
	            zpn.Candy.AddPoints(tr.Entity, amount)
	            zclib.Notify(ply, "Added " .. amount .. " Candypoints to " .. tr.Entity:Nick() .. "!", 0)
	            zclib.Notify(tr.Entity, "You received " .. amount .. " Candypoints!", 0)
	        end
	    end
	end)

	concommand.Add( "zpn_data_reset", function( ply, cmd, args )

	    if zclib.Player.IsAdmin(ply) then

	        zpn.Candy.SetPoints(ply, 0)
	        zpn.Score.SetPoints(ply, 0)

	        zpn.data.Save(ply)
	    end
	end )

	concommand.Add( "zpn_ghost_removeall", function( ply, cmd, args )

	    if zclib.Player.IsAdmin(ply) then

	        for k, v in pairs(zpn.Ghost.List) do
	            if IsValid(v) then
	                v:Remove()
	            end
	        end

	        zpn.Ghost.List = {}
	    end
	end )

	concommand.Add("zpn_debug_spawncandy", function(ply, cmd, args)
		if zclib.Player.IsAdmin(ply) then
			local tr = ply:GetEyeTrace()
			if tr.Hit and tr.HitPos then
				local ent = ents.Create("zpn_candy")
				ent:SetPos(tr.HitPos)
				ent:Spawn()
				ent:Activate()
			end
		end
	end)
end

