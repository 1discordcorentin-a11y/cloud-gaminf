-- oink.industries
-- lua source: addons/mutiny/lua/entities/cocaine_drying_rack/cl_init.lua
include( "shared.lua" )

function ENT:Draw()	
	self:DrawModel()
end

local DryValue = 0
local LastThink = 0
local DrySpeed = 106 / ( ( MCocaine and MCocaine.Config and MCocaine.Config.DryingTime ) or 20 )

net.Receive( "COCAINE_DryCocaine", function( length, ply )
	local drying_rack = net.ReadEntity()
	local dry_value = net.ReadBool()
	
	drying_rack.DryingCocaine = dry_value
	if dry_value then
		DryValue = 0
	else
		DryValue = 100
	end
end )

local CurNumber = 0
local SwitchSpeed = 400

net.Receive( "COCAINE_DryingSwitch", function( length, ply )
	local drying_rack = net.ReadEntity()
	local switch_value = net.ReadBool()
	
	drying_rack.SwitchOn = switch_value
	if switch_value then
		CurNumber = 0
	else
		CurNumber = 100
	end
end )

function ENT:Think()
	local now = CurTime()
	local timepassed = now - LastThink
	LastThink = now
	
	local changed = false

	if self.DryingCocaine then
		DryValue = math.Approach( DryValue, 100, DrySpeed * timepassed )
	else
		DryValue = math.Approach( DryValue, 0, DrySpeed * timepassed )
	end
	if self.lastThermo ~= DryValue then
		self.lastThermo = DryValue
		self:SetPoseParameter( "thermometer", DryValue )
		changed = true
	end
	
	if self.SwitchOn then
		CurNumber = math.Approach( CurNumber, 100, SwitchSpeed * timepassed )
	else
		CurNumber = math.Approach( CurNumber, 0, SwitchSpeed * timepassed )
	end
	if self.lastSwitch ~= CurNumber then
		self.lastSwitch = CurNumber
		self:SetPoseParameter( "switch", CurNumber )
		changed = true
	end
	

	local battery = self:GetBatteryCharge()
	if battery >= 0 and self.lastPower ~= battery then
		self.lastPower = battery
		self:SetPoseParameter( "power", battery )
		changed = true
	end

	if changed then
		self:InvalidateBoneCache()
	end
end
