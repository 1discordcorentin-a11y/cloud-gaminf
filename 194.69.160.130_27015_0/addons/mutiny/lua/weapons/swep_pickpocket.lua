-- oink.industries
-- lua source: addons/mutiny/lua/weapons/swep_pickpocket.lua
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local math_Clamp = math.Clamp

SWEP.PrintName = "Pickpocket"

SWEP.Purpose = "Stealing money or weapons from other players"
SWEP.Instructions = "Primary attack: steal active weapon\nSecondary attack: steal money\nMash mouse1 while pickpocketing: speed up pickpocket"

SWEP.Spawnable = true
SWEP.AdminOnly = true
SWEP.ViewModel = "models/weapons/v_hands.mdl"
SWEP.WorldModel = ""

SWEP.Primary.Clipsize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"

SWEP.Secondary.Clipsize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

SWEP.Slot               = 1
SWEP.SlotPos 			= 10
SWEP.DrawAmmo           = false
SWEP.DrawCrosshair      = false

SWEP.PickpocketDuration = 5
SWEP.PickpocketDistance = 64
SWEP.PickpocketFailureChance = 0.2
SWEP.PickpocketCooldown = 180
SWEP.AllowPickpocketSpeedup = true
SWEP.SpeedUpIncrement = 0.2
SWEP.AllowWeaponPickpocket = false
SWEP.BannedWeapons = {"weapon_physgun","keys","pocket","gmod_tool","gmod_camera","weapon_keypadchecker","arrest_stick","unarrest_stick","door_ram","weapon_cbox","stungun_new","arrest_stick","stunstick","unarrest_stick","med_kit","pro_lockpick","lockpick","vs_policemod_tablet","weapon_medkit"}
SWEP.BannedJobs = { TEAM_CITIZEN, TEAM_STAFFONDUTY }
SWEP.AllowMoneyPickpocket = true
SWEP.PickpocketReward = 0.0001
SWEP.PickpocketMax = 30000
SWEP.SoundFrequency = 1
SWEP.DarkRP25 = true

function SWEP:SetupDataTables()
	self:NetworkVar( "Bool", 0, "Pickpocketing" )
	self:NetworkVar( "String", 0, "PickpocketMode" )
	self:NetworkVar( "Float", 0, "PickpocketTime" )
	self:NetworkVar( "Entity", 0, "PickpocketTarget" )
end

function SWEP:Initialize()
	self:SetWeaponHoldType( "normal" )
end

function SWEP:CanPickpocket( target )
	return IsValid( target ) and target:IsPlayer() and not table.HasValue( self.BannedJobs, target:Team() ) and target:GetPos():Distance( self.Owner:GetPos() ) < self.PickpocketDistance
end

function SWEP:StartCooldown()
	self.Owner.PickpocketCooldown = CurTime() + self.PickpocketCooldown
end

function SWEP:Cooldown()
	return self.Owner.PickpocketCooldown or 0
end

function SWEP:Pickpocket( target, mode )
	self:SetPickpocketing( true )
	self:SetPickpocketTime( CurTime() + self.PickpocketDuration )
	self:SetPickpocketTarget( target )
	self:SetPickpocketMode( mode )

	self:StartCooldown()
end

function SWEP:PrimaryAttack()
	local target = self.Owner:GetEyeTrace().Entity

	if ( self.Owner:GetPos():Distance( target:GetPos() ) < self.PickpocketDistance ) then
		if ( self:GetPickpocketing() ) then
			if ( self.AllowPickpocketSpeedup ) then
				self:SetPickpocketTime( self:GetPickpocketTime() - self.SpeedUpIncrement )
			end
		else
			if ( self.AllowWeaponPickpocket and self:CanPickpocket( target ) and self:Cooldown() < CurTime() ) then
				self:Pickpocket( target, "weapon" )
			end
		end
	end
end

function SWEP:SecondaryAttack()
	local target = self.Owner:GetEyeTrace().Entity

	if ( self.Owner:GetPos():Distance( target:GetPos() ) < self.PickpocketDistance ) then
		if ( self.AllowMoneyPickpocket and not self:GetPickpocketing() and self:CanPickpocket( target ) and self:Cooldown() < CurTime()  ) then
			self:Pickpocket( target, "money" )
		end
	end
end

function SWEP:Reload()
end

