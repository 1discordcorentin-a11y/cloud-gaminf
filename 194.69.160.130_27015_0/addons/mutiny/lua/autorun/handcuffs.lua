-- oink.industries
-- lua source: addons/mutiny/lua/autorun/handcuffs.lua
-- Copyright (c) 2015 Nathan Healy

AddCSLuaFile()

local ProtectedJobs = {
	"TEAM_ADMIN", "TEAM_MOD", "TEAM_MODERATOR",
}

local function IsStaffFrozen( ply )
	return ply:sam_get_nwvar( "frozen", false ) == true or ply:GetNWBool( "MGM_Frozen", false )
end

local function GetTrace( ply )
	local tr = util.TraceLine( {start=ply:EyePos(), endpos=ply:EyePos()+(ply:GetAimVector()*100), filter=ply} )
	if IsValid(tr.Entity) and tr.Entity:IsPlayer() then
		local cuffed,wep = tr.Entity:IsHandcuffed()
		if cuffed then return tr,wep end
	end
end

local PLAYER = FindMetaTable( "Player" )
function PLAYER:IsHandcuffed()
	local wep = self:GetWeapon( "weapon_handcuffed" )
	if IsValid(wep) and wep.IsHandcuffs then
		return true,wep
	end

	return false
end

hook.Add( "SetupMove", "Cuffs Move Penalty", function(ply, mv, cmd)
	if not ply:HasWeapon("weapon_handcuffed") then return end
	local cuffed, cuffs = ply:IsHandcuffed()
	if not (cuffed and IsValid(cuffs)) then return end

	mv:SetMaxClientSpeed( mv:GetMaxClientSpeed()*0.6 )

	if cuffs:GetRopeLength()<=0 then return end
	if not IsValid(cuffs:GetKidnapper()) then return end
	if IsStaffFrozen( ply ) then return end

	local kidnapper = cuffs:GetKidnapper()
	if kidnapper==ply then return end

	local TargetPoint = (kidnapper:IsPlayer() and kidnapper:GetShootPos()) or kidnapper:GetPos()
	local MoveDir = (TargetPoint - ply:GetPos()):GetNormal()
	local ShootPos = ply:GetShootPos() + (Vector(0,0, (ply:Crouching() and 0)))
	local Distance = cuffs:GetRopeLength()

	local distFromTarget = ShootPos:Distance( TargetPoint )
	if distFromTarget<=(Distance+5) then return end
	if ply:InVehicle() then
		if SERVER and (distFromTarget>(Distance*3)) then
			ply:ExitVehicle()
		end

		return
	end

	local TargetPos = TargetPoint - (MoveDir*Distance)

	local xDif = math.abs(ShootPos[1] - TargetPos[1])
	local yDif = math.abs(ShootPos[2] - TargetPos[2])
	local zDif = math.abs(ShootPos[3] - TargetPos[3])

	local speedMult = 3+ ( (xDif + yDif)*0.5)^1.01
	local vertMult = math.max((math.Max(300-(xDif + yDif), -10)*0.08)^1.01  + (zDif/2),0)

	if kidnapper:GetGroundEntity()==ply then vertMult = -vertMult end

	local TargetVel = (TargetPos - ShootPos):GetNormal() * 10
	TargetVel[1] = TargetVel[1]*speedMult
	TargetVel[2] = TargetVel[2]*speedMult
	TargetVel[3] = TargetVel[3]*vertMult
	local dir = mv:GetVelocity()

	local clamp = 50
	local vclamp = 20
	local accel = 200
	local vaccel = 30*(vertMult/50)

	dir[1] = (dir[1]>TargetVel[1]-clamp or dir[1]<TargetVel[1]+clamp) and math.Approach(dir[1], TargetVel[1], accel) or dir[1]
	dir[2] = (dir[2]>TargetVel[2]-clamp or dir[2]<TargetVel[2]+clamp) and math.Approach(dir[2], TargetVel[2], accel) or dir[2]

	if ShootPos[3]<TargetPos[3] then
		dir[3] = (dir[3]>TargetVel[3]-vclamp or dir[3]<TargetVel[3]+vclamp) and math.Approach(dir[3], TargetVel[3], vaccel) or dir[3]

		if vertMult>0 then
			if not ply:OnGround() then return end

			local tr = util.TraceLine( {start = ply:GetPos(), endpos = ply:GetPos()+Vector(0,0,20), filter = ply} )
			if tr.Hit then return end

			ply:SetPos(ply:GetPos()+Vector(0,0,5) )
		end
	end

	mv:SetVelocity( dir )

	if SERVER and mv:GetVelocity():Length()>=(mv:GetMaxClientSpeed()*10) and ply:IsOnGround() and CurTime()>(ply.Cuff_NextDragDamage or 0) then
		ply:SetHealth( ply:Health()-1 )
		if ply:Health()<=0 then ply:Kill() end

		ply.Cuff_NextDragDamage = CurTime()+0.1
	end

end)

