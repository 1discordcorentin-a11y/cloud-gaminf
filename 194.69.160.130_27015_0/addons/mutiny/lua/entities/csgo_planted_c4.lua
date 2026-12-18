-- oink.industries
-- lua source: addons/mutiny/lua/entities/csgo_planted_c4.lua
AddCSLuaFile()
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.Spawnable = false

MUTINY_BLAST_PIERCE = MUTINY_BLAST_PIERCE or 917253

function ENT:Draw()
self.Entity:DrawModel()
if self.IsDefused == 2 then
return
end
render.SetMaterial( Material( "sprites/redglow1" ) )
render.DrawSprite( self:GetPos() + Vector( 1, 1.2, 3.5 ), 32, 32, Color( 255, 255, 255, self.Entity:GetNWInt( "LightAlpha", 0 ) ) )
end

function ENT:Initialize()
if SERVER then
self.Entity:SetModel( "models/csgo/weapons/w_c4_planted.mdl" )
self.Entity:SetMoveType( MOVETYPE_VPHYSICS )
self.Entity:SetSolid( SOLID_VPHYSICS )
self.Entity:PhysicsInit( SOLID_VPHYSICS )
self.Entity:SetCollisionGroup( COLLISION_GROUP_WEAPON )
self.Entity:DrawShadow( true )
self.Entity:SetUseType(SIMPLE_USE)
self.Entity:EmitSound( "CSGO_c4.plant" )

if MutinyComp and MutinyComp.MatchActive and MutinyComp.State then
	self.IsMutinyCompBomb = true
	MutinyComp.State.bombPlanted = true
	MutinyComp.State.bombPlantTime = CurTime()
	MutinyComp.State.bombEntity = self

	timer.Remove("MutinyComp_RoundEnd")

	local owner = self:GetOwner()
	if IsValid(owner) then
		MutinyComp.RoundMVPData = MutinyComp.RoundMVPData or {}
		MutinyComp.RoundMVPData.planter = owner
		MutinyComp.RoundMVPData.planterSteamID = owner:SteamID64()
		if MutinyComp.AddPlayerMoney then
			MutinyComp.AddPlayerMoney(owner, MutinyComp.Config.MoneyPlantBomb, "Bomb Planted")
		end
	end

	net.Start("MutinyComp.BombPlanted")
	net.WriteVector(self:GetPos())
	net.WriteString(IsValid(owner) and owner:Nick() or "Unknown")
	net.Broadcast()

	if MutinyComp.GetTeamPlayers then
		for _, ply in ipairs(MutinyComp.GetTeamPlayers("attackers")) do
			if IsValid(ply) then ply:EmitSound("MutinyComp.BombPlanted") end
		end
		for _, ply in ipairs(MutinyComp.GetTeamPlayers("defenders")) do
			if IsValid(ply) then ply:EmitSound("MutinyComp.BombPlanted") end
		end
		for _, ply in ipairs(MutinyComp.GetTeamPlayers("spectators")) do
			if IsValid(ply) then ply:EmitSound("MutinyComp.BombPlanted") end
		end
	end

	if MutinyComp.UpdateUI then
		MutinyComp.UpdateUI(true)
	end
end
end

self.IsDefused = 0
self.IsDefusedTimer = CurTime()
self.LightAlpha = 0
self.BeepTimer = CurTime() + 3
self.FinalBeep = 0
self.FinalBeepTimer = CurTime()

local bombTimer = 35
if MutinyComp and MutinyComp.Config and MutinyComp.Config.BombTimer then
	bombTimer = MutinyComp.Config.BombTimer
end
self.ExplodeTimer = CurTime() + bombTimer

self.Entity:SetNWInt( "LightAlpha", 0 )
self.Defuser = null
end

function ENT:Use( activator )
if activator:IsPlayer() and self.IsDefused == 0 then
if MutinyComp and MutinyComp.MatchActive then
	if MutinyComp.GetPlayerTeam and MutinyComp.GetPlayerTeam(activator) ~= "defenders" then
		return
	end
end

if SERVER then
self.Entity:EmitSound( "CSGO_c4.DisarmStart" )
end
self.IsDefused = 1

local defuseTime = 10
if MutinyComp and MutinyComp.Config and MutinyComp.Config.DefuseTime then
	defuseTime = MutinyComp.Config.DefuseTime
end
self.IsDefusedTimer = CurTime() + defuseTime

self.Defuser = activator
end
end

