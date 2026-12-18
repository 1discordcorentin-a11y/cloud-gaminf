-- oink.industries
-- lua source: addons/mutiny/lua/weapons/zen_healing_m.lua
game.AddParticles( "particles/zen_magic_effects.pcf" )
game.AddParticles( "particles/zen_healing_effects.pcf" )
game.AddParticles( "particles/zen_health_gun.pcf" )
game.AddParticles( "particles/z_zombie_effects.pcf" )
game.AddParticles( "particles/z_regeneration_effects.pcf" )

PrecacheParticleSystem( "z_regeneration" )

PrecacheParticleSystem( "z_group_healer_zombie_radius" )
PrecacheParticleSystem( "z_group_healer_zombie_spinning_effects" )
PrecacheParticleSystem( "z_group_healer_zombie_buff" )
PrecacheParticleSystem( "z_entity_healing_effects" )

PrecacheParticleSystem( "z_h_shield" )
PrecacheParticleSystem( "z_shield_radius" )
PrecacheParticleSystem( "z_shield_heal" )
PrecacheParticleSystem( "z_shield_buff" )

PrecacheParticleSystem( "zen_life_steal" )
PrecacheParticleSystem( "zen_magic_missile_blast" )

PrecacheParticleSystem( "Zen_Ring_Buff" )

SWEP.PrintName              =       "Healing Magic"
SWEP.Author                 =       "Zenlenafelex [PSF]"
SWEP.Instructions           =       "( Primary Attack / Hold Down Primary Attack ) Zap an enemy dealing damage to them or zap an ally healing them a little. It will remove negative conditions from allys, Such as fire. [ Drains 2 Power ]\n\n( Secondary Attack ) Fire a bolt of regeneration at allys, Healing them over time. [ 25 Power ]\n\n( Reload ) Cast a healing circle healing allies and enemies with in the circle. [ 50 Power ]\n\n( Walk + Secondary Attack ) Zap an enemy and steal their life converting it into healing for yourself. If the enemy dies, You will be given regeneration."
SWEP.Category               =       "Other"
SWEP.Purpose                =       ""

SWEP.Spawnable              =       true
SWEP.AdminOnly              =       false

SWEP.Primary.ClipSize		=       100
SWEP.Primary.DefaultClip	=       100
SWEP.Primary.Automatic		=       false
SWEP.Primary.Ammo		    =       "none"

SWEP.Secondary.ClipSize		=       -1
SWEP.Secondary.DefaultClip	=       -1
SWEP.Secondary.Automatic	=       false
SWEP.Secondary.Ammo		    =       "none"

SWEP.Weight			        =       5
SWEP.AutoSwitchTo		    =       false
SWEP.AutoSwitchFrom		    =       false

SWEP.Slot			        =       4
SWEP.SlotPos			    =       3
SWEP.DrawAmmo			    =       true
SWEP.DrawCrosshair		    =       true

SWEP.ViewModel				=		"models/weapons/c_stunstick.mdl"
SWEP.WorldModel				=		""

SWEP.ViewModelFOV			=		8
SWEP.UseHands				=		true

if ( SERVER ) then

	CreateConVar( "z_gmod_spells_HealingMagic_recharge_speed" , "0.12" )

	CreateConVar( "z_gmod_spells_HealingMagic_devine_bolt_damage" , "4" )
	CreateConVar( "z_gmod_spells_HealingMagic_devine_bolt_heal" , "2" )

	CreateConVar( "z_gmod_spells_HealingMagic_radius_heal_amount" , "40" )
	CreateConVar( "z_gmod_spells_HealingMagic_radius_heal_regen_amount" , "3" )
	CreateConVar( "z_gmod_spells_HealingMagic_radius_heal_regen_speed" , "0.60" )
	CreateConVar( "z_gmod_spells_HealingMagic_radius_heal_range" , "225" )

	CreateConVar( "z_gmod_spells_HealingMagic_enemie_damage_min" , "8" )
	CreateConVar( "z_gmod_spells_HealingMagic_enemie_damage_max" , "16" )

	CreateConVar( "z_gmod_spells_HealingMagic_regen_bolt_duration" , "12" )
	CreateConVar( "z_gmod_spells_HealingMagic_regen_bolt_heal_amount" , "2" )
	CreateConVar( "z_gmod_spells_HealingMagic_regen_bolt_heal_speed" , "0.30" )

	CreateConVar( "z_gmod_spells_HealingMagic_life_steal_amount" , "20" )

	CreateConVar( "z_gmod_spells_HealingMagic_shield_range" , "225" )

	util.AddNetworkString( "ZEN_NET_H_MAGIC_BLAST" )
	util.AddNetworkString( "ZEN_NET_H_MAGIC_RADIUS" )
	util.AddNetworkString( "ZEN_NET_H_MAGIC_RADIUS_HEAL" )
	util.AddNetworkString( "Z_NET_REGEN_EFFECTS" )
	util.AddNetworkString( "Z_NET_REGEN_EFFECTS_STOP" )
	util.AddNetworkString( "Z_NET_CLEAR_SPELL_EFFECTS" )
	util.AddNetworkString( "Z_NET_MARK_INVUN" )
	util.AddNetworkString( "ZEN_NET_H_MAGIC_RADIUS_SHIELD" )

