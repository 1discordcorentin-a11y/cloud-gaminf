-- oink.industries
-- lua source: addons/mutiny/lua/entities/rope/cl_init.lua

include('shared.lua')

local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetOwner = EntMeta.GetOwner
local VecDistToSqr = VecMeta.DistToSqr
local PlyTeam = PlyMeta.Team
local PlyGetActiveWeapon = PlyMeta.GetActiveWeapon
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local matBeam		 	= Material( "cable/blue_elec" )

function ENT:Initialize()

	self.Size = 0
	self.MainStart = EntGetPos(self.Entity)
	self.MainEnd = self:GetEndPos()
	self.dAng = (self.MainEnd - self.MainStart):Angle()
	self.speed = 10000
	self.startTime = CurTime()
	self.endTime = CurTime() + self.speed
	self.dt = -1

end

function ENT:Think()

	self.Entity:SetRenderBoundsWS( self:GetEndPos(), EntGetPos(self.Entity), Vector()*8 )

	self.Size = math.Approach( self.Size, 1, 10*FrameTime() )

end

function ENT:DrawMainBeam( StartPos, EndPos, dt, dist )

	local TexOffset = 0

	local ca = Color(255,255,255,255)

	EndPos = StartPos + (self.dAng * ((1 - dt)*dist))

	render.SetMaterial( matBeam )
	render.DrawBeam( EndPos, StartPos,
					2,
					TexOffset*-0.4, TexOffset*-0.4 + StartPos:Distance(EndPos) / 256,
					ca )

end

function ENT:Draw()

	local Owner = EntGetOwner(self.Entity)
	if (!Owner || Owner == NULL) then return end

	local StartPos 		= EntGetPos(self.Entity)
	local EndPos 		= self:GetEndPos()
	local ViewModel 	= Owner == LocalPlayer()

	if (EndPos == Vector(0,0,0)) then return end

	if ( ViewModel ) then

		local vm = Owner:GetViewModel()
		if (!vm || vm == NULL) then return end
		local attachment = vm:GetAttachment( 1 )
		StartPos = attachment.Pos

	else

		local vm = PlyGetActiveWeapon(Owner)
		if (!vm || vm == NULL) then return end
		local attachment = vm:GetAttachment( 1 )
		StartPos = attachment.Pos

	end

	local TexOffset = CurTime() * -2

	local Distance = EndPos:Distance( StartPos ) * self.Size

	local et = (self.startTime + (Distance/self.speed))
	if(self.dt != 0) then
		self.dt = (et - CurTime()) / (et - self.startTime)
	end
	if(self.dt < 0) then
		self.dt = 0
	end
	self.dAng = (EndPos - StartPos):Angle():Forward()

	local gbAngle = (EndPos - StartPos):Angle()
	local Normal 	= gbAngle:Forward()

	self:DrawMainBeam( StartPos, StartPos + Normal * Distance, self.dt, Distance )

end

function ENT:IsTranslucent()
	return true
end