if SERVER then
	AddCSLuaFile()

	local NextSound = 0
	function SWEP:Think()
		if ( self:GetPickpocketing() ) then
			local target = self:GetPickpocketTarget()

			if ( not self:CanPickpocket( target ) or self.Owner:GetEyeTrace().Entity ~= target ) then
				self:SetPickpocketing( false )
			else
				if ( NextSound < CurTime() ) then
					self.Owner:EmitSound( "physics/body/body_medium_impact_soft" .. math.random( 1, 7 ) .. ".wav" )
					NextSound = CurTime() + self.SoundFrequency
				end

				if ( self:GetPickpocketTime() < CurTime() ) then
					self:SetPickpocketing( false )

					if ( math.Rand( 0, 1 ) > self.PickpocketFailureChance ) then
						if ( self:GetPickpocketMode() == "money" ) then
							local money = math.Round( math.Clamp( target:getDarkRPVar( "money" ) * self.PickpocketReward, 0, target:getDarkRPVar( "money" ) ) )

							if ( self.DarkRP25 ) then
								target:addMoney( -money, "Pickpocket Stolen" )
								self.Owner:addMoney( money, "Pickpocket Received" )
							else
								target:AddMoney( -money, "Pickpocket Stolen" )
								self.Owner:AddMoney( money, "Pickpocket Received" )
							end

							hook.Call( "PlayerPickpocketed", GAMEMODE, target, self.Owner, "money", money )
							self.Owner:PrintMessage( HUD_PRINTTALK, MutinyChat.Format("Pickpocket",  "Stole $" .. tostring( money ) .. "." ))
						elseif ( self:GetPickpocketMode() == "weapon" ) then
							local wep = target:GetActiveWeapon()

							if ( IsValid( wep ) ) then
								local class = wep:GetClass()

								if ( not table.HasValue( self.BannedWeapons, class ) ) then
									self.Owner:Give( class )
									target:StripWeapon(	class )

									self.Owner:PrintMessage( HUD_PRINTTALK, MutinyChat.Format("Pickpocket",  "Stole a " .. class .. "." ))

									hook.Call( "PlayerPickpocketed", GAMEMODE, target, self.Owner, "weapon", wep )
								else
									self.Owner:PrintMessage( HUD_PRINTTALK, MutinyChat.Format("Pickpocket",  "Could not steal from the player." ))
								end
							else
								self.Owner:PrintMessage( HUD_PRINTTALK, MutinyChat.Format("Pickpocket",  "Could not steal from the player, they weren't holding anything!" ))
							end
						end
					else
						self.Owner:PrintMessage( HUD_PRINTTALK, MutinyChat.Format("Pickpocket",  "Pickpocket failed!" ))
					end
				end
			end
		end
	end

	function SWEP:Holster()
		self:SetPickpocketing( false )
		return true
	end
else
	local gradientup = Material( "gui/gradient_up" )
	local gradientdown = Material( "gui/gradient_down" )

	function SWEP:DrawProgressBar( label, colour, filled )
		filled = math.Clamp( filled, 0, 1 )
		local w, h = 300, 20
		local centerx, centery = ScrW() / 2, ScrH() / 2
		local x, y = centerx - w / 2, centery - h / 2

		surface.SetDrawColor( Color( 255, 255, 255 ) )
		surface.DrawOutlinedRect( x, y, w, h )

		surface.SetDrawColor( colour )
		surface.SetMaterial( gradientdown )
		surface.DrawTexturedRect( x + 2, y + 2, ( w - 4 ) * filled, h - 4 )

		surface.SetDrawColor( Color( colour.r / 2, colour.g / 2, colour.b/ 2 ) )
		surface.SetMaterial( gradientup )
		surface.DrawTexturedRect( x + 2, y + 2, ( w - 4 ) * filled, h - 4 )

		draw.SimpleTextOutlined( label, "DermaDefaultBold", centerx, centery - 1, Color( 255, 255, 255 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color( 0, 0, 0 ) )
	end

	function SWEP:DrawHUD()
		if ( self:GetPickpocketing() ) then
			local text, colour

			if ( self:GetPickpocketMode() == "weapon" ) then
				text = "Pickpocketing weapon..."
				colour = Color( 255, 0, 0 )
			elseif ( self:GetPickpocketMode() == "money" ) then
				text = "Pickpocketing money..."
				colour = Color( 0, 255, 0 )
			end

			self:DrawProgressBar( text, colour, ( self:GetPickpocketTime() - CurTime() ) / self.PickpocketDuration )
		end
	end
end