end

local function MakeInvun( ent )
	if ( CLIENT ) then return end
	if !IsValid( ent ) or !ent:IsNPC() and !ent:IsPlayer() then return end

	ent.IsHInvun			=	true

	local index				=	ent:EntIndex()

	timer.Create( "z_h_shield_delay" .. index , 10 , 0 , function()

		if IsValid( ent ) then

			ent.IsHInvun		=	false

		end

		timer.Remove( "z_h_shield_delay" .. index )
		timer.Remove( "z_h_shield_sound" .. index )

	end)

	timer.Create( "z_h_shield_sound" .. index , 1.50 , 0 , function()

		if IsValid( ent ) then

			ent:EmitSound( Sound( "npc/antlion/rumble1.wav" ) , 68 , 120 , 1 )

		else

			timer.Remove( "z_h_shield_sound" .. index )

		end

	end)

	net.Start( "Z_NET_MARK_INVUN" )
		net.WriteEntity( ent )
	net.Broadcast()

end

local function Z_CheckRange( start , endpos , dist )

	return start:DistToSqr( endpos ) < dist * dist

end

local function GiveRegenTo( ent )
	if !IsValid( ent ) then return end

	local index			=	ent:EntIndex()

	if timer.Exists( "z_h_regen_duration" .. index ) then

		timer.Adjust( "z_h_regen_duration" .. index , GetConVar( "z_gmod_spells_HealingMagic_regen_bolt_duration" ):GetFloat() )

		return
	end

	timer.Create( "z_h_regen_duration" .. index , GetConVar( "z_gmod_spells_HealingMagic_regen_bolt_duration" ):GetFloat() , 0 , function()

		timer.Remove( "z_h_regen_duration" .. index )
		timer.Remove( "z_h_regen_effect" .. index )

		net.Start( "Z_NET_REGEN_EFFECTS_STOP" )
			net.WriteEntity( ent )
		net.Broadcast()

	end)

	timer.Create( "z_h_regen_effect" .. index , GetConVar( "z_gmod_spells_HealingMagic_regen_bolt_heal_speed" ):GetFloat() , 0 , function()

		if IsValid( ent ) then

			if ent:IsPlayer() and ent:Alive() or ent:IsNPC() and ent:GetNPCState() != 7 then

				if ent:Health() < ent:GetMaxHealth() then

					ent:SetHealth( math.Clamp( ent:Health() + GetConVar( "z_gmod_spells_HealingMagic_regen_bolt_heal_amount" ):GetInt() , 0 , ent:GetMaxHealth() ) )

				end

			else

				timer.Remove( "z_h_regen_duration" .. index )
				timer.Remove( "z_h_regen_effect" .. index )

				net.Start( "Z_NET_REGEN_EFFECTS_STOP" )
					net.WriteEntity( ent )
				net.Broadcast()

			end

		else

			timer.Remove( "z_h_regen_duration" .. index )
			timer.Remove( "z_h_regen_effect" .. index )

		end

	end)

	net.Start( "Z_NET_REGEN_EFFECTS" )
		net.WriteEntity( ent )
	net.Broadcast()

end