hook.Add( "CanPlayerEnterVehicle", "Cuffs PreventVehicle", function( ply )

end)

hook.Add( "CuffsCanHandcuff", "Cuff ProtectAdmin", function( ply, target )
	if IsValid(target) and target:IsPlayer() and ProtectedJobs then
		for i=1,#ProtectedJobs do
			if ProtectedJobs[i] and _G[ ProtectedJobs[i] ] and target:Team()==_G[ ProtectedJobs[i] ] then return false end
		end
	end
end)

if CLIENT then
	local CuffsTable = {}
	local function UpdateCuffsTable()
		CuffsTable = ents.FindByClass( "weapon_handcuffed" )
	end

	local Col = {
		Text = Color(255,255,255), TextShadow=Color(0,0,0), Rope = Color(255,255,255),

		BoxOutline = Color(0,0,0), BoxBackground = Color(255,255,255,20), BoxLeft = Color(255,0,0), BoxRight = Color(0,255,0),
	}
	local matGrad = Material( "gui/gradient" )
	local NextCuffsTableUpdate = 0
	local cachedTrace = {}
	local cachedCuffTr = nil
	local cachedCuff = nil
	local nextTraceTime = 0
	hook.Add( "HUDPaint", "Cuffs CuffedInteractPrompt", function()
		local ply = LocalPlayer()
		if not IsValid(ply) or ply:IsHandcuffed() then return end

		local ss = ScrH() / 1080
		local w,h = (ScrW()/2), (ScrH()/2)
		local TextPos = h-40 * ss

		local now = CurTime()
		local tr
		if now > nextTraceTime then
			nextTraceTime = now + 0.1
			tr = util.TraceLine( {start=ply:EyePos(), endpos=ply:EyePos()+(ply:GetAimVector()*100), filter=ply} )
			cachedTrace = tr
			cachedCuffTr = nil
			cachedCuff = nil
			if IsValid(tr.Entity) and tr.Entity:IsPlayer() then
				local cuffed,wep = tr.Entity:IsHandcuffed()
				if cuffed then
					cachedCuffTr = tr
					cachedCuff = wep
				end
			end
		else
			tr = cachedTrace
		end
		if tr.Hit then
			if CurTime()>NextCuffsTableUpdate then
				UpdateCuffsTable()
				NextCuffsTableUpdate = CurTime()+5
			end

			for _,v in pairs(CuffsTable) do
				if IsValid(v) and v:GetKidnapper()==ply and v:GetRopeLength()>0 then
					local str = string.format( "%s + %s to %s",
						(input.LookupBinding("+use") or "[use]"):upper(),
						(input.LookupBinding("+attack") or "[Primary Fire]"):upper(),
						(IsValid(tr.Entity) and tr.Entity:IsPlayer()) and "hand over captive" or "tie captive"
					)
					draw.SimpleText( str, "HandcuffsText", w+1 * ss, TextPos+1 * ss, Col.TextShadow, TEXT_ALIGN_CENTER )
					draw.SimpleText( str, "HandcuffsText", w, TextPos, Col.Text, TEXT_ALIGN_CENTER )
					TextPos = TextPos-30 * ss

					break
				end
			end
		end

		local cuff = cachedCuff
		if not (cachedCuffTr and IsValid(cuff)) then
			return
		end

		surface.SetDrawColor( Col.BoxOutline )
		surface.DrawOutlinedRect( w-101 * ss, TextPos-1 * ss, 202 * ss, 22 * ss )
		surface.SetDrawColor( Col.BoxBackground )
		surface.DrawRect( w-100 * ss, TextPos, 200 * ss, 20 * ss )

		render.SetScissorRect( w-100 * ss, TextPos, (w-100 * ss)+((cuff:GetCuffBroken()/100)*200 * ss), TextPos+20 * ss, true )
			surface.SetDrawColor( Col.BoxRight )
			surface.DrawRect( w-100 * ss,TextPos, 200 * ss,20 * ss )

			surface.SetMaterial( matGrad )
			surface.SetDrawColor( Col.BoxLeft )
			surface.DrawTexturedRect( w-100 * ss,TextPos, 200 * ss,20 * ss )
		render.SetScissorRect( 0,0,0,0, false )
		TextPos = TextPos-25 * ss

		if IsValid(cuff:GetFriendBreaking()) then
			if cuff:GetFriendBreaking()==ply then
				draw.SimpleText( "Releasing player...", "HandcuffsText", w+1 * ss, TextPos+1 * ss, Col.TextShadow, TEXT_ALIGN_CENTER )
				draw.SimpleText( "Releasing player...", "HandcuffsText", w, TextPos, Col.Text, TEXT_ALIGN_CENTER )
				TextPos = TextPos-20 * ss
			end
		else
			local str = string.format( "%s to release", (input.LookupBinding("+use") or "[USE]"):upper() )
			draw.SimpleText( str, "HandcuffsText", w+1 * ss, TextPos+1 * ss, Col.TextShadow, TEXT_ALIGN_CENTER )
			draw.SimpleText( str, "HandcuffsText", w, TextPos, Col.Text, TEXT_ALIGN_CENTER )
			TextPos = TextPos-20 * ss
		end

		if cuff:GetRopeLength()>0 then
			if IsValid(cuff:GetKidnapper()) then
				if cuff:GetKidnapper()==ply then
					local str = string.format( "%s to stop dragging", (input.LookupBinding("+reload") or "[Reload]"):upper() )
					draw.SimpleText( str, "HandcuffsText", w+1 * ss, TextPos+1 * ss, Col.TextShadow, TEXT_ALIGN_CENTER )
					draw.SimpleText( str, "HandcuffsText", w, TextPos, Col.Text, TEXT_ALIGN_CENTER )
					TextPos = TextPos-20 * ss
				end
			else
				local str = string.format( "%s to drag player", (input.LookupBinding("+reload") or "[Reload]"):upper() )
				draw.SimpleText( str, "HandcuffsText", w+1 * ss, TextPos+1 * ss, Col.TextShadow, TEXT_ALIGN_CENTER )
				draw.SimpleText( str, "HandcuffsText", w, TextPos, Col.Text, TEXT_ALIGN_CENTER )
				TextPos = TextPos-20 * ss
			end
		end
	end)

	hook.Add("PlayerBindPress", "Cuffs CuffedInteract", function(ply, bind, pressed)
		if ply ~= LocalPlayer() then return end

		if bind:lower() == "+attack" and pressed then
			if ply:KeyDown(IN_USE) then
				local isDragging = false
				for _, c in pairs(ents.FindByClass("weapon_handcuffed")) do
					if c.GetRopeLength and c.GetKidnapper and c:GetRopeLength() > 0 and c:GetKidnapper() == ply then
						isDragging = true
						break
					end
				end
				if isDragging then
					net.Start("Cuffs_TiePlayers")
					net.SendToServer()
					return true
				end
			end
		end
		if bind:lower() == "+reload" and pressed then
			local tr, cuffs = GetTrace(ply)
			if tr and cuffs:GetRopeLength() > 0 then
				net.Start("Cuffs_DragPlayer")
				net.WriteEntity(tr.Entity)
				net.WriteBit(LocalPlayer() ~= cuffs:GetKidnapper())
				net.SendToServer()
				return true
			end
		elseif bind:lower() == "+use" and pressed then
			local tr, cuffs = GetTrace(ply)
			if tr then
				net.Start("Cuffs_FreePlayer")
				net.WriteEntity(tr.Entity)
				net.SendToServer()
				return true
			else
				local tr = util.TraceLine({ start = ply:EyePos(), endpos = ply:EyePos() + (ply:GetAimVector() * 100), filter = ply })
				if IsValid(tr.Entity) and tr.Entity:GetNWBool("Cuffs_TieHook") then
					net.Start("Cuffs_UntiePlayers")
					net.SendToServer()
				end
			end
		end
	end)

	local DragBone = "ValveBiped.Bip01_R_Hand"
	local LeashBone = "ValveBiped.Bip01_Neck1"
	local LeashAltBone = "Neck"
	local LeashHolder = "ValveBiped.Bip01_R_Hand"
	local DefaultRope = Material("cable/rope")

