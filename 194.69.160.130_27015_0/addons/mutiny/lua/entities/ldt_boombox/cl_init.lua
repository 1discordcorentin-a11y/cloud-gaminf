-- oink.industries
-- lua source: addons/mutiny/lua/entities/ldt_boombox/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local DrawPos = Vector(0, 0, 30)
local ParticleGravity = Vector( 0, 0, 10 )
local PlateColor = Color(24, 24, 24, 230)

function ENT:Initialize()
	self.CurrentURL = ""
	self.g_station = nil
	self.turningOnMusic = false
end

function ENT:StartParticles()
	if LDT_Radio.Config.DisableParticles then return end

	self.EmitterPos = self:LocalToWorld(Vector(10, math.Rand(-5, 5), 10))
	self.Emitter = ParticleEmitter( self.EmitterPos )
	timer.Create( "LDT_Radio.CreateParticles", 1, 0, function()
		local part = self.Emitter:Add( "ldt_radio/particles/ldt_radio_note_"..math.Rand(1, 3), self.EmitterPos )
		if part then
			part:SetDieTime( 4 )
			part:SetCollide(true)
			part:SetStartAlpha( 255 )
			part:SetEndAlpha( 0 )

			local size = math.Rand(4, 6)
			part:SetStartSize( size )

			local color = ColorRand( false )
			part:SetColor( color.r,color.g,color.b )
			part:SetEndSize( size )

			part:SetGravity( ParticleGravity )
			part:SetVelocity( VectorRand() * math.Rand(10, 12) )
		end
	end )
end

function ENT:Draw()
	self:DrawModel()

	if VecDistToSqr(EntGetPos(LocalPlayer()), EntGetPos(self)) < 90000 then
		self:DrawInfo()
	end
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:PlayRadio()
	if LDT_Radio.RadiosDisabled then self.turningOnMusic = false return end
	self:StopLocalRadio()

	sound.PlayURL ( self.CurrentURL, "3d", function( station )
		if IsValid( station ) and IsValid( self ) and not IsValid(self.g_station) then
			if LDT_Radio.RadiosDisabled then
				station:Stop()
				self.turningOnMusic = false
				return
			end

			station:SetPos( EntGetPos(self) )
			station:SetVolume(self:GetRadioInfoVolume())
			station:Play()
			self.turningOnMusic = false

			local temptable = {}
			temptable["Station"] = station
			temptable["Ent"] = self
			table.insert(LDT_Radio.RadiosNearYour,temptable)
			self:StartParticles()

			self.g_station = station
		end
	end )
end

function ENT:RadioURLChanged( name, old, new )
	if not IsValid(LocalPlayer()) or not IsValid(self) then return end

    if not IsValid(self.g_station) then
		if new != "" and new != nil and VecDistToSqr(EntGetPos(LocalPlayer()), EntGetPos(self)) < LDT_Radio.Config.RadioMusicDistance then
			self.CurrentURL = new
			self.turningOnMusic = true
			self:PlayRadio()
		end
	else
		if new == "null" or new == nil then
			self:StopLocalRadio()
		elseif old != new and VecDistToSqr(EntGetPos(LocalPlayer()), EntGetPos(self)) < LDT_Radio.Config.RadioMusicDistance then
			self.CurrentURL = new
			self.turningOnMusic = true
			self:PlayRadio()
		end
	end
end

function ENT:RadioVolumeChanged( name, old, new )
    if not IsValid(self.g_station) then return end
    self.g_station:SetVolume(new)
end

function ENT:StopLocalRadio()
	if IsValid(self.g_station) then
		timer.Stop( "LDT_Radio.CreateParticles" )

		for k, v in pairs(LDT_Radio.RadiosNearYour) do
			if v["Ent"] == self then
				v["Station"]:Stop()
				self.g_station = nil
				table.RemoveByValue(LDT_Radio.RadiosNearYour, v)
			end
		end
	end
end

function ENT:StopRadio()
	if IsValid(self.g_station) then
		timer.Stop( "LDT_Radio.CreateParticles" )

		net.Start("LDT_Radio_RadioInfo")
			net.WriteEntity(self)
			net.WriteString("")
			net.WriteString("")
			net.WriteUInt(1, 16)
		net.SendToServer()
	end
end

function ENT:OnRemove()
	timer.Simple( 0, function()
		if not IsValid( self ) then
			timer.Stop( "LDT_Radio.CreateParticles" )

			for k, v in pairs(LDT_Radio.RadiosNearYour) do
				if not IsValid(v["Ent"]) then
					v["Station"]:Stop()
					table.RemoveByValue(LDT_Radio.RadiosNearYour, v)
				end
			end
		end
	end)
end

function ENT:Think()
	if LDT_Radio.RadiosDisabled then return end

	local entPos = EntGetPos(self)
	if VecDistToSqr(EntGetPos(LocalPlayer()), entPos) < LDT_Radio.Config.RadioMusicDistance and self:GetRadioInfoURL() != "" and not IsValid(self.g_station) and not self.turningOnMusic then
		self.CurrentURL = self:GetRadioInfoURL()
		self.turningOnMusic = true
		self:PlayRadio()
	elseif VecDistToSqr(EntGetPos(LocalPlayer()), entPos) > LDT_Radio.Config.RadioMusicDistance and IsValid(self.g_station) then
		self:StopLocalRadio()
	end

	if IsValid(self.g_station) then
		self.g_station:SetPos( entPos )
	end

	self.EmitterPos = self:LocalToWorld(Vector(10,math.Rand(-5,5), 10))
	self:NextThink( CurTime() )
	return true
end

function ENT:DrawInfo()
	if self.LengthRadio == nil then
		self.LengthGeneric = 400
		self.LengthRadio = 399
		self.Height = 90
	end

	local list = IsValid(self.g_station) and LDT_Radio.Radios[self:GetRadioInfoCountry()]
	local st = istable(list) and list[self:GetRadioInfoRadioIndex()]
	if not istable(st) or not isstring(st[2]) then st = nil end

	cam.Start3D2D(self:LocalToWorld(DrawPos), Angle(0, EyeAngles().y - 90, -EyeAngles().x + 90), 0.05)
		draw.RoundedBox(10, -self.LengthGeneric/2, 0, self.LengthGeneric, self.Height, PlateColor)
		self.LengthGeneric = draw.SimpleText(string.Replace(LDT_Radio.GetLanguange("InteractText"), "[KEY]", string.upper(input.LookupBinding( "+use" ) or "E")), "JobCreator:50", 0, 15, LDT_Radio.Config.White, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP )
		if self.LengthGeneric > 300 and not st then
			self.LengthGeneric = self.LengthGeneric + 40
		end

		if st then
			self.LengthRadio = draw.SimpleText("Playing "..st[2], "JobCreator:36", 0, 65, LDT_Radio.Config.White, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP )

			if self.LengthRadio > self.LengthGeneric then
				self.LengthRadio = self.LengthRadio + 40
				self.LengthGeneric = self.LengthRadio
			else
				self.LengthGeneric = self.LengthGeneric + 40
			end
			self.Height = 120
		else
			self.Height = 90
		end
	cam.End3D2D()
end