local function RemoveSpellConditions( ent )
	if !IsValid( ent ) then return end
	if ( CLIENT ) and ent.IsHInvun == true then return end

	if ( SERVER ) then

		net.Start( "Z_NET_CLEAR_SPELL_EFFECTS" )
			net.WriteEntity( ent )
		net.Broadcast()

	end

	local index		=	ent:EntIndex()

	ent:StopParticles()

	if ( CLIENT ) then

		timer.Remove( "dark_blast_cover_client_" .. index )
		timer.Remove( "dark_blast_cover_client_delay_" .. index )

		if ent.IsRegenerating == true then

			ParticleEffectAttach( "z_regeneration" , 1 , ent , 0 )

		end

	end

	if ( SERVER ) then

		timer.Remove( "zen_dark_blast_damage_" .. index )
		timer.Remove( "zen_dark_blast_duration_" .. index )

		ent:Extinguish()

	end

end

local function BlockEnemy( ent )
	if !IsValid( ent ) then return end

	if ent:IsNPC() then

		if IsValid( ent:GetActiveWeapon() ) then

			ent:GetActiveWeapon():Remove()

		end

	elseif ent:IsPlayer() then

		ent:StripWeapons()

	end

end

function SWEP:CanBePickedUpByNPCs()
	return true
end

function SWEP:OnDrop()

	self:Remove()

end

function SWEP:Initialize()

	self:SetHoldType( "smg" )

	local index		=	self:EntIndex()

	if GetConVar( "z_gmod_spells_HealingMagic_recharge_speed" ) and isnumber( GetConVar( "z_gmod_spells_HealingMagic_recharge_speed" ):GetFloat() ) then

		timer.Create( "gmod_spells_healing_recharge" .. index , GetConVar( "z_gmod_spells_HealingMagic_recharge_speed" ):GetFloat() , 0 , function()

			if IsValid( self ) then

				if self:Clip1() < 100 then

					self:SetClip1( self:Clip1() + 1 )

				end

			else

				timer.Remove( "gmod_spells_healing_recharge" .. index )

			end

		end)

	else

		print( "[ Player Healing Spells Mod ]: Something went wrong. Defaulting to 0.12 recharge rate." )

		timer.Create( "gmod_spells_healing_recharge" .. index , 0.12 , 0 , function()

			if IsValid( self ) then

				if self:Clip1() < 100 then

					self:SetClip1( self:Clip1() + 1 )

				end

			else

				timer.Remove( "gmod_spells_healing_recharge" .. index )

			end

		end)

	end

	timer.Simple( 0.10 , function()

		if !IsValid( self ) then return end

		if !IsValid( self:GetOwner() ) then

			self:Remove()

		else

			self:OnOwnerChanged( self:GetOwner() )

		end

	end)

end

function SWEP:OnOwnerChanged( newowner )

	if newowner:IsPlayer() then

		self:SetHoldType( "magic" )

		self:StopParticles()

	else

		self:SetHoldType( "smg" )

	end

end

function SWEP:GetCapabilities()

	return bit.bor( CAP_WEAPON_RANGE_ATTACK1  , CAP_USE_SHOT_REGULATOR )

end

function SWEP:GetNPCRestTimes()

	return 0.40 , 0.60

end

function SWEP:GetNPCBurstSettings()

	return 3 , 5 , 0.15

end

function SWEP:CustomAmmoDisplay()

	self.AmmoDisplay = self.AmmoDisplay or {}
	self.AmmoDisplay.Draw = true
	self.AmmoDisplay.PrimaryClip = self:Clip1()

	return self.AmmoDisplay
end

function SWEP:ShieldAll()
	if ( CLIENT ) then return end

	for k, v in ipairs( ents.GetAll() ) do

		if v:IsNPC() and v:GetNPCState() != 7 or v:IsPlayer() then

			if Z_CheckRange( v:GetPos() , self:GetPos() , GetConVar( "z_gmod_spells_HealingMagic_shield_range" ):GetFloat() ) then

				RemoveSpellConditions( v )

				if v:IsPlayer() then

					v:ViewPunch( Angle( 12 , 0 , 0 ) )

				elseif v:IsNPC() and v:GetNPCState() != 4 and v:GetNPCState() != 7 then

					v:SetSchedule( 40 )

				end

				timer.Simple( 0.05 , function()

					if IsValid( v ) then

					end

				end)

			end

		end

	end

	local index					=	self:EntIndex()

	if timer.Exists( "gmod_spells_healing_recharge" .. index ) and GetConVar( "z_gmod_spells_HealingMagic_recharge_speed" ):GetFloat() < 0.35 then

		timer.Adjust( "gmod_spells_healing_recharge" .. index , 0.35 )

	end

	local User					=	self:GetOwner()

	net.Start( "ZEN_NET_H_MAGIC_RADIUS_SHIELD" )
		net.WriteVector( User:GetPos() )
	net.Broadcast()

	User:EmitSound( Sound( "npc/antlion/digup1.wav" ) , 80 , math.random( 230 , 250 ) , 1 )
	User:EmitSound( Sound( "npc/antlion/distract1.wav" ) , 80 , math.random( 160 , 180 ) , 1 )
	User:EmitSound( Sound( "npc/antlion/rumble1.wav" ) , 75 , math.random( 160 , 180 ) , 1 )

	self.BlockShield			=	true

	timer.Simple( 10.05 , function()

		if IsValid( self ) then

			self.BlockShield	=	false

			if timer.Exists( "gmod_spells_healing_recharge" .. index ) then

				timer.Adjust( "gmod_spells_healing_recharge" .. index , GetConVar( "z_gmod_spells_HealingMagic_recharge_speed" ):GetFloat() )

			end

		end

	end)

