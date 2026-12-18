-- oink.industries
-- lua source: addons/mutiny/lua/weapons/spiderman's_swep/shared.lua

SWEP.Author			= "Darkfortune, Dorpz (For fixing)"
SWEP.Contact		= "dorpzman@hotmail.com"
SWEP.Purpose		= "Allows you to swing all over the place like!"
SWEP.Instructions	= "Left click to shot web"

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

SWEP.Spawnable			= true
SWEP.AdminSpawnable		= true

SWEP.PrintName			= "Spiderman's Gun"
SWEP.Slot				= 2
SWEP.SlotPos			= 0
SWEP.DrawAmmo			= false
SWEP.DrawCrosshair		= true
SWEP.ViewModel			= "models/weapons/v_pistol.mdl"
SWEP.WorldModel			= "models/weapons/w_pistol.mdl"

function SWEP:Initialize()

	nextshottime = CurTime()
	self:SetWeaponHoldType( "pistol" )

end

function SWEP:Think()

	if (!self.Owner || self.Owner == NULL) then return end

	if ( self.Owner:KeyPressed( IN_ATTACK ) ) then

		self:StartAttack()

	elseif ( self.Owner:KeyDown( IN_ATTACK ) && self.inRange ) then

		self:UpdateAttack()

	elseif ( self.Owner:KeyReleased( IN_ATTACK ) && self.inRange ) then

		self:EndAttack( true )

	end

	if ( self.Owner:KeyPressed( IN_ATTACK2 ) ) then

		self:Attack2()

	end

end

function SWEP:DoTrace( endpos )
	local trace = {}
		trace.start = self.Owner:GetShootPos()
		trace.endpos = trace.start + (self.Owner:GetAimVector() * 14096)
		if(endpos) then trace.endpos = (endpos - self.Tr.HitNormal * 7) end
		trace.filter = { self.Owner, self.Weapon }

	self.Tr = nil
	self.Tr = util.TraceLine( trace )
end

function SWEP:StartAttack()
	local gunPos = self.Owner:GetShootPos()
	local disTrace = self.Owner:GetEyeTrace()
	local hitPos = disTrace.HitPos

	local x = (gunPos.x - hitPos.x)^2;
	local y = (gunPos.y - hitPos.y)^2;
	local z = (gunPos.z - hitPos.z)^2;
	local distance = math.sqrt(x + y + z);

	local distanceCvar = GetConVarNumber("rope_distance")
	self.inRange = false
	if distance <= distanceCvar then
		self.inRange = true
	end

	if self.inRange then
		if (SERVER) then

			if (!IsValid(self.Beam)) then
				local beam = ents.Create( "rope" )
				if (!IsValid(beam)) then
					self.Beam = nil
					self.inRange = false
					return
				end
				self.Beam = beam
				self.Beam:SetPos( self.Owner:GetShootPos() )
				self.Beam:Spawn()
			end

			self.Beam:SetParent( self.Owner )
			self.Beam:SetOwner( self.Owner )

		end

		self:DoTrace()
		self.speed = 10000
		self.startTime = CurTime()
		self.endTime = CurTime() + self.speed
		self.dt = -1

		if (SERVER && IsValid(self.Beam)) then
			self.Beam:GetTable():SetEndPos( self.Tr.HitPos )
		end

		self:UpdateAttack()

	else
	end
end

function SWEP:UpdateAttack()

	if (!IsValid(self.Owner)) then return end
	if (!self.Tr) then return end

	self.Owner:LagCompensation( true )

	if (!endpos) then endpos = self.Tr.HitPos end

	if (SERVER && IsValid(self.Beam)) then
		self.Beam:GetTable():SetEndPos( endpos )
	end

	lastpos = endpos

			if ( self.Tr and IsValid(self.Tr.Entity) ) then

					endpos = EntGetPos(self.Tr.Entity)
					if ( SERVER and IsValid(self.Beam) ) then
					self.Beam:GetTable():SetEndPos( endpos )
					end

			end

			local vVel = (endpos - EntGetPos(self.Owner))
			local Distance = endpos:Distance(EntGetPos(self.Owner))

			local et = (self.startTime + (Distance/self.speed))
			if(self.dt != 0) then
				self.dt = (et - CurTime()) / (et - self.startTime)
			end
			if(self.dt < 0) then
				self.dt = 0
			end

			if(self.dt == 0) then
			zVel = self.Owner:GetVelocity().z
			vVel = vVel:GetNormalized()*(math.Clamp(Distance,0,7))
				if( SERVER ) then
				local gravity = GetConVarNumber("sv_Gravity")
				vVel:Add(Vector(0,0,(gravity/25)*1.5))
				if(zVel < 0) then
					vVel:Sub(Vector(0,0,zVel/100))
				end
				self.Owner:SetVelocity(vVel)
				end
			end

	endpos = nil

	self.Owner:LagCompensation( false )

end

function SWEP:EndAttack( shutdownsound )

	if ( CLIENT ) then return end
	self.inRange = false
	if ( !IsValid(self.Beam) ) then
		self.Beam = nil
		return
	end

	self.Beam:Remove()
	self.Beam = nil

end

function SWEP:Attack2()

	if (CLIENT) then return end
		local CF = self.Owner:GetFOV()
		if CF == 90 then
			self.Owner:SetFOV(30,.3)
		elseif CF == 30 then
			self.Owner:SetFOV(90,.3)
	end
end

function SWEP:Holster()
	self:EndAttack( false )
	return true
end

function SWEP:OnRemove()
	self:EndAttack( false )
	return true
end

function SWEP:PrimaryAttack()
end

function SWEP:SecondaryAttack()
end