function ENT:Think()
if self.IsDefused == 2 then
if SERVER and self.IsMutinyCompBomb and not self.MutinyCompDefuseHandled then
	self.MutinyCompDefuseHandled = true

	if MutinyComp.GetTeamPlayers then
		for _, ply in ipairs(MutinyComp.GetTeamPlayers("attackers")) do
			if IsValid(ply) then ply:EmitSound("MutinyComp.BombDefused") end
		end
		for _, ply in ipairs(MutinyComp.GetTeamPlayers("defenders")) do
			if IsValid(ply) then ply:EmitSound("MutinyComp.BombDefused") end
		end
		for _, ply in ipairs(MutinyComp.GetTeamPlayers("spectators")) do
			if IsValid(ply) then ply:EmitSound("MutinyComp.BombDefused") end
		end
	end

	if IsValid(self.Defuser) and MutinyComp then
		MutinyComp.RoundMVPData = MutinyComp.RoundMVPData or {}
		MutinyComp.RoundMVPData.defuser = self.Defuser
		MutinyComp.RoundMVPData.defuserSteamID = self.Defuser:SteamID64()
		if MutinyComp.AddPlayerMoney then
			MutinyComp.AddPlayerMoney(self.Defuser, MutinyComp.Config.MoneyDefuseBomb, "Bomb Defused")
		end
	end
	if MutinyComp and MutinyComp.EndRound then
		MutinyComp.EndRound("defenders", "Bomb defused!")
	end
end
return
end
if self.Defuser != null and self.Defuser:Health() > 0 and self.Defuser:KeyDown(IN_USE) then
if self.IsDefused == 1 and self.IsDefusedTimer <= CurTime() then
if SERVER then
self.Entity:EmitSound( "CSGO_c4.DisarmFinish" )
end
self.IsDefused = 2
self.FinalBeep = 2
self.ExplodeTimer = 0
self.BeepTimer = 0
self.LightAlpha = 0
return
end
else
self.IsDefused = 0
self.DefusedTimer = 0
self.Defuser = null
end
if self.BeepTimer <= CurTime() and self.ExplodeTimer > CurTime() + 2 then
if SERVER then
self.Entity:EmitSound( "CSGO_c4.PlantSound" )
end
self.BeepTimer = CurTime() + ( self.ExplodeTimer - CurTime() ) / 35
self.LightAlpha = 255
end
if self.FinalBeep == 0 and self.ExplodeTimer <= CurTime() + 2 then
self.FinalBeep = 1
self.FinalBeepTimer = CurTime()
end
if !( self.FinalBeep == 0 ) then
self.LightAlpha = 255
end
if self.FinalBeep == 1 and self.FinalBeepTimer <= CurTime() then
if SERVER then
self.Entity:EmitSound( "CSGO_c4.ExplodeTriggerTrip" )
end
self.FinalBeep = 2
self.FinalBeepTimer = CurTime() + 1
end
if self.FinalBeep == 2 and self.FinalBeepTimer <= CurTime() then
if SERVER then
self.Entity:EmitSound( "CSGO_c4.ExplodeWarning" )
end
self.FinalBeep = 3
end
if self.LightAlpha > 0 then
self.LightAlpha = self.LightAlpha - 10
end
if self.LightAlpha < 0 then
self.LightAlpha = 0
end
self.Entity:SetNWInt( "LightAlpha", self.LightAlpha )
if SERVER and self.ExplodeTimer <= CurTime() and self.ExplodeTimer > 0 then
if SERVER then
local explode = ents.Create( "info_particle_system" )
explode:SetKeyValue( "effect_name", "explosion_silo" )
explode:SetOwner( self.Owner )
explode:SetPos( self:GetPos() )
explode:Spawn()
explode:Activate()
explode:Fire( "start", "", 0 )
explode:Fire( "kill", "", 30 )
self.Entity:EmitSound( "CSGO_c4.explode" )
end

util.BlastDamage( self, self.Owner, self:GetPos(), 2000, 750 )
local blastPos = self:GetPos()
local blastAttacker = IsValid(self:GetOwner()) and self:GetOwner() or (IsValid(self.Owner) and self.Owner or self)
for _, target in pairs(ents.FindInSphere(blastPos, 450)) do
	if IsValid(target) and target:IsPlayer() and target:Alive() then
		local los = util.TraceLine({
			start = blastPos,
			endpos = target:WorldSpaceCenter(),
			mask = MASK_SOLID_BRUSHONLY
		})
		if not los.Hit then
			local dmg = DamageInfo()
			dmg:SetDamage((target:Health() + target:Armor()) * 5 + 100)
			dmg:SetDamageType(DMG_BLAST)
			dmg:SetAttacker(blastAttacker)
			dmg:SetInflictor(self)
			dmg:SetDamagePosition(blastPos)
			dmg:SetDamageCustom(MUTINY_BLAST_PIERCE)
			target:TakeDamageInfo(dmg)
		end
	end
end

if self.IsMutinyCompBomb and MutinyComp then
	if MutinyComp.GetTeamPlayers then
		for _, ply in ipairs(MutinyComp.GetTeamPlayers("attackers")) do
			if IsValid(ply) and MutinyComp.AddPlayerMoney then
				MutinyComp.AddPlayerMoney(ply, MutinyComp.Config.MoneyBombExploded, "Bomb Exploded")
			end
		end
	end
	timer.Simple(0.1, function()
		if MutinyComp.EndRound then
			MutinyComp.EndRound("attackers", "Bomb exploded!")
		end
	end)
end

self.Entity:Remove()
end
end