end

-- Copyright (c) 2015 Nathan Healy

if CLIENT then return end

util.AddNetworkString( "Cuffs_FreePlayer" )
util.AddNetworkString( "Cuffs_DragPlayer" )

util.AddNetworkString( "Cuffs_TiePlayers" )
util.AddNetworkString( "Cuffs_UntiePlayers" )

local function GetTrace( ply )
	local tr = util.TraceLine( {start=ply:EyePos(), endpos=ply:EyePos()+(ply:GetAimVector()*100), filter=ply} )
	if IsValid(tr.Entity) and tr.Entity:IsPlayer() then
		local cuffed,wep = tr.Entity:IsHandcuffed()
		if cuffed then return tr,wep end
	end
end

CreateConVar( "cuffs_restrictsuicide", 1, {FCVAR_ARCHIVE,FCVAR_SERVER_CAN_EXECUTE} )
CreateConVar( "cuffs_restrictteams", 1, {FCVAR_ARCHIVE,FCVAR_SERVER_CAN_EXECUTE} )
CreateConVar( "cuffs_restrictwarrant", 1, {FCVAR_ARCHIVE,FCVAR_SERVER_CAN_EXECUTE,FCVAR_REPLICATED} )
CreateConVar( "cuffs_autoarrest", 0, {FCVAR_ARCHIVE,FCVAR_SERVER_CAN_EXECUTE} )
CreateConVar( "cuffs_restrictarrest", 1, {FCVAR_ARCHIVE,FCVAR_SERVER_CAN_EXECUTE} )

