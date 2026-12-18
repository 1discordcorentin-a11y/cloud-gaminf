-- oink.industries
-- lua source: addons/mutiny/lua/entities/wheel_of_luck/cl_init.lua
include("shared.lua")
include("entities/wheel_of_luck/blues_slots_config.lua")
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime
local FrameTime = FrameTime
local pairs = pairs

surface.CreateFont( "WOL_Dispaly_Large", {
	font = "DSEG14 Modern",
	extended = false,
	size = 125,
	weight = 500,
	blursize = 0,
	scanlines = 0,
	antialias = true,
	underline = false,
	italic = false,
	strikeout = false,
	symbol = false,
	rotary = false,
	shadow = false,
	additive = false,
	outline = false,
} )

surface.CreateFont( "WOL_Dispaly_Smallest", {
	font = "DSEG14 Modern",
	extended = false,
	size = 35,
	weight = 500,
	blursize = 0,
	scanlines = 0,
	antialias = true,
	underline = false,
	italic = false,
	strikeout = false,
	symbol = false,
	rotary = false,
	shadow = false,
	additive = false,
	outline = false,
} )

surface.CreateFont( "WOL_Dispaly_Smallest_2", {
	font = "Roboto",
	extended = false,
	size = 90,
	weight = 1300,
	blursize = 0,
	scanlines = 0,
	antialias = true,
	underline = false,
	italic = false,
	strikeout = false,
	symbol = false,
	rotary = false,
	shadow = false,
	additive = false,
	outline = false,
} )

surface.CreateFont( "WOL_Dispaly_Smallest_3", {
	font = "Roboto",
	extended = false,
	size = 25,
	weight = 1300,
	blursize = 0,
	scanlines = 0,
	antialias = true,
	underline = false,
	italic = false,
	strikeout = false,
	symbol = false,
	rotary = false,
	shadow = false,
	additive = false,
	outline = false,
} )

local leverPulled = 35
local leverBoneID = 3
local bonusWheelBoneID = 7
local buttonBoneID = 8

local bonusWheelSpinTime = 10

local jackpot = math.random(100,100000000000)

local commaCache = {}

local function comma_value(amount)
	local cached = commaCache[amount]
	if cached then return cached end
 	local formatted, k = amount
 	while true do
    	formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", '%1,%2')
    	if (k==0) then
    		break
    	end
  	end
	if table.Count(commaCache) > 256 then commaCache = {} end
	commaCache[amount] = formatted
	return formatted
end

local function hsvToRgb(h, s, v, a)
	local r, g, b

	local i = math.floor(h * 6);
	local f = h * 6 - i;
	local p = v * (1 - s);
	local q = v * (1 - f * s);
	local t = v * (1 - (1 - f) * s);

	i = i % 6

	if i == 0 then r, g, b = v, t, p
	elseif i == 1 then r, g, b = q, v, p
	elseif i == 2 then r, g, b = p, v, t
	elseif i == 3 then r, g, b = p, q, v
	elseif i == 4 then r, g, b = t, p, v
	elseif i == 5 then r, g, b = v, p, q
	end

	return Color(r * 255, g * 255, b * 255, 255)
end

function ENT:Initialize()
	self.leverAnimating = false

	self.reels = {}
	self.reels[1] = self:GetReelOne()
	self.reels[2] = self:GetReelTwo()
	self.reels[3] = self:GetReelThree()

	self.bonusSound = nil
	self.bonusHue = 0
	self.bonusSoundPlaying = false

	self.jackpotIsPlaying = false
	self.decendingJackpotAmount = 0
	self.previousJackpot = 0

	self.isPlayingButtonAnimation = false

	for i = 1 , 3 do
		self.reels[i]:SetSkin(1)
	end

	self:SetAutomaticFrameAdvance(true)

	self.bonusWheelSpinning = false
	self.bonusWheelPreviousAngle = 0
	self.bonusWheelAngle = 0
	self.bonusWheelTarget = 0
	self.faceSinceLastSound = 1
	self.timeSinceClickSound = CurTime()
	self.playBounsLights = false
end

function ENT:PlayBonusSound()
	sound.PlayFile( "sound/blues-slots/bonus sound.mp3", "3d", function( station )
		if ( IsValid( station ) ) then
			self.bonusSound = station
			self.bonusSound:SetPos(EntGetPos(self))
			self.bonusSound:Set3DFadeDistance( 100, 800 )
			self.bonusSound:SetVolume(0.7)
			station:Play()
			self.bonusSoundPlaying = true
		end
	end )
