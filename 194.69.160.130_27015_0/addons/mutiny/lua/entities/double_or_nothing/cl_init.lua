-- oink.industries
-- lua source: addons/mutiny/lua/entities/double_or_nothing/cl_init.lua
include("shared.lua")
include('entities/double_or_nothing/bdon_config.lua')

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local EntEyeAngles = EntMeta.EyeAngles
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local screenOverlay = Material( "materials/bluesdoubleornothing/screen_overlay.png" )
local screenBackground = Material( "materials/bluesdoubleornothing/screen_background.png" )
local startMaterial = Material("materials/bluesdoubleornothing/start.png")
local cashoutMaterial = Material("materials/bluesdoubleornothing/cashout.png")
local jackpotMaterial = Material("materials/bluesdoubleornothing/jackpot.png")
local bsodMaterial = Material("materials/bluesdoubleornothing/bsod.png")

local numberMaterials = {}
for i = 0 , 10 do
	numberMaterials[i] = Material("materials/bluesdoubleornothing/x"..i..".png")
end

local lowEndColor = Color(130,130,210)
local highEndColor = Color(255,58,58)

local colWhite = Color(255,255,255,255)
local colShadow = Color(60,60,60,255)
local colGreen = Color(83,255,136)
local colGreenDark = Color(83 * 0.6,255 * 0.6,136 * 0.6)
local colStartBlue = Color(83,192,255)
local colBustDark = Color(160,0,0)
local colBustBright = Color(255,0,0)
local colBustNum = Color(255,90,90)
local colGold = Color(255,215,100)
local colGoldDark = Color(255 * 0.6,215 * 0.6, 100)

local lerpColorScratch = Color(0,0,0,0)

local function LerpColor(t, col1, col2)
	local newCol = lerpColorScratch

	newCol.r = Lerp(t, col1.r, col2.r)
	newCol.g = Lerp(t, col1.g, col2.g)
	newCol.b = Lerp(t, col1.b, col2.b)
	newCol.a = Lerp(t, col1.a, col2.a)

	return newCol
end