local cv_restrictarrest = GetConVar( "cuffs_restrictarrest" )
local cv_restrictteams = GetConVar( "cuffs_restrictteams" )
local cv_restrictwarrant = GetConVar( "cuffs_restrictwarrant" )

hook.Add( "CanPlayerSuicide", "Cuffs RestrictSuicide", function( ply )
	if ply:IsHandcuffed() and cv_restrictarrest:GetBool() then return false end
end)
hook.Add( "PlayerCanJoinTeam", "Cuffs RestrictTeam", function( ply )
	if ply:IsHandcuffed() and cv_restrictteams:GetBool() then return false end
end)

hook.Add( "canRequestWarrant", "Cuffs PreventWarrant", function( crim, cop, reason ) if cv_restrictwarrant:GetBool() and cop:IsHandcuffed() then return false,"You can issue warrants when cuffed!" end end)
hook.Add( "canWanted", "Cuffs PreventWarrant", function( crim, cop, reason ) if cv_restrictwarrant:GetBool() and cop:IsHandcuffed() then return false,"You can issue warrants when cuffed!" end end)

hook.Add( "canArrest", "Cuffs RestrictArrest", function( cop, crim )
	if IsValid(crim) and cv_restrictarrest:GetBool() and not crim:IsHandcuffed() then return false,"You must handcuff a suspect to arrest them!" end
end)
hook.Add( "playerCanChangeTeam", "Cuffs RestrictTeam", function( ply, tm, force )
	if ply:IsHandcuffed() and cv_restrictteams:GetBool() and not force then return false,"You can't change jobs when cuffed!" end
end)
hook.Add( "CanChangeRPName", "Cuffs RestrictName", function( ply )
	if ply:IsHandcuffed() then return false,"You can't change your name when cuffed!" end
end)