end

function ENT:PlayJackpotSound()
	sound.PlayFile( "sound/blues-slots/jackpot_sound.mp3", "3d", function( station )
		if ( IsValid( station ) ) then
			self.bonusSound = station
			self.bonusSound:SetPos(EntGetPos(self))
			self.bonusSound:Set3DFadeDistance( 100, 1700 )
			self.bonusSound:SetVolume(1)
			station:Play()
			self.bonusSoundPlaying = true
		end
	end )
end

function ENT:Draw()
	self:DrawModel()
	local entPos = EntGetPos(self)
	if entPos:DistToSqr(EntGetPos(LocalPlayer())) > 25000 then return end
	local baseAng = EntGetAngles(self)
	local baseFwd = baseAng:Forward()
	local baseUp = baseAng:Up()
	local baseRight = baseAng:Right()

	local ang = Angle(baseAng.p, baseAng.y, baseAng.r)
	local position = entPos + baseFwd * 27.2 + baseUp * 62.7 + baseRight * -14

	ang:RotateAroundAxis(baseUp, 90)
	ang:RotateAroundAxis(ang:Forward(), 85)

	cam.Start3D2D(position, ang, 0.02)
		draw.SimpleText("~~", "WOL_Dispaly_Smallest", 0, 0, Color(30,30,30,150), 2, 1)
		local spins = self:GetBonusSpins()
		if spins < 10 then
			draw.SimpleText("0"..spins, "WOL_Dispaly_Smallest", 0, 0, Color(220,220,220,255), 2, 1)
		else
			draw.SimpleText(spins, "WOL_Dispaly_Smallest", 0, 0, Color(220,220,220,255), 2, 1)
		end

		draw.SimpleText("~~~~~~~~", "WOL_Dispaly_Smallest", 19, -230, Color(30,30,30,150), 2, 1)
		draw.SimpleText(self:GetLastWin(), "WOL_Dispaly_Smallest", 19, -230, Color(220,220,220,255), 2, 1)
	cam.End3D2D()

	ang = Angle(baseAng.p, baseAng.y, baseAng.r)
	position = entPos + baseFwd * 25.4 + baseUp * 90.35 + baseRight * -14.3

	ang:RotateAroundAxis(baseUp, 90)
	ang:RotateAroundAxis(ang:Forward(), 90)

	cam.Start3D2D(position, ang, 0.02)
		draw.SimpleText("~~~~~~~~~~~~~~", "WOL_Dispaly_Large", 0, 0, Color(30,30,30,150), 2, 1)
		if self.jackpotIsPlaying then
			self.decendingJackpotAmount = Lerp(1 - (timer.TimeLeft(self:EntIndex().."_jackpot") / 42), self.previousJackpot, 0)
			draw.SimpleText(comma_value(math.floor(self.decendingJackpotAmount)), "WOL_Dispaly_Large", 0, 0, Color(255,215,0,255), 2, 1)
		else
			draw.SimpleText(comma_value(self:GetJackpot()), "WOL_Dispaly_Large", 0, 0, Color(255,215,0,255), 2, 1)
		end
	cam.End3D2D()

	local entIdx = self:EntIndex()
	local casinoSettings = PlayerCasinoSettings[entIdx]
	local bonusItems = casinoSettings and casinoSettings.BonusItems or {}
	local bonusBasePos = entPos + baseFwd * 21.1 + baseUp * 114.35
	local bonusWheelAngle = self.bonusWheelAngle or 0
	local currencyIcon = WOL_CONFIG.currencyIcon

	for i = 2, 20 do
		local itemAng = Angle(baseAng.p, baseAng.y, baseAng.r)
		itemAng:RotateAroundAxis(baseUp, 90)
		itemAng:RotateAroundAxis(itemAng:Forward(), 90)
		itemAng:RotateAroundAxis(baseFwd, ((360 / 20) * (i - 1)) + 90 + bonusWheelAngle)

		local bonusCash = bonusItems[i] or (WOL_BONUS_ITEMS[i] and WOL_BONUS_ITEMS[i].cash or 0)

		cam.Start3D2D(bonusBasePos, itemAng, 0.02)
			draw.SimpleText(currencyIcon .. comma_value(bonusCash), "WOL_Dispaly_Smallest_2", 590, -4, Color(0, 0, 0, 255), 2, 1)
		cam.End3D2D()
	end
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

