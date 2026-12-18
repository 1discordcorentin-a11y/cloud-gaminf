-- oink.industries
-- lua source: addons/mutiny/lua/entities/wol_reel/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local FrameTime = FrameTime

function ENT:Initialize()

	self.targetSkin = 1
	self.isSpinning = false
	self.reelangle = Angle(0,0,0)
	self.targetAngle = Angle(0,0,0)
	self:SetColor(Color(180,180,180,255))
end

function ENT:Draw()
	self:DrawModel()
end

local function LerpAngleCustom(value, start, _end)
    local min = 0.0
    local max = 360.0
    local half = math.abs((max - min) / 2.0)
    local retval = 0.0
    local diff = 0.0

    if ((_end - start) < -half) then
        diff = ((max - start) + _end) * value
        retval = start + diff;
    elseif ((_end - start) > half) then
        diff = -((max - _end) + start) * value
        retval = start + diff;
    else
    	retval = start + (_end - start) * value
    end

    return retval;
end

local function Hermite(value, start, _end)
    return Lerp(value * value * (3.0 - 2.0 * value), start, _end)
end

local SPIN_AXIS = Vector(0,1,0)
function ENT:Think()
	local lp = LocalPlayer()
	if IsValid(lp) and VecDistToSqr(EntGetPos(lp), EntGetPos(self)) < 1000000 then
		if self.isSpinning then

			self.reelangle:RotateAroundAxis(SPIN_AXIS, 850 * FrameTime())
			self:SetLocalAngles(self.reelangle)
			self.isSpinning = true
		else

			self.reelangle.p = LerpAngleCustom(10 * FrameTime(), self.reelangle.p, self.targetAngle.p)
			self:SetLocalAngles(self.reelangle)
		end
		if self:GetSkin() ~= self.targetSkin then
			self:SetSkin(self.targetSkin)
		end
	end
end

function ENT:Spin()
	self.isSpinning = true
	self:SetSkin(2)
	self.targetSkin = 2
end

function ENT:Flash()
	self:SetSkin(3)
	self.targetSkin = 3
	timer.Simple(0.12, function()
		self:SetSkin(1)
		self.targetSkin = 1
		timer.Simple(0.12, function()
			self:SetSkin(3)
			self.targetSkin = 3
			timer.Simple(0.12, function()
				self:SetSkin(1)
				self.targetSkin = 1
			end)
		end)
	end)
end

function ENT:StopReel(itemIndex)

	local targetAmount = -(45 * (itemIndex - 1))

	self.targetAngle  = Angle(targetAmount, 0, 0)
	self.reelangle = Angle(targetAmount + 30, 0, 0)
	self:SetLocalAngles(self.reelangle)

	self.isSpinning = false
	self:SetSkin(1)
	self.targetSkin = 1
end