hook.Add( "CuffsCanHandcuff", "Cuffs ProtectFrozen", function( ply, target )
	if not ( IsValid(target) and target:IsPlayer() and IsStaffFrozen( target ) ) then return end

	if IsValid(ply) and ply:IsPlayer() and CurTime() > (ply.Cuffs_NextFrozenNotify or 0) then
		ply.Cuffs_NextFrozenNotify = CurTime() + 3
		DarkRP.notify( ply, 1, 4, "You can't restrain a frozen player." )
	end

	return false
end)

local F = MutinyNet.Field

MutinyNet.Receive( "Cuffs_FreePlayer", { F.Player( false ) }, function( ply, target )
	if ply:IsHandcuffed() then return end

	local cuffed, cuffs = target:IsHandcuffed()
	if not (cuffed and IsValid(cuffs)) then return end
	if IsValid(cuffs:GetFriendBreaking()) then return end

	local tr = GetTrace(ply)
	if not (tr and tr.Entity==target) then return end

	cuffs:SetFriendBreaking( ply )
end, { alive = true, rate = 35, burst = 150 })
MutinyNet.Receive( "Cuffs_DragPlayer", { F.Player( false ), F.Bool() }, function( ply, target, shouldDrag )
	if ply:IsHandcuffed() then return end

	local cuffed, cuffs = target:IsHandcuffed()
	if not (cuffed and IsValid(cuffs) and cuffs:GetRopeLength()>0) then return end

	local tr = GetTrace(ply)
	if not (tr and tr.Entity==target) then return end

	if shouldDrag then
		if not (IsValid(cuffs:GetKidnapper())) then
			cuffs:SetKidnapper( ply )
			hook.Call( "OnHandcuffStartDragging", GAMEMODE, ply, target, cuffs )
		end
	else
		if ply==cuffs:GetKidnapper() then
			cuffs:SetKidnapper( nil )
			hook.Call( "OnHandcuffStopDragging", GAMEMODE, ply, target, cuffs )
		end
	end
end, { rate = 5, burst = 15 })

local HookModel = Model("models/props_c17/TrapPropeller_Lever.mdl")
MutinyNet.Receive( "Cuffs_TiePlayers", {}, function( ply )
	if ply:IsHandcuffed() then return end

	local DraggedCuffs = {}
	for _,c in pairs(ents.FindByClass("weapon_handcuffed")) do
		if c:GetRopeLength()>0 and c:GetKidnapper()==ply then
			table.insert( DraggedCuffs, c )
		end
	end
	if #DraggedCuffs<=0 then return end

	local tr = util.TraceLine( {start=ply:EyePos(), endpos=ply:EyePos()+(ply:GetAimVector()*100), filter=ply} )
	if not tr.Hit then return end

	if IsValid(tr.Entity) then
		if tr.Entity:IsPlayer() then
			for i=1,#DraggedCuffs do
				if DraggedCuffs[i].Owner==tr.Entity then
					DraggedCuffs[i]:SetKidnapper(nil)
					hook.Call( "OnHandcuffStopDragging", GAMEMODE, ply, DraggedCuffs[i].Owner, DraggedCuffs[i] )
				else
					DraggedCuffs[i]:SetKidnapper(tr.Entity)
					hook.Call( "OnHandcuffStopDragging", GAMEMODE, ply, DraggedCuffs[i].Owner, DraggedCuffs[i] )
					hook.Call( "OnHandcuffStartDragging", GAMEMODE, tr.Entity, DraggedCuffs[i].Owner, DraggedCuffs[i] )
				end
			end
			return
		elseif tr.Entity.IsHandcuffHook and tr.Entity.TiedHandcuffs then
			for i=1,#DraggedCuffs do
				DraggedCuffs[i]:SetKidnapper(tr.Entity)
				table.insert( tr.Entity.TiedHandcuffs, DraggedCuffs[i] )
				hook.Call( "OnHandcuffStopDragging", GAMEMODE, ply, DraggedCuffs[i].Owner, DraggedCuffs[i] )
				hook.Call( "OnHandcuffTied", GAMEMODE, ply, DraggedCuffs[i].Owner, DraggedCuffs[i], tr.Entity )
			end
			return
		end
	end

	local hk = ents.Create("prop_physics")
	hk:SetPos( tr.HitPos + tr.HitNormal )
	local ang = tr.HitNormal:Angle()
	ang:RotateAroundAxis( ang:Up(), -90 )
	hk:SetAngles( ang )
	hk:SetModel( HookModel )
	hk:Spawn()

	if IsValid(tr.Entity) then
		hk:SetParent( tr.Entity )
		hk:SetMoveType( MOVETYPE_VPHYSICS )
	else
		hk:SetMoveType( MOVETYPE_NONE )
	end
	hk:SetCollisionGroup( COLLISION_GROUP_WEAPON )

	hk:SetNWBool("Cuffs_TieHook", true)
	hk.IsHandcuffHook = true
	hk.TiedHandcuffs = {}

	for i=1,#DraggedCuffs do
		DraggedCuffs[i]:SetKidnapper( hk )
		table.insert( hk.TiedHandcuffs, DraggedCuffs[i] )
		hook.Call( "OnHandcuffStopDragging", GAMEMODE, ply, DraggedCuffs[i].Owner, DraggedCuffs[i] )
		hook.Call( "OnHandcuffTied", GAMEMODE, ply, DraggedCuffs[i].Owner, DraggedCuffs[i], hk )
	end
end, { rate = 2, burst = 5 })