function ENT:Think()
	if EntGetPos(LocalPlayer()):Distance(EntGetPos(self)) < 1000 then
		if self.bonusSound ~= nil then
			self.bonusSound:SetVolume(0.7)
		end

		if self.leverAnimating then
			local totalTime = 1
			local rawTimeLeft = timer.TimeLeft(self:EntIndex().."_leverl_animation")
			if not rawTimeLeft then self.leverAnimating = false return end
			local timeLeft = rawTimeLeft * 2
			local angle = Angle(0,0,0)

			if timeLeft/2 < totalTime / 2 then
				angle.r = Hermite(timeLeft, 0, leverPulled)
			else
				angle.r = Hermite(timeLeft-(totalTime), leverPulled, 0)
			end
			self:ManipulateBoneAngles(leverBoneID, angle)
		end

		if self.bonusWheelSpinning then
			self.bonusWheelAngle = Hermite(1 - (timer.TimeLeft(self:EntIndex().."_bonuswheel") / 10), self.bonusWheelPreviousAngle, self.bonusWheelTarget)
			self:ManipulateBoneAngles(bonusWheelBoneID, Angle(0,self.bonusWheelAngle,0))

			local normAngle = (self.bonusWheelAngle - 9) % 360
			if normAngle < 0 then normAngle = normAngle + 360 end

			local currentFace = math.floor(normAngle / 18)

			if currentFace ~= self.faceSinceLastSound then
				self.faceSinceLastSound = currentFace
				if CurTime() - self.timeSinceClickSound >= 0.02 then
					EmitSound("blues-slots/bonus_click.ogg", EntGetPos(self) + Vector(0,0,75), self:EntIndex(), CHAN_AUTO, 0.9, 60, 0, math.random(100,108))
					self.timeSinceClickSound = CurTime()
				end
			end
		end

		if self.playBounsLights then
			local color = hsvToRgb(self.bonusHue % 360, 0.5, 1)
			local dlight = DynamicLight(self:EntIndex())
			if ( dlight ) then
				dlight.pos = EntGetPos(self) + Vector(0,0,100) + (EntGetAngles(self):Forward() * 40)
				dlight.r = color.r
				dlight.g = color.g
				dlight.b = color.b
				dlight.brightness = 3
				dlight.Decay = 1000
				dlight.Size = 256
				dlight.DieTime = CurTime() + 1
			end
			self.bonusHue = self.bonusHue + (1 * FrameTime())
			debugoverlay.Sphere(EntGetPos(self) + Vector(0,0,75) + (EntGetAngles(self):Forward() * 35), 25, 1)
		else
			if self.bonusSound ~= nil and not self.bonusSoundPlaying then
				self.bonusSound:Stop()
				self.bonusSound = nil
			end
		end
	else
		if self.bonusSound ~= nil then
			self.bonusSound:SetVolume(0)
		end
	end
end

function ENT:SpinReels()
	for k ,v in pairs(self.reels) do
		v:Spin()
	end
end

function ENT:SpinBonusWheel(targetItem)
	targetItem = 360 - (18 * (targetItem - 1))
	self.bonusWheelSpinning = true
	self.bonusWheelTarget = targetItem + (360 * 5)
	timer.Create(self:EntIndex().."_bonuswheel", bonusWheelSpinTime, 1, function()
		self.bonusWheelSpinning = false
		self.bonusWheelPreviousAngle = self.bonusWheelAngle % 360
	end)
end

function ENT:StopReel(reelIndex, itemIndex)
	self.reels[reelIndex]:StopReel(itemIndex)
end

function ENT:TriggerLeverAnimation()
	self.leverAnimating = true
	timer.Create(self:EntIndex().."_leverl_animation", 1, 1, function()
		self.leverAnimating = false
	end)
end

function ENT:Flash()
	for k, v in pairs(self.reels) do
		v:Flash()
	end
end