end

function SWEP:PrimaryAttack()
	if self:Clip1() < 4 then return end
	if !IsValid( self:GetOwner() ) and ( SERVER ) then self:Remove() return end

	if self:GetOwner():IsPlayer() and self:GetOwner():KeyDown( IN_WALK ) then
		if self:Clip1() < 100 then return end

		self:TakePrimaryAmmo( 100 )

		self:ShieldAll()

		return
	end

	self:Cast()

end

function SWEP:SecondaryAttack()
	if ( CLIENT ) then return end
	if self:Clip1() < 25 then return end
	if !IsValid( self:GetOwner() ) then self:Remove() return end

	local User		=	self:GetOwner()
	local Trace		=	User:GetEyeTrace()

	local Target	=	Trace.Entity

	if User:IsPlayer() and User:KeyDown( IN_WALK ) then
		if self:Clip1() < 35 then return end

		local Target		=	Trace.Entity

		if IsValid( Target ) then

			if Target:IsNPC() or Target:IsPlayer() then

				self:TakePrimaryAmmo( 35 )

				local HealAndDamageAmount		=	GetConVar( "z_gmod_spells_HealingMagic_life_steal_amount" ):GetFloat()

				Target:TakeDamage( HealAndDamageAmount , User , User )

				User:ViewPunch( Angle( -3 , 0 , 0 ) )

				if User:Health() < User:GetMaxHealth() then

					User:SetHealth( math.Clamp( User:Health() + HealAndDamageAmount , 0 , User:GetMaxHealth() ) )

					User:ViewPunch( Angle( 6 , 0 , 0 ) )

				end

				timer.Simple( 0.03 , function()

					if IsValid( User ) then

						if !IsValid( Target ) or Target:IsNPC() and Target:GetNPCState() == 7 or Target:IsPlayer() and !Target:Alive() then

							GiveRegenTo( User )

							User:ViewPunch( Angle( 9 , 0 , 0 ) )
							User:ScreenFade( SCREENFADE.IN , Color( 0 , 255 , math.random( 0 , 60 ) ) , 0.35 , 0 )

						end

					end

				end)

				if Trace.Hit then

					for i = 1 , 4 do

						sound.Play( Sound( "ambient/levels/canals/windchime2.wav" ) , Trace.HitPos , 80 , 50 + ( 10 * i ) , 1 )

					end

					net.Start( "ZEN_NET_H_MAGIC_BLAST" )
						net.WriteVector( Trace.HitPos )
					net.Broadcast()

				end

			else

				self:TakePrimaryAmmo( 20 )

				if Trace.Hit then

					for i = 1 , 4 do

						sound.Play( Sound( "ambient/levels/canals/windchime2.wav" ) , Trace.HitPos , 80 , 210 + ( 10 * i ) , 1 )

					end

					net.Start( "ZEN_NET_H_MAGIC_BLAST" )
						net.WriteVector( Trace.HitPos )
					net.Broadcast()

				end

			end

		else

			self:TakePrimaryAmmo( 20 )

			if Trace.Hit then

				for i = 1 , 4 do

					sound.Play( Sound( "ambient/levels/canals/windchime2.wav" ) , Trace.HitPos , 80 , 210 + ( 10 * i ) , 1 )

				end

				net.Start( "ZEN_NET_H_MAGIC_BLAST" )
					net.WriteVector( Trace.HitPos )
				net.Broadcast()

			end

		end

		return
	end

	if Trace.Hit then

		User:ViewPunch( Angle( -1 , 0 , 0 ) )

		if IsValid( Target ) then

			if Target:IsPlayer() or Target:IsNPC() and Target:Disposition( User ) == D_NU or Target:IsNPC() and Target:Disposition( User ) == D_LI then

				GiveRegenTo( Target )

			end

			self:TakePrimaryAmmo( 25 )

			net.Start( "ZEN_NET_H_MAGIC_BLAST" )
				net.WriteVector( Trace.HitPos )
			net.Broadcast()

			Target:EmitSound( Sound( "ambient/levels/labs/electric_explosion1.wav" ) , 80 , math.random( 210 , 230 ) , 1 )

		else

			net.Start( "ZEN_NET_H_MAGIC_BLAST" )
				net.WriteVector( Trace.HitPos )
			net.Broadcast()

			sound.Play( Sound( "ambient/levels/labs/electric_explosion1.wav" ) , Trace.HitPos , 80 , math.random( 210 , 230 ) , 1 )

			self:TakePrimaryAmmo( 15 )

		end

	end