local function DoUntie( ply, ent )
	for i=1,#ent.TiedHandcuffs do
		if not IsValid(ent.TiedHandcuffs[i]) then continue end

		ent.TiedHandcuffs[i]:SetKidnapper( ply )
		hook.Call( "OnHandcuffUnTied", GAMEMODE, ply, ent.TiedHandcuffs[i].Owner, ent.TiedHandcuffs[i], ent )
		hook.Call( "OnHandcuffStartDragging", GAMEMODE, ply, ent.TiedHandcuffs[i].Owner, ent.TiedHandcuffs[i] )
	end

	ent:Remove()
end
MutinyNet.Receive( "Cuffs_UntiePlayers", {}, function( ply )
	if ply:IsHandcuffed() then return end

	local tr = util.TraceLine( {start=ply:EyePos(), endpos=ply:EyePos()+(ply:GetAimVector()*100), filter=ply} )
	if IsValid(tr.Entity) and tr.Entity.IsHandcuffHook and tr.Entity.TiedHandcuffs then
		DoUntie( ply, tr.Entity )
	end
end, { rate = 2, burst = 5 })
hook.Add( "AllowPlayerPickup", "Cuffs UntieHook", function(ply,ent)
	if IsValid(ent) and ent.IsHandcuffHook and ent.TiedHandcuffs then
		if (not IsValid(ply)) or ply:IsHandcuffed() then return end

		DoUntie( ply, ent )
		return false
	end
end)

hook.Add("OnHandcuffed", "DayZCuffs RemoveInventoryItem", function(ply, cuffedply, handcuffs)
	if engine.ActiveGamemode() == "dayz" then
		ply:TakeCharItem( handcuffs.CuffType )
	end
end)

hook.Add("OnHandcuffBreak", "DayZCuffs GiveInventoryItemIfFriend", function(cuffedply, handcuffs, friend)
	if engine.ActiveGamemode() == "dayz" then
		if IsValid(friend) and handcuffs.CuffType and handcuffs.CuffType~="" then
			friend:GiveItem(handcuffs.CuffType, 1)
		end
	end
end)

hook.Add( "CuffsCanHandcuff", "DayZCuffs SafezoneProtectCuffs", function( ply, target )
	if engine.ActiveGamemode() == "dayz" then
		if target.SafeZone or target.SafeZoneEdge or target.Loading or !target.Ready then
			return false
		end
	end
end)
hook.Add("PlayerDisconnected", "DayZCuffs DieHandcuffs", function(ply)
	if engine.ActiveGamemode() == "dayz" then
		if ply:IsHandcuffed() then ply:Kill() end
	end
end)