local payTableMaterial = Material("materials/wol_ui/paytable.png")
local function CreatePayTableUI(entity)
    local settings = PlayerCasinoSettings[entity:EntIndex()] or {
        Winnings = WOL_CONFIG.winning,
        PricePerSpin = WOL_CONFIG.pricePerSpin,
        CurrencyIcon = WOL_CONFIG.currencyIcon
    }

    local winnings = settings.Winnings
    local pricePerSpin = settings.PricePerSpin
    local currencyIcon = settings.CurrencyIcon

    local f = vgui.Create("DFrame")
    f:SetSize(700, 500)
    f:Center()
    f:SetDraggable(false)
    f:SetTitle("")
    f.Paint = function(s, w, h)
        surface.SetMaterial(payTableMaterial)
        surface.SetDrawColor(Color(255, 255, 255))
        surface.DrawTexturedRect(0, 0, w, h)

        draw.SimpleText(DarkRP.formatMoney(winnings.ThreeBonus), "WOL_Dispaly_Smallest_3", 220, 200, Color(40, 40, 40, 255), 0, 1)

        draw.SimpleText(DarkRP.formatMoney(winnings.TwoBonus), "WOL_Dispaly_Smallest_3", 220, 238, Color(40, 40, 40, 255), 0, 1)

        draw.SimpleText(DarkRP.formatMoney(winnings.OneBonus), "WOL_Dispaly_Smallest_3", 220, 238 + 46, Color(40, 40, 40, 255), 0, 1)

        draw.SimpleText(DarkRP.formatMoney(winnings.ThreeRaspberry), "WOL_Dispaly_Smallest_3", 220, 238 + 46 + 50, Color(40, 40, 40, 255), 0, 1)

        draw.SimpleText(DarkRP.formatMoney(winnings.ThreeCoins), "WOL_Dispaly_Smallest_3", 220, 238 + 46 + 50 + 50, Color(40, 40, 40, 255), 0, 1)

        draw.SimpleText(DarkRP.formatMoney(winnings.TwoCoins), "WOL_Dispaly_Smallest_3", 220, 238 + 46 + 50 + 50 + 50, Color(40, 40, 40, 255), 0, 1)

        draw.SimpleText(DarkRP.formatMoney(winnings.ThreeBar2), "WOL_Dispaly_Smallest_3", 220 + 365, 200, Color(40, 40, 40, 255), 0, 1)

        draw.SimpleText(DarkRP.formatMoney(winnings.ThreeBar), "WOL_Dispaly_Smallest_3", 220 + 365, 238, Color(40, 40, 40, 255), 0, 1)

        draw.SimpleText(DarkRP.formatMoney(winnings.ThreeSeven), "WOL_Dispaly_Smallest_3", 220 + 365, 238 + 40, Color(40, 40, 40, 255), 0, 1)

        draw.SimpleText(DarkRP.formatMoney(winnings.ThreeDiamonds), "WOL_Dispaly_Smallest_3", 220 + 365, 238 + 46 + 56, Color(40, 40, 40, 255), 0, 1)

        draw.SimpleText(DarkRP.formatMoney(winnings.TwoDiamonds), "WOL_Dispaly_Smallest_3", 220 + 365, 238 + 46 + 50 + 52, Color(40, 40, 40, 255), 0, 1)

        draw.SimpleText(DarkRP.formatMoney(winnings.OneDiamond), "WOL_Dispaly_Smallest_3", 220 + 365, 238 + 46 + 50 + 50 + 46, Color(40, 40, 40, 255), 0, 1)

        draw.SimpleText(DarkRP.formatMoney(pricePerSpin), "WOL_Dispaly_Smallest_3", 212, 238 + 46 + 50 + 50 + 50 + 48, Color(40, 40, 40, 255), 0, 1)
    end
    f:MakePopup()
end

net.Receive("WOL_OpenPayTable", function()
	local ent = net.ReadEntity()
	CreatePayTableUI(ent)
end)

net.Receive("WOL_BeginSpin", function()
	local e = net.ReadEntity()
	if e.SpinReels ~= nil then
		e:SpinReels()
	end
end)

net.Receive("WOL_BeginBonusSpin", function()
	local e = net.ReadEntity()
	if e.SpinBonusWheel ~= nil then
		e:SpinBonusWheel(net.ReadInt(16))
		e:ResetSequence(1)
		e:SetCycle(0)
		e:SetPlaybackRate(1)
		timer.Simple(3, function()
			e:ResetSequence(0)
			e:SetCycle(0)
		end)
	end
end)

net.Receive("WOL_TriggerLever" , function()
	local e = net.ReadEntity()
	if e.TriggerLeverAnimation ~= nil then
		e:TriggerLeverAnimation()
	end
end)

net.Receive("WOL_StopReel", function()
	local index = net.ReadInt(6)
	local itemIndex = net.ReadInt(7)
	local entity = net.ReadEntity()

	if entity.StopReel ~= nil then
		entity:StopReel(index, itemIndex)
	end
end)

net.Receive("WOL_FlashLights", function()
	local e = net.ReadEntity()
	if e.reels ~= nil then
		local winningReels = net.ReadTable()
		for k, v in pairs(winningReels) do
			if v then
				e.reels[k]:Flash()
			end
		end
	end
end)