end

function SWEP:Cast()
	if ( CLIENT ) then return end
	if IsValid( self:GetOwner() ) and self:GetOwner():IsNPC() then return end

	local User		=	self:GetOwner()
	local Trace		=	User:GetEyeTrace()

	local Target	=	Trace.Entity

	if Trace.Hit then

		User:ViewPunch( Angle( -1 , 0 , 0 ) )

		if IsValid( Target ) then

			if Target:IsPlayer() or Target:IsNPC() and Target:Disposition( User ) == D_NU or Target:IsNPC() and Target:Disposition( User ) == D_LI then

				self:TakePrimaryAmmo( 2 )

				if Target:Health() < Target:GetMaxHealth() then

					Target:SetHealth( math.Clamp( Target:Health() + GetConVar( "z_gmod_spells_HealingMagic_devine_bolt_heal" ):GetInt() , 0 , Target:GetMaxHealth() ) )

				end

				RemoveSpellConditions( Target )

				net.Start( "ZEN_NET_H_MAGIC_BLAST" )
					net.WriteVector( Trace.HitPos )
					net.WriteEntity( Target )
				net.Broadcast()

				Target:EmitSound( Sound( "ambient/levels/labs/electric_explosion1.wav" ) , 70 , math.random( 220 , 230 ) , 1 )

			elseif Target:IsNPC() and Target:Disposition( User ) == D_HT or Target:IsNPC() and Target:Disposition( User ) == D_FR then

				Target:EmitSound( Sound( "ambient/levels/canals/windchime2.wav" ) , 80 , math.random( 35 , 45 ) , 1 )
				Target:EmitSound( Sound( "ambient/levels/labs/electric_explosion1.wav" ) , 80 , math.random( 210 , 230 ) , 1 )

				net.Start( "ZEN_NET_H_MAGIC_BLAST" )
					net.WriteVector( Trace.HitPos )
				net.Broadcast()

				Target:TakeDamage( math.random( GetConVar( "z_gmod_spells_HealingMagic_enemie_damage_min" ):GetFloat() , GetConVar( "z_gmod_spells_HealingMagic_enemie_damage_max" ):GetFloat() ) , User , User )

				self:TakePrimaryAmmo( 5 )

			end

		else

			net.Start( "ZEN_NET_H_MAGIC_BLAST" )
				net.WriteVector( Trace.HitPos )
			net.Broadcast()

			sound.Play( Sound( "ambient/levels/labs/electric_explosion1.wav" ) , Trace.HitPos , 80 , math.random( 125 , 160 ) , 1 )

			self:TakePrimaryAmmo( 1 )

		end

	end

	timer.Simple( 0.10 , function()

		if IsValid( self ) and IsValid( User ) and User:KeyDown( IN_ATTACK ) then

			self:PrimaryAttack()

		end

	end)

end