surface.CreateFont( "BDON_SMALL", {
	font = "Roboto",
	extended = false,
	size = 50,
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

surface.CreateFont( "BDON_MEDIAM", {
	font = "Roboto",
	extended = false,
	size = 85,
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

surface.CreateFont( "BDON_LARGE", {
	font = "Roboto",
	extended = false,
	size = 150,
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

local surface = surface
local CurTime = CurTime
local math = math
local Color = Color
local draw = draw
local FrameTime = FrameTime
local oldLocalPlayer = LocalPlayer
local LocalPlayer = LocalPlayer
local Matrix = Matrix

if isfunction(LocalPlayer) and LocalPlayer():IsValid() then
	LocalPlayer = LocalPlayer()
end

hook.Add("InitPostEntity", "bdon:setuplocalplayer", function()
	LocalPlayer = oldLocalPlayer()
end)

local screenDisabled = false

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
	commaCache[amount] = formatted
	return formatted
end

local prefixedCache = {}

local function prefixed_value(amount)
	local cached = prefixedCache[amount]
	if cached then return cached end
	cached = BDON_CONFIG.CurrenyPrefix..comma_value(amount)
	prefixedCache[amount] = cached
	return cached
end

local costTextCache = {}

local function getUserText(ent, name, interactTime)
	if interactTime < 0 then interactTime = 0 end
	if ent.cachedUserText and ent.cachedUserName == name and ent.cachedUserTime == interactTime then
		return ent.cachedUserText
	end
	local text = "Current User : "..name
	if interactTime > 0 then
		text = text.." ("..math.abs(interactTime)..")"
	end
	ent.cachedUserName = name
	ent.cachedUserTime = interactTime
	ent.cachedUserText = text
	return text
end

function ENT:Initialize()
	self.screenMaterial = CreateMaterial("bdn_machinescreenmat_"..self:EntIndex(), "UnlitGeneric", {})
	self.renderTarget = GetRenderTarget("bdn_machinescreen_"..self:EntIndex(), 2048, 2048, false)
	self.color = Color(math.random(0, 255), math.random(0, 255), math.random(0, 255))

	self.ScreenZoom = 1
	self.ScreenRotation = 0
	self.textRotation = 0

	self.cashOutSelected = false

	self.jackpotFrame = 0

	self.overrideGlitchMulti = false
	self.glitchMulti = 0

	self.screenMaterial:SetTexture('$basetexture', self.renderTarget)
	self.screenMaterialName = "!bdn_machinescreenmat_"..self:EntIndex()
end

local jackpotFrames = {}

jackpotFrames[1] = function(ScrW, ScrH, ent)
	ent.ScreenZoom = 1

	surface.SetDrawColor(colWhite)
	surface.SetMaterial(bsodMaterial)
	surface.DrawTexturedRect(0, 0, ScrW, ScrH)
end

jackpotFrames[2] = function(ScrW, ScrH)
	draw.SimpleText("Don't Worry", "BDON_MEDIAM", ScrW/2 + 5, ScrH / 2 + 5, colShadow, 1, 0)
	draw.SimpleText("Don't Worry", "BDON_MEDIAM", ScrW/2, ScrH / 2, colWhite, 1, 0)
end

jackpotFrames[3] = function(ScrW, ScrH)
	draw.SimpleText("This isnt a glitch", "BDON_MEDIAM", ScrW/2 + 5, ScrH / 2 + 5, colShadow, 1, 0)
	draw.SimpleText("This isnt a glitch", "BDON_MEDIAM", ScrW/2, ScrH / 2, colWhite, 1, 0)
end

jackpotFrames[4] = function(ScrW, ScrH)
	draw.SimpleText("I have something", "BDON_MEDIAM", ScrW/2 + 5, ScrH / 2 + 5, colShadow, 1, 0)
	draw.SimpleText("I have something", "BDON_MEDIAM", ScrW/2, ScrH / 2, colWhite, 1, 0)

	draw.SimpleText("to tell you", "BDON_MEDIAM", ScrW/2 + 5, ScrH / 2 + 5 + 75, colShadow, 1, 0)
	draw.SimpleText("to tell you", "BDON_MEDIAM", ScrW/2, ScrH / 2 + 75, colWhite, 1, 0)
end

jackpotFrames[5] = function(ScrW, ScrH, ent)
	draw.SimpleText("Something important", "BDON_MEDIAM", ScrW/2 + 5, ScrH / 2 + 5, colShadow, 1, 0)
	draw.SimpleText("Something important", "BDON_MEDIAM", ScrW/2, ScrH / 2, colWhite, 1, 0)
end

jackpotFrames[6] = function(ScrW, ScrH, ent)
	draw.SimpleText("Congratulations", "BDON_MEDIAM", ScrW/2 + 5, ScrH / 2 + 5, colShadow, 1, 0)
	draw.SimpleText("Congratulations", "BDON_MEDIAM", ScrW/2, ScrH / 2, colWhite, 1, 0)

	draw.SimpleText(ent:GetUserName(), "BDON_MEDIAM", ScrW/2 + 5, ScrH / 2 + 5 + 75, colShadow, 1, 0)
	draw.SimpleText(ent:GetUserName(), "BDON_MEDIAM", ScrW/2, ScrH / 2 + 75, colWhite, 1, 0)
end

jackpotFrames[7] = function(ScrW, ScrH, ent)
	draw.SimpleText("You've just", "BDON_MEDIAM", ScrW/2 + 5, ScrH / 2 + 5, colShadow, 1, 0)
	draw.SimpleText("You've just", "BDON_MEDIAM", ScrW/2, ScrH / 2, colWhite, 1, 0)

	draw.SimpleText("won the...", "BDON_MEDIAM", ScrW/2 + 5, ScrH / 2 + 5 + 75, colShadow, 1, 0)
	draw.SimpleText("won the...", "BDON_MEDIAM", ScrW/2, ScrH / 2 + 75, colWhite, 1, 0)
end

jackpotFrames[8] = function(ScrW, ScrH, ent)
	surface.SetDrawColor(LerpColor(math.sin((CurTime() * 22) + 1) / 2,colGold, colGoldDark))
	surface.SetMaterial(screenBackground)
	surface.DrawTexturedRectRotated(ScrW /2, ScrH /2 , 2350, 2350, (CurTime() * 60) % 360)

	surface.SetDrawColor(colWhite)
	surface.SetMaterial(jackpotMaterial)
	surface.DrawTexturedRectRotated(ScrW/2, ScrH/2, 1024 * 1.5, 512 * 1.5, ent.textRotation)

	surface.SetDrawColor(colWhite)
	surface.SetMaterial(screenOverlay)
	surface.DrawTexturedRect(0 - 50, 0 - 50, ScrW + 100, ScrH + 100)
end

jackpotFrames[9] = function(ScrW, ScrH, ent)
	surface.SetDrawColor(LerpColor(math.sin((CurTime() * 22) + 1) / 2,colGold, colGoldDark))
	surface.SetMaterial(screenBackground)
	surface.DrawTexturedRectRotated(ScrW /2, ScrH /2 , 2350, 2350, (CurTime() * 60) % 360)

	surface.SetDrawColor(colWhite)
	surface.SetMaterial(jackpotMaterial)
	surface.DrawTexturedRectRotated(ScrW/2, ScrH/2, 1024 * 1.5, 512 * 1.5, ent.textRotation)

	draw.SimpleText("YOUR PRIZE", "BDON_LARGE", ScrW/2 + 5, 450 + 5 - 30, colShadow, 1, 0)
	draw.SimpleText("YOUR PRIZE", "BDON_LARGE", ScrW/2, 450 - 30, colWhite, 1, 0)

	draw.SimpleText(prefixed_value(ent:GetJackpot()), "BDON_LARGE", ScrW/2 + 5, 450 + 5 + 75, colShadow, 1, 0)
	draw.SimpleText(prefixed_value(ent:GetJackpot()), "BDON_LARGE", ScrW/2, 450 + 75, colWhite, 1, 0)

	surface.SetDrawColor(colWhite)
	surface.SetMaterial(screenOverlay)
	surface.DrawTexturedRect(0 - 50, 0 - 50, ScrW + 100, ScrH + 100)
end

jackpotFrames[10] = function(ScrW, ScrH, ent)
	surface.SetDrawColor(LerpColor(math.sin((CurTime() * 22) + 1) / 2,colGold, colGoldDark))
	surface.SetMaterial(screenBackground)
	surface.DrawTexturedRectRotated(ScrW /2, ScrH /2 , 2350, 2350, (CurTime() * 60) % 360)

	surface.SetDrawColor(colWhite)
	surface.SetMaterial(jackpotMaterial)
	surface.DrawTexturedRectRotated(ScrW/2, ScrH/2, 1024 * 1.5, 512 * 1.5, ent.textRotation)

	draw.SimpleText("YOUR PRIZE", "BDON_LARGE", ScrW/2 + 5, 450 + 5 - 30, colShadow, 1, 0)
	draw.SimpleText("YOUR PRIZE", "BDON_LARGE", ScrW/2, 450 - 30, colWhite, 1, 0)

	local prizeLerpValue = math.Clamp((ent.jackpotCountdown - CurTime()) / 13.97, 0, 1)

	local prizeValue = math.floor(Lerp(1 - prizeLerpValue, ent:GetJackpot(), 0))

	draw.SimpleText(prefixed_value(prizeValue), "BDON_LARGE", ScrW/2 + 5, 450 + 5 + 75, colShadow, 1, 0)
	draw.SimpleText(prefixed_value(prizeValue), "BDON_LARGE", ScrW/2, 450 + 75, colWhite, 1, 0)

	surface.SetDrawColor(colWhite)
	surface.SetMaterial(screenOverlay)
	surface.DrawTexturedRect(0 - 50, 0 - 50, ScrW + 100, ScrH + 100)
end

function ENT:DrawScreen(ScrW, ScrH)
	local multiplier = self:GetMultiplier()

	if self.jackpotFrame ~= 0 then
		jackpotFrames[self.jackpotFrame](ScrW, ScrH, self)
		return
	end

	local curTime = CurTime()
	local entIndex = self:EntIndex()
	local cashOutAmount = self:GetCashOutAmount()

	if cashOutAmount > 0 then
		surface.SetDrawColor(LerpColor(math.sin((curTime * 8) + 1) / 2,colGreen, colGreenDark))
		surface.SetMaterial(screenBackground)
		surface.DrawTexturedRectRotated(ScrW /2, ScrH /2 , 2350, 2350, (curTime * 10) % 360)

		surface.SetDrawColor(colWhite)
		surface.SetMaterial(cashoutMaterial)
		surface.DrawTexturedRectRotated(ScrW/2, ScrH/2, 1024 * 1.3, 512 * 1.3, self.textRotation)

		draw.SimpleText("YOU WON!", "BDON_LARGE", ScrW/2 + 5, 350 + 5 - 30, colShadow, 1, 0)
		draw.SimpleText("YOU WON!", "BDON_LARGE", ScrW/2, 350 - 30, colWhite, 1, 0)

		local cashOutText = prefixed_value(cashOutAmount)
		draw.SimpleText(cashOutText, "BDON_LARGE", ScrW/2 + 5, 350 + 5 + 75, colShadow, 1, 0)
		draw.SimpleText(cashOutText, "BDON_LARGE", ScrW/2, 350 + 75, colWhite, 1, 0)

		local textToDisplay = getUserText(self, self:GetUserName(), math.ceil((self:GetUserLastInteract() + 30) - curTime))
		draw.SimpleText(textToDisplay, "BDON_SMALL", ScrW /2, ScrH - 75, colWhite, 1, 0)

		surface.SetDrawColor(colWhite)
		surface.SetMaterial(screenOverlay)
		surface.DrawTexturedRect(0, 0, ScrW, ScrH)

		return
	end

	if self:GetGameStarted() == false then
		surface.SetDrawColor(LerpColor(math.sin((curTime * 3) + 1) / 2,colGreen, colStartBlue))
		surface.SetMaterial(screenBackground)
		surface.DrawTexturedRectRotated(ScrW /2, ScrH /2 , 2350, 2350, (curTime * 10) % 360)

		surface.SetDrawColor(colWhite)
		surface.SetMaterial(startMaterial)
		surface.DrawTexturedRectRotated(ScrW/2, ScrH/2, 1150, 512, self.textRotation)

		local costToPlay = (PlayerCasinoSettings[entIndex] and PlayerCasinoSettings[entIndex].CostToPlay) or 5000

		local costText = costTextCache[costToPlay]
		if not costText then
			costText = prefixed_value(costToPlay).." PER GAME"
			costTextCache[costToPlay] = costText
		end
		draw.SimpleText(costText, "BDON_LARGE", ScrW/2 + 5, 350 + 5, colShadow, 1, 0)
		draw.SimpleText(costText, "BDON_LARGE", ScrW/2, 350, colWhite, 1, 0)

		draw.SimpleText("Reach X10 for the Jackpot!", "BDON_MEDIAM", ScrW/2 + 5, ScrH - 450 + 5, colShadow, 1, 0)
		draw.SimpleText("Reach X10 for the Jackpot!", "BDON_MEDIAM", ScrW/2, ScrH - 450, colWhite, 1, 0)

		local jackpotText = prefixed_value(self:GetJackpot())
		draw.SimpleText(jackpotText, "BDON_MEDIAM", ScrW/2 + 5, ScrH - 450 + 5 + 75, colShadow, 1, 0)
		draw.SimpleText(jackpotText, "BDON_MEDIAM", ScrW/2, ScrH - 450 + 75, colWhite, 1, 0)

		local textToDisplay = getUserText(self, self:GetUserName(), math.ceil((self:GetUserLastInteract() + 30) - curTime))
		draw.SimpleText(textToDisplay, "BDON_SMALL", ScrW /2, ScrH - 75, colWhite, 1, 0)

		surface.SetDrawColor(colWhite)
		surface.SetMaterial(screenOverlay)
		surface.DrawTexturedRect(0, 0, ScrW, ScrH)

		return
	end

	if multiplier ~= 0 then
		surface.SetDrawColor(LerpColor(multiplier/10, lowEndColor, highEndColor))
		surface.SetMaterial(screenBackground)
		surface.DrawTexturedRectRotated(ScrW /2, ScrH /2 , 2350, 2350, (curTime * multiplier * 10) % 360)
	else
		surface.SetDrawColor(LerpColor(math.sin((curTime * 10) + 1) / 2, colBustDark, colBustBright))
		surface.SetMaterial(screenBackground)
		surface.DrawTexturedRectRotated(ScrW /2, ScrH /2 , 2350, 2350, (curTime * 10) % 360)
	end

	if multiplier ~= 0 then

		surface.SetDrawColor(LerpColor(1 - (multiplier/10), lowEndColor, highEndColor))
		surface.SetMaterial(numberMaterials[multiplier])
		surface.DrawTexturedRectRotated(ScrW/2, ScrH/2, 1024, 1024, self.textRotation)
	else
		surface.SetDrawColor(colBustNum)
		surface.SetMaterial(numberMaterials[0])
		surface.DrawTexturedRectRotated(ScrW/2, ScrH/2, 1024, 512, self.textRotation)
	end

    local costToPlay = (PlayerCasinoSettings[entIndex] and PlayerCasinoSettings[entIndex].CostToPlay) or 5000

	local bet = costToPlay

	for i = 1 , multiplier - 1 do
		bet = bet * 2
	end

	local betText = prefixed_value(bet)
	draw.SimpleText(betText, "BDON_LARGE", ScrW/2 + 5, 350 + 5, colShadow, 1, 0)
	draw.SimpleText(betText, "BDON_LARGE", ScrW/2, 350, colWhite, 1, 0)

	local textToDisplay = getUserText(self, self:GetUserName(), math.ceil((self:GetUserLastInteract() + 30) - curTime))
	draw.SimpleText(textToDisplay, "BDON_SMALL", ScrW /2, ScrH - 75, colWhite, 1, 0)

	surface.SetDrawColor(colWhite)
	surface.SetMaterial(screenOverlay)
	surface.DrawTexturedRect(0, 0, ScrW, ScrH)
end

local buttonMins = Vector(-17.147301, 1.431691, 27.852707)
local buttonMaxs = Vector(-13.100795, 11.520778, 31.899216)

function ENT:CheckSelectedButton()

	if VecDistToSqr(EntGetPos(self), EntGetPos(LocalPlayer)) > 22500 then return end

	local origin = LocalPlayer:EyePos()
	local direction = EntEyeAngles(LocalPlayer):Forward()
	local selfAng = EntGetAngles(self)
	local planePosition = EntGetPos(self) + (selfAng:Up() * 30) + (selfAng:Forward() * -15)
	local planeNormal = self:GetUp() - self:GetForward()
	planeNormal:Normalize()

	local hitPos = util.IntersectRayWithPlane(origin, direction, planePosition, planeNormal)

	if hitPos == nil then return end

	local localPosition = self:WorldToLocal(hitPos)

	local inBox = localPosition:WithinAABox(buttonMins, buttonMaxs)

	if self.cashOutSelected ~= inBox then
		net.Start("bdn:setselectedbutton")
		net.WriteEntity(self)
		net.WriteBool(inBox)
		net.SendToServer()
	end

	self.cashOutSelected = inBox
end

local screenX = 1024 + 128
local screenY = 2048

local xShake = 0
local yShake = 0

local screenMatrix = Matrix()
local translationVec = Vector()
local scaleVec = Vector(1, 1, 1)

function ENT:Draw()

	if VecDistToSqr(EntGetPos(self), EntGetPos(LocalPlayer)) < 640000 and not screenDisabled then

		if RealTime() >= (self.nextRTUpdate or 0) then
			self.nextRTUpdate = RealTime() + (1 / 30)

			local multiplier = self:GetMultiplier()
			local ft = FrameTime()

			self.ScreenZoom = Lerp((10 - multiplier) * ft, self.ScreenZoom, 1)
			self.textRotation = Lerp((10 - multiplier) * ft, self.textRotation, 0)

			if self.overrideGlitchMulti then
				self.ScreenZoom = Lerp(3 * ft, self.ScreenZoom, 1)
				self.textRotation = Lerp(3 * ft, self.textRotation, 0)
			end

			xShake = 0
			yShake = 0

			local mat = screenMatrix
			mat:Identity()
			if self.ScreenZoom > 1 then
				if multiplier > 3 and not self.overrideGlitchMulti then
					xShake = Lerp((self.ScreenZoom - 1) / 2.5, 0, math.random(-75, 75))
					yShake = Lerp((self.ScreenZoom - 1) / 2.5, 0, math.random(-75, 75))
				else
					xShake = Lerp(((self.ScreenZoom - 1) * self.glitchMulti) / 2.5, 0, math.random(-75, 75))
					yShake = Lerp(((self.ScreenZoom - 1) * self.glitchMulti) / 2.5, 0, math.random(-75, 75))
				end

				translationVec:SetUnpacked(((0 + (self.ScreenZoom * (screenX/2))) - (screenX / 2) + xShake) * -1, ((0 + (self.ScreenZoom * (screenY/2))) - (screenY / 2) + yShake) * -1, 0)
				mat:SetTranslation(translationVec)
				scaleVec:SetUnpacked(self.ScreenZoom, self.ScreenZoom, self.ScreenZoom)
				mat:Scale(scaleVec)
			end

			render.PushRenderTarget(self.renderTarget)
				render.Clear(0,0,0,255, true, true)
				render.OverrideAlphaWriteEnable(true, true)
				cam.Start2D()
					cam.PushModelMatrix(mat)
						self:DrawScreen(screenX, screenY)
					cam.PopModelMatrix()
				cam.End2D()
			render.PopRenderTarget()
		end

		self:SetSubMaterial(3, self.screenMaterialName)

		self:CheckSelectedButton()
	end

	self:DrawModel()
end

function ENT:Think()
	if self.inJackpot then
		self:JackpotThink()
	end
end

function ENT:JackpotThink()

end

local jackpotTimers = {
	{timer = 3.69, func = function() end},
	{timer = 5.76, func = function() end},
	{timer = 7.61, func = function() end},
	{timer = 9.48, func = function() end},
	{timer = 11.35, func = function() end},
	{timer = 13.21, func = function() end},
	{timer = 15.09, func = function(ent)
		ent.glitchMulti = 2
		timer.Create("jackpot_bounce_"..ent:EntIndex(), 468.75 / 1000, 0, function()
			ent.ScreenZoom = (1 + (3 / 4))
			ent.textRotation = math.random( -3 * 4, 3 * 4)
		end)
	end},
	{timer = 30.09, func = function(ent) ent.glitchMulti = 1 end},
	{timer = 45.09, func = function(ent)
		ent.jackpotCountdown = CurTime() + 13.97
	end},
	{timer = 58, noframeAdvance = true, func = function(ent)
		timer.Destroy("jackpot_bounce_"..ent:EntIndex())
	end},
	{timer = 59, func = function(ent)
		ent.jackpotFrame = 0
		ent.overrideGlitchMulti = false
	end},
}

function ENT:PlayJackpot()

	self.jackpotStartTime = CurTime()

	self.jackpotFrame = 1
	self.overrideGlitchMulti = true

	self.overrideGlitchMulti = true
	self.glitchMulti = 2

	self:EmitSound("bdon_jackpot")

	for k, v in pairs(jackpotTimers) do
		timer.Simple(v.timer, function()
			if not v.noframeAdvance then
				self.jackpotFrame = self.jackpotFrame + 1
			end
			v.func(self)
		end)
	end
end

net.Receive("bdon:updateScreenEffect",function()
	local e = net.ReadEntity()
	local power = net.ReadFloat()

	if e == nil or not e:IsValid() or not e.GetMultiplier then return end

	local mult = e:GetMultiplier() or 0
	if power < 1 then power = (1 + (mult / 4)) end
	e.ScreenZoom = power
	e.textRotation = math.random( math.min(-3 * mult, 0), math.max(3 * mult, 0))
end)

net.Receive("bdn:winninginfo", function()
	local winAmount = net.ReadInt(32)
end)

net.Receive("bdn:beginjackpot", function()
	local e = net.ReadEntity()
	if e == nil or not e:IsValid() then return end

	e:PlayJackpot()
end)

net.Receive("bdn:jackpotinfo", function()
	local ply = net.ReadEntity()
	local amount = net.ReadDouble()

	if amount > 1000000 then

	MutinyChat.AddText("Double or Nothing", Color(255,255,255), "", Color(255,0,255), ply:Name(), Color(255,255,255), " just won ", Color(255,0,255), BDON_CONFIG.CurrenyPrefix..comma_value(amount), Color(255,255,255), " on ", Color(0,255,0), "Double ", Color(255,255,255), "Or ", Color(255,0,0), "Nothing!")
	end
end)

sound.Add( {
	name = "bdon_jackpot",
	channel = CHAN_AUTO,
	volume = 1.0,
	level = 75 * BDON_CONFIG.Volume,
	pitch = {100},
	sound = "doubleornothing/jackpot.mp3"
} )

util.PrecacheSound("doubleornothing/jackpot.mp3")
util.PrecacheSound("bdon_jackpot")

concommand.Add("bdor_disable_screens", function()
	screenDisabled = true
end)

concommand.Add("bdor_enable_screens", function()
	screenDisabled = false
end)