net.Receive("WOL_BonusSound", function()
	local e = net.ReadEntity()
	if e.PlayBonusSound ~= nil then
		local doWhat = net.ReadBool()
		if doWhat then
			e:PlayBonusSound()
			timer.Simple(1.66, function()
				e.playBounsLights = true
				e.reels[1].targetSkin = 3
				e.reels[1]:SetSkin(3)
				e.reels[2].targetSkin = 1
				e.reels[2]:SetSkin(1)
				e.reels[3].targetSkin = 3
				e.reels[3]:SetSkin(3)
				timer.Create(e:EntIndex().."_bonuslights", 0.476, 0, function()
					if not IsValid(e) or not e.reels then return end
					if e.playBounsLights then
						for k ,v in pairs(e.reels) do
							if not IsValid(v) then continue end
							if v:GetSkin() ~= 1 then
								v:SetSkin(1)
								v.targetSkin = 1
							else
								v:SetSkin(3)
								v.targetSkin = 3
							end
						end
					else
						timer.Remove(e:EntIndex().."_bonuslights")
						for k ,v in pairs(e.reels) do
							if not IsValid(v) then continue end
							v:SetSkin(1)
							v.targetSkin = 1
						end
					end
				end)
			end)
		else
			e.playBounsLights = false
			timer.Remove(e:EntIndex().."_bonuslights")
			if e.reels then
				for k ,v in pairs(e.reels) do
					if not IsValid(v) then continue end
					v:SetSkin(1)
					v.targetSkin = 1
				end
			end
			e.bonusSoundPlaying = false
		end
	end
end)

net.Receive("WOL_TriggerJackpot" , function()
	local e = net.ReadEntity()
	local doWhat = net.ReadBool()
	if not IsValid(e) or not e.reels then return end
	if e.PlayJackpotSound ~= nil then
		if doWhat then
			e:PlayJackpotSound()
			e.decendingJackpotAmount = e:GetJackpot()
			e.previousJackpot = e:GetJackpot()
			for k ,v in pairs(e.reels) do
				if not IsValid(v) then continue end
				v:SetSkin(1)
				v.targetSkin = 1
			end
			timer.Simple(2.28, function()
				if not IsValid(e) or not e.reels then return end
				e.jackpotIsPlaying = true
				timer.Create(e:EntIndex().."_jackpot", 42, 1 , function()
					if not IsValid(e) then return end
					e.jackpotIsPlaying = false
					e.decendingJackpotAmount = 0
				end)
				e.playBounsLights = true
				if IsValid(e.reels[1]) then e.reels[1].targetSkin = 3; e.reels[1]:SetSkin(3) end
				if IsValid(e.reels[2]) then e.reels[2].targetSkin = 1; e.reels[2]:SetSkin(1) end
				if IsValid(e.reels[3]) then e.reels[3].targetSkin = 3; e.reels[3]:SetSkin(3) end
				local moneyTimer = e:EntIndex().."_jackpotMoney"
				timer.Create(moneyTimer, 0.348 * 2, 0, function()
					if not IsValid(e) then timer.Remove(moneyTimer) return end
					e:StopParticleEmission()
					ParticleEffectAttach("wol_money_burst01",PATTACH_POINT_FOLLOW,e,0)
				end)

				local lightsTimer = e:EntIndex().."_bonuslights"
				timer.Create(lightsTimer, 0.348, 0, function()
					if not IsValid(e) or not e.reels then timer.Remove(lightsTimer) return end
					if e.playBounsLights then
						for k ,v in pairs(e.reels) do
							if not IsValid(v) then continue end
							if v:GetSkin() ~= 1 then
								v:SetSkin(1)
								v.targetSkin = 1
							else
								v:SetSkin(3)
								v.targetSkin = 3
							end
						end
					else
						timer.Remove(lightsTimer)
						for k ,v in pairs(e.reels) do
							if not IsValid(v) then continue end
							v:SetSkin(1)
							v.targetSkin = 1
						end
					end
				end)
			end)
		else
			e.playBounsLights = false
			timer.Remove(e:EntIndex().."_bonuslights")
			timer.Remove(e:EntIndex().."_jackpotMoney")
			for k ,v in pairs(e.reels) do
				v:SetSkin(1)
				v.targetSkin = 1
			end
			e.bonusSoundPlaying = false
			e.jackpotIsPlaying = false
		end
	end
end)
