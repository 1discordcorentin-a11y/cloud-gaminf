-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_suicidebomber.lua
AddCSLuaFile()

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local math_random = math.random

MUTINY_BLAST_PIERCE = MUTINY_BLAST_PIERCE or 917253

SWEP.PrintName	= "Suicide Bomber SWEP"

SWEP.Author		= "Hidden"
SWEP.Purpose	= "Blow up like a terrorist. It's as simple as that."

SWEP.Spawnable	= true
SWEP.UseHands	= true
SWEP.DrawAmmo	= false

SWEP.ViewModel	= "models/weapons/c_slam.mdl"
SWEP.WorldModel	= "models/suicide_bomber/vest.mdl"
SWEP.TraceLength = 500
SWEP.ViewModelFOV	= 52
SWEP.Slot			= 0
SWEP.SlotPos		= 5
SWEP.BounceWeaponIcon   = false

SWEP.Effect                =  "c4_explosion"
SWEP.EffectAir             =  "c4_explosion_air"

util.PrecacheModel( SWEP.ViewModel )

SWEP.Primary.ClipSize		= -1
SWEP.Primary.DefaultClip	= -1
SWEP.Primary.Automatic		= false
SWEP.Primary.Ammo			= "none"

SWEP.Secondary.ClipSize		= -1
SWEP.Secondary.DefaultClip	= -1
SWEP.Secondary.Automatic	= false
SWEP.Secondary.Ammo			= "none"

CreateConVar( "suicidebomber_damage", 750, FCVAR_NONE, "Determines how much damage the C4 Belt deals. Default is 750." )
CreateConVar( "suicidebomber_censor", 0, FCVAR_NONE, "Should the suicide bomber scream ALLAHU AKBAR before exploding?" )
CreateConVar( "suicidebomber_unfreeze", 0, FCVAR_NONE, "Should physics objects unfreeze during the explosion?" )
local BombDmgConVar = GetConVar( "suicidebomber_damage" )
local PreExplodeSound = GetConVar( "suicidebomber_censor" )
local Unfreeze = GetConVar( "suicidebomber_unfreeze" )

local Explosion = {
	"ambient/explosions/explode_1.wav" ,
	"ambient/explosions/explode_2.wav" ,
	"ambient/explosions/explode_3.wav" ,
	"ambient/explosions/explode_4.wav"
}
local Capacitors =	"capacitor1.mp3"

local Scream =	"allakbar1.mp3"

SWEP.DamageDistance = 1200
SWEP.LethalRadius = 400

function SWEP:Initialize()

	self:SetHoldType( "pistol" )
	self.CanPerformAttack = true
	timer.Simple(0.05,function()
		if not IsValid(self) then return end
		self:SendWeaponAnim(ACT_SLAM_DETONATOR_IDLE)
	end)

end

function SWEP:PreDrawViewModel( vm, wep, ply )

end

if CLIENT then
	SWEP.WepSelectIcon = surface.GetTextureID( "vgui/musel_swep" )
end

function SWEP:GetCapabilities()
	if self.Owner:IsNPC() then
	return CAP_WEAPON_MELEE_ATTACK1, CAP_INNATE_MELEE_ATTACK1, CAP_WEAPON_MELEE_ATTACK2, CAP_INNATE_MELEE_ATTACK2 end
end

function SWEP:PrimaryAttack( right )

if timer.Exists("SuicideBombTimer2"..self.Owner:SteamID64()) then
			self.Owner:PrintMessage(HUD_PRINTTALK, MutinyChat.Format("Weapons",  "Attack Stopped. This weapon is on cooldown. You have "..(math.Round((timer.TimeLeft("SuicideBombTimer2"..self.Owner:SteamID64()))/60)).." minutes left."))
		else
		timer.Create("SuicideBombTimer2"..self.Owner:SteamID64(), 1200, 1, function() end)

	if not self.CanPerformAttack then return false end
	self.CanPerformAttack = false
	self.Owner:SetAnimation( PLAYER_ATTACK1 )
	if ( IsValid( self.Owner ) && CLIENT && self.Owner:IsPlayer() ) then
	local vm = self.Owner:GetViewModel()
	end

	if PreExplodeSound:GetInt() == 0 then
		self:EmitSound( Scream )

	else
		self:EmitSound( Capacitors )

	end

	timer.Simple(1.1,function()
			if not IsValid(self) or not IsValid(self.Owner) then return end
			self:SendWeaponAnim(ACT_SLAM_DETONATOR_DETONATE)

			self:EmitSound( Explosion[math.floor(math.Rand(1,4))] )
			local pos = self.Owner:GetPos()
			local tracedata    = {}
				 tracedata.start    = pos
				 tracedata.endpos   = tracedata.start - Vector(0, 0, self.TraceLength)
				 tracedata.filter   = self.Entity

			 local trace = util.TraceLine(tracedata)

			 if trace.HitWorld then
				 ParticleEffect(self.Effect,pos,Angle(0,0,0),nil)
			 else
				 ParticleEffect(self.EffectAir,pos,Angle(0,0,0),nil)
			 end
		if CLIENT then

		elseif SERVER then
			util.BlastDamage(self, self.Owner, pos, self.DamageDistance, BombDmgConVar:GetInt())
			local blastAttacker = IsValid(self.Owner) and self.Owner or self
			for _, target in pairs(ents.FindInSphere(pos, self.LethalRadius)) do
				if IsValid(target) and target:IsPlayer() and target:Alive() then
					local los = util.TraceLine({
						start = pos,
						endpos = target:WorldSpaceCenter(),
						mask = MASK_SOLID_BRUSHONLY
					})
					if not los.Hit then
						local dmg = DamageInfo()
						dmg:SetDamage((target:Health() + target:Armor()) * 5 + 100)
						dmg:SetDamageType(DMG_BLAST)
						dmg:SetAttacker(blastAttacker)
						dmg:SetInflictor(self)
						dmg:SetDamagePosition(pos)
						dmg:SetDamageCustom(MUTINY_BLAST_PIERCE)
						target:TakeDamageInfo(dmg)
					end
				end
			end
			for k,v in pairs(ents.FindInSphere(self:GetPos(),1024)) do
				if v and v:IsValid() then
					if Unfreeze:GetInt() == 1 then
						if not type(v) == "prop_physics" then return false end
						constraint.RemoveConstraints( v, "Weld" )
						local phys = v:GetPhysicsObject()
						if phys and phys:IsValid() then
							phys:Wake()
							phys:EnableMotion(true)
							phys:ApplyForceCenter(-(self:GetPos()-phys:GetPos()) * (phys:GetMass()*(1024-phys:GetPos():Distance(self:GetPos())) ) )
						end
					end
				end
			end
		end
	end)
end
end
function SWEP:SecondaryAttack()

end
function SWEP:OnRemove()

	if ( IsValid( self.Owner ) && CLIENT && self.Owner:IsPlayer() ) then
		local vm = self.Owner:GetViewModel()
		if ( IsValid( vm ) ) then vm:SetMaterial( "" ) end
	end

end

function SWEP:Holster( wep )

	self:OnRemove()

	return true

end

function SWEP:Deploy()

	return true

end

function SWEP:Think()

end