function SWEP:Reload()
	if self:Clip1() < 50 then return end
	if ( CLIENT ) then return end
	if !IsValid( self:GetOwner() ) or self:GetOwner():IsNPC() then self:Remove() return end
	if self.BlockReload == true then return end

	self:TakePrimaryAmmo( 50 )

	if self:GetOwner():OnGround() then

		self:GetOwner():ConCommand( "act cheer" )

	end

	local OurIndex	=	self:EntIndex()

	for k, v in ipairs( ents.GetAll() ) do

		if v:IsNPC() and v:GetNPCState() != 7 or v:IsPlayer() then

			if Z_CheckRange( v:GetPos() , self:GetPos() , GetConVar( "z_gmod_spells_HealingMagic_radius_heal_range" ):GetFloat() ) then

				RemoveSpellConditions( v )

				net.Start( "ZEN_NET_H_MAGIC_RADIUS_HEAL" )
					net.WriteEntity( v )
				net.Broadcast()

				local index		=	v:EntIndex()

				timer.Create( "z_spell_heal_buff" .. index .. OurIndex , 8 , 0 , function()

					timer.Remove( "z_spell_heal_buff" .. index .. OurIndex )
					timer.Remove( "z_spell_heal" .. index .. OurIndex )

				end)

				timer.Create( "z_spell_heal" .. index .. OurIndex , GetConVar( "z_gmod_spells_HealingMagic_radius_heal_regen_speed" ):GetFloat() , 0 , function()

					if IsValid( v ) then

						if v:Health() < v:GetMaxHealth() then

							v:SetHealth( math.Clamp( v:Health() + GetConVar( "z_gmod_spells_HealingMagic_radius_heal_regen_amount" ):GetFloat() , 0 , v:GetMaxHealth() ) )

							v:EmitSound( Sound( "common/wpn_moveselect.wav" ) , 77 , math.random( 120 , 140 ) , 1 )

						end

					else

						timer.Remove( "z_spell_heal" .. index .. OurIndex )
						timer.Remove( "z_spell_heal_buff" .. index .. OurIndex )

					end

				end)

				if v:IsPlayer() then

					v:ViewPunch( Angle( 12 , 0 , 0 ) )

				elseif v:IsNPC() and v:GetNPCState() != 4 and v:GetNPCState() != 7 then

					v:SetSchedule( 40 )

				end

				if v:Health() < v:GetMaxHealth() then

					v:SetHealth( math.Clamp( v:Health() + GetConVar( "z_gmod_spells_HealingMagic_radius_heal_amount" ):GetFloat() , 0 , v:GetMaxHealth() ) )

				end

			end

		end

	end

	net.Start( "ZEN_NET_H_MAGIC_RADIUS" )
		net.WriteVector( self:GetPos() )
	net.Broadcast()

	local User		=	self:GetOwner()

	User:EmitSound( Sound( "npc/antlion/digup1.wav" ) , 80 , math.random( 200 , 210 ) , 1 )
	User:EmitSound( Sound( "npc/antlion/distract1.wav" ) , 80 , math.random( 40 , 50 ) , 1 )
	User:EmitSound( Sound( "npc/antlion/rumble1.wav" ) , 75 , math.random( 140 , 150 ) , 1 )

	self.BlockReload			=	true

	timer.Simple( 8.0 , function()

		if IsValid( self ) then

			self.BlockReload	=	false

		end

	end)

end

local ShieldGlow	=					{

	[ "$pp_colour_addr" ]			=	0.01,
	[ "$pp_colour_addg" ]			=	0.01,
	[ "$pp_colour_addb" ]			=	0.01,
	[ "$pp_colour_brightness" ]		=	0,
	[ "$pp_colour_colour" ]			=	1,
	[ "$pp_colour_contrast" ]		=	1,
	[ "$pp_colour_mulr" ]			=	0,
	[ "$pp_colour_mulg" ]			=	0,
	[ "$pp_colour_mulb" ]			=	32

}

if ( CLIENT ) then
	local PlyMeta = FindMetaTable("Player")
	local PlyGetActiveWeapon = PlyMeta.GetActiveWeapon
	local PlyGetEyeTrace = PlyMeta.GetEyeTrace
	local IsValid = IsValid
	local LocalPlayer = LocalPlayer

	hook.Add( "RenderScreenspaceEffects" , "ZEN_HOOK_EFFECT_PORTAL" , function()

		if IsValid( LocalPlayer() ) and LocalPlayer().IsHInvun == true then

			DrawColorModify( ShieldGlow )

		end

	end)

	net.Receive( "Z_NET_MARK_INVUN" , function()

		local ent			=	net.ReadEntity()
		if !IsValid( ent ) then return end

		ent.IsHInvun				=	true

		local index			=	ent:EntIndex()

		timer.Create( "z_h_shield_delay" .. index , 10 , 0 , function()

			if IsValid( ent ) then

				ent.IsHInvun		=	false
				ent:StopParticles()

			end

			timer.Remove( "z_h_shield_delay" .. index )

		end)

		ent:StopParticles()

		timer.Simple( 0.04 , function()

			if IsValid( ent ) then

				ParticleEffectAttach( "z_h_shield" , 1 , ent , 0 )

			end

		end)

	end)

	net.Receive( "ZEN_NET_H_MAGIC_RADIUS_SHIELD" , function()

		local Position		=	net.ReadVector()
		if !isvector( Position ) then return end

		ParticleEffect( "z_shield_radius" , Position , Angle( 0 , 0 , 0 ) )

	end)

	net.Receive( "ZEN_NET_H_MAGIC_RADIUS" , function()

		local Position		=	net.ReadVector()
		if !isvector( Position ) then return end

		ParticleEffect( "z_group_healer_zombie_radius" , Position , Angle( 0 , 0 , 0 ) )

	end)

	net.Receive( "ZEN_NET_H_MAGIC_RADIUS_HEAL" , function()

		local Ent		=	net.ReadEntity()
		if !IsValid( Ent ) then return end

		ParticleEffectAttach( "z_entity_healing_effects" , 1 , Ent , 0 )

	end)

	net.Receive( "ZEN_NET_H_MAGIC_BLAST" , function()

		local Position		=	net.ReadVector()
		if !isvector( Position ) then return end

		ParticleEffect( "zen_magic_missile_blast" , Position , Angle( 0 , 0 , 0 ) )

		local Ent			=	net.ReadEntity()
		if !IsValid( Ent ) then return end

		ParticleEffectAttach( "Zen_Ring_Buff" , 1 , Ent , 0 )

	end)

	net.Receive( "Z_NET_REGEN_EFFECTS" , function()

		local ent				=	net.ReadEntity()
		if !IsValid( ent ) then return end

		ParticleEffectAttach( "z_regeneration" , 1 , ent , 0 )

		ent.IsRegenerating		=	true

	end)

	net.Receive( "Z_NET_REGEN_EFFECTS_STOP" , function()

		local ent			=	net.ReadEntity()
		if !IsValid( ent ) then return end
		if ent.IsHInvun == true then return end

		ent:StopParticles()

		ent.IsRegenerating		=	false

	end)

	net.Receive( "Z_NET_CLEAR_SPELL_EFFECTS" , function()

		local ent		=	net.ReadEntity()
		if !IsValid( ent ) then return end

		if ent.IsHInvun == true then return end

		RemoveSpellConditions( ent )

	end)

	local GlowList		=	{}
	local GlowColour	=	255

	timer.Create( "z_timer_check_health" , 0.20 , 0 , function()

		if IsValid( LocalPlayer() ) then
			GlowList					=	{}

			local PrimaryWeapon			=	PlyGetActiveWeapon(LocalPlayer())

			if IsValid( PrimaryWeapon ) and PrimaryWeapon:GetClass() == "zen_healing_m" then

				local Trace					=	PlyGetEyeTrace(LocalPlayer())

				if IsValid( Trace.Entity ) then

					if Trace.Entity:IsNPC() or Trace.Entity:IsPlayer() then

						local HealthCol		=	255 / Trace.Entity:GetMaxHealth()
						GlowColour			=	Trace.Entity:Health() * HealthCol

						GlowList			=	{ Trace.Entity }

					end

				end

			end

		end

	end)

	hook.Add( "PreDrawHalos" , "Z_HOOK_HEALTH_SPELLS_DRAW_HALOS" , function()

		if istable( GlowList ) and !table.IsEmpty( GlowList ) then

			halo.Add( GlowList , Color( 255 - GlowColour , GlowColour , 0 ) , 2 , 2 , 1 , true , false )

		end

	end)

end

if ( SERVER ) then

	hook.Add( "EntityTakeDamage" , "Z_HOOK_HEALTH_SPELLS_INVUN" , function( ent , dmginfo )
		if !IsValid( ent ) or !dmginfo then return end

		if ent:IsNPC() or ent:IsPlayer() then

			if ent.IsHInvun == true then

				dmginfo:ScaleDamage( 0 )

			end

		end

	end)

end


