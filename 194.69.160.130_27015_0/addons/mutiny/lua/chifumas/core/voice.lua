-- oink.industries
-- lua source: addons/mutiny/lua/chifumas/core/voice.lua
local draw_RoundedBox = draw.RoundedBox
local draw_RoundedBoxEx = draw.RoundedBoxEx
local draw_SimpleText = draw.SimpleText
local surface_SetDrawColor = surface.SetDrawColor
local surface_DrawRect = surface.DrawRect
local math_Round = math.Round
local RealTime = RealTime

MutinyHUD.Voice = MutinyHUD.Voice or {}
local V = MutinyHUD.Voice
V.rows = V.rows or {}
V.order = V.order or {}
V.pool = V.pool or {}
local voices = V.rows
local order = V.order
local pool = V.pool

local blur = Material("pp/blurscreen")
local wash = Material("gui/gradient_up")
local mutinyRadioIcon = Material("icon16/transmit.png", "smooth mips")
local mutinyGangRadioIcon = Material("icon16/group.png", "smooth mips")
local mutinyRadioColor = Color(64, 170, 255)
local mutinyGangRadioColor = Color(255, 176, 64)

local PANEL_W, PANEL_H = 200, 52
local ENTER, LEAVE, COLLAPSE, COLLAPSE_DELAY, REJOIN = 0.26, 0.18, 0.24, 0.08, 0.16
local SLIDE = 28
local SEGMENTS = 16
local POOL_MAX = 6

local voice_ss = ScrH() / 1080
local lastBlurFrame = -1
local plateColor = Color(13, 13, 13, 220)
local wellColor = Color(0, 0, 0, 110)
local wellLit = Color(0, 0, 0, 0)
local shadowColor = Color(0, 0, 0, 200)
local nickColor = Color(255, 255, 255)
local mutedJob = Color(150, 150, 150)
local meterTrack = Color(255, 255, 255, 24)
local meterNormal = Color(88, 209, 187)
local meterLoud = Color(242, 188, 91)
local meterPeak = Color(255, 255, 255, 220)
local meterLogRange = math.log(41)
local round8, round6
local talkerLookAt, talkerCamPos

local function OutQuart(t)
	t = 1 - t
	return 1 - t * t * t * t
end

local function Tween(tw, now)
	local p = tw.d > 0 and (now - tw.t) / tw.d or 1
	if p <= 0 then return tw.a, false end
	if p >= 1 then return tw.b, true end
	return tw.a + (tw.b - tw.a) * OutQuart(p), false
end

local function Retarget(tw, to, dur, now, delay)
	tw.a = Tween(tw, now)
	tw.b = to
	tw.t = now + (delay or 0)
	tw.d = dur
end

local function VoiceScale()
	local state = MutinyHUD.Get("chifumas.voicelist")
	return voice_ss * (state and state.scale or 1)
end

local function VoiceFont(size)
	return "JobCreator:" .. math.Clamp(math_Round(size * VoiceScale()), 6, 100)
end

local function RefreshVoiceMetrics()
	voice_ss = ScrH() / 1080

	local ss = VoiceScale()

	round8 = math_Round(8 * ss)
	round6 = math_Round(6 * ss)
end

local function RelayoutVoices()
	for _, voice in pairs(voices) do
		if IsValid(voice) and voice.ApplyScale then
			voice:ApplyScale()
		end
	end

	for i = 1, #pool do
		if IsValid(pool[i]) then pool[i]:ApplyScale() end
	end
end

RefreshVoiceMetrics()

local function DrawBlur(panel, x, y, w, h)
	if blur:GetFloat("$blur") ~= 3 then
		blur:SetFloat("$blur", 3)
		blur:Recompute()
	end

	if lastBlurFrame ~= FrameNumber() then
		render.UpdateScreenEffectTexture()
		lastBlurFrame = FrameNumber()
	end

	surface.SetDrawColor(255, 255, 255)
	surface.SetMaterial(blur)

	local scrX, scrY = panel:LocalToScreen(0, 0)
	render.SetScissorRect(scrX + x, scrY + y, scrX + x + w, scrY + y + h, true)
	surface.DrawTexturedRect(-scrX, -scrY, ScrW(), ScrH())
	render.SetScissorRect(0, 0, 0, 0, false)
end

local function ShadowText(text, font, x, y, col)
	draw_SimpleText(text, font, x + 1, y + 1, shadowColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw_SimpleText(text, font, x, y, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
end

local function Metrics(w, h, ss)
	local bar = math.max(1, math_Round(2 * ss))
	local inset = math_Round(6 * ss)
	local well = h - bar - inset * 2
	local textX = inset + well + math_Round(10 * ss)
	local meterW = math.max(1, w - textX - math_Round(10 * ss))
	local meterH = math.max(2, math_Round(4 * ss))
	local meterY = h - bar - math_Round(5 * ss) - meterH
	return bar, inset, well, textX, meterW, meterH, meterY
end

local function DrawMeter(x, y, w, h, vol, peak, ss)
	if SEGMENTS <= 0 then
		local radius = math.max(1, math.floor(h / 2))
		draw_RoundedBox(radius, x, y, w, h, meterTrack)
		local fill = math_Round(w * vol)
		if fill > 0 then
			draw_RoundedBox(math.min(radius, math.floor(fill / 2)), x, y, fill, h, vol >= 0.9 and meterLoud or meterNormal)
		end
		if peak > 0.01 then
			local peakW = math.max(1, math_Round(ss))
			draw_RoundedBox(0, x + math.min(w - peakW, math_Round(w * peak)), y - 1, peakW, h + 2, meterPeak)
		end
		return
	end

	local gap = math.max(1, math_Round(ss))
	local step = (w + gap) / SEGMENTS
	local lit = vol * SEGMENTS
	local peakSeg = peak > 0.01 and math.min(SEGMENTS - 1, math.floor(peak * SEGMENTS)) or -1
	local hot = SEGMENTS * 0.75

	for i = 0, SEGMENTS - 1 do
		local sx = x + math_Round(i * step)
		local sw = x + math_Round((i + 1) * step) - gap - sx
		local f = lit - i
		local c = i >= hot and meterLoud or meterNormal

		if f >= 1 then
			surface_SetDrawColor(c.r, c.g, c.b, 255)
			surface_DrawRect(sx, y, sw, h)
		else
			if i == peakSeg then
				surface_SetDrawColor(meterPeak.r, meterPeak.g, meterPeak.b, meterPeak.a)
			else
				surface_SetDrawColor(meterTrack.r, meterTrack.g, meterTrack.b, meterTrack.a)
			end
			surface_DrawRect(sx, y, sw, h)
			if f > 0 then
				surface_SetDrawColor(c.r, c.g, c.b, 255 * f)
				surface_DrawRect(sx, y, sw, h)
			end
		end
	end
end

local PANEL = {}
PANEL.MeterVersion = 2026120701

function PANEL:Init()
	self.TalkerModel = vgui.Create("DModelPanel", self)
	self.TalkerModel.LayoutEntity = function() return end

	if not talkerLookAt then
		self.TalkerModel:SetModel("models/gman_high.mdl")

		if IsValid(self.TalkerModel.Entity) then
			local eyepos = self.TalkerModel.Entity:GetBonePosition(self.TalkerModel.Entity:LookupBone("ValveBiped.Bip01_Head1"))
			eyepos:Add(Vector(0, 0, -2))

			talkerLookAt = eyepos
			talkerCamPos = eyepos - Vector(-17, 3, -2)
		end
	end

	if talkerLookAt then
		self.TalkerModel:SetLookAt(talkerLookAt)
		self.TalkerModel:SetCamPos(talkerCamPos)
	end

	self:SetMouseInputEnabled(false)

	self.JobColor = Color(88, 209, 187)
	self.VoiceVolume = 0
	self.VoiceLevel = 0
	self.VoicePeak = 0
	self.VoicePeakUntil = 0
	self.Nick = ""
	self.Job = ""
	self.Fade = { a = 0, b = 0, t = 0, d = 0 }
	self.Slot = { a = 0, b = 0, t = 0, d = 0 }

	self:ApplyScale()
end

function PANEL:ApplyScale()
	local ss = VoiceScale()
	local w, h = math_Round(PANEL_W * ss), math_Round(PANEL_H * ss)
	surface.SetFont(VoiceFont(16))
	local _, nickH = surface.GetTextSize("Ag")
	surface.SetFont(VoiceFont(13))
	local _, jobH = surface.GetTextSize("Ag")
	local meterSpace = math.max(2, math_Round(6 * ss)) + math.max(2, math_Round(4 * ss)) + math_Round(5 * ss) + math.max(1, math_Round(2 * ss))
	h = math.max(h, nickH + jobH + meterSpace)
	local _, inset, well = Metrics(w, h, ss)

	if IsValid(self.TalkerModel) then
		self.TalkerModel:SetSize(well, well)
		self.TalkerModel:SetPos(inset, inset)
	end

	self:SetSize(w, h)
	self.TextKey = nil
	self.LayX = nil
end

function PANEL:BuildText(w, ss)
	local _, _, _, _, meterW = Metrics(w, self:GetTall(), ss)
	local budget = math.max(10, meterW)

	self.NickFont = VoiceFont(16)
	self.JobFont = VoiceFont(13)
	self.NickText = MutinyHUD.TrimTo(self.Nick, self.NickFont, budget)
	self.JobText = MutinyHUD.TrimTo(self.Job, self.JobFont, budget)

	surface.SetFont(self.NickFont)
	local _, nickH = surface.GetTextSize("Ag")
	surface.SetFont(self.JobFont)
	local _, jobH = surface.GetTextSize("Ag")

	self.NickH, self.JobH = nickH, jobH
	self.TextKey = w
end

function PANEL:Setup(ply)
	self.Talker = ply

	local model = ply:GetModel()

	if util.IsValidModel(model) then
		self.TalkerModel:SetModel(model)
		self.Model = model
	else
		self.TalkerModel:SetModel("")
		self.Model = ""
	end

	self.Nick = ply:Nick() or ""
	self.Job = ply:getDarkRPVar("job") or "Unknown"

	local teamColor = team.GetColor(ply:Team())
	if teamColor.r == 88 and teamColor.g == 209 and teamColor.b == 187 then
		self.JobColor = mutedJob
	else
		self.JobColor = teamColor
	end

	self.VoiceVolume, self.VoiceLevel, self.VoicePeak, self.VoicePeakUntil = 0, 0, 0, 0
	self.TextKey = nil
	self.LayX, self.LayY, self.LayA = nil, nil, nil
	self.Leaving = nil

	local now = RealTime()
	self.Fade.a, self.Fade.b, self.Fade.d = 0, 0, 0
	self.Slot.a, self.Slot.b, self.Slot.d = 0, 0, 0
	Retarget(self.Fade, 1, ENTER, now)
	Retarget(self.Slot, 1, ENTER, now)
end

function PANEL:Leave(now)
	if self.Leaving then return end
	self.Leaving = true
	Retarget(self.Fade, 0, LEAVE, now)
	Retarget(self.Slot, 0, COLLAPSE, now, COLLAPSE_DELAY)
end

function PANEL:Rejoin(now)
	if not self.Leaving then return end
	self.Leaving = nil
	Retarget(self.Fade, 1, REJOIN, now)
	Retarget(self.Slot, 1, REJOIN, now)
end

function PANEL:UpdateVoiceLevel(volume, dt, now)
	volume = math.Clamp(tonumber(volume) or 0, 0, 1)
	dt = math.Clamp(dt, 0, 0.1)
	local target = math.log(1 + volume * 40) / meterLogRange
	local rate = target > self.VoiceLevel and 32 or 9
	self.VoiceVolume = volume
	self.VoiceLevel = Lerp(1 - math.exp(-dt * rate), self.VoiceLevel, target)
	if self.VoiceLevel < 0.001 then self.VoiceLevel = 0 end

	if self.VoiceLevel >= self.VoicePeak then
		self.VoicePeak = self.VoiceLevel
		self.VoicePeakUntil = now + 0.35
	elseif now > self.VoicePeakUntil then
		self.VoicePeak = math.max(self.VoiceLevel, self.VoicePeak - dt * 0.65)
	end
end

function PANEL:Paint(w, h)
	local ply = self.Talker
	if not IsValid(ply) then return end

	local ss = VoiceScale()
	local col = self.JobColor
	local bar, inset, well, textX, meterW, meterH, meterY = Metrics(w, h, ss)

	self:UpdateVoiceLevel(self.Leaving and 0 or ply:VoiceVolume(), FrameTime(), RealTime())
	local vol = self.VoiceLevel

	DrawBlur(self, 0, 0, w, h)

	surface.SetDrawColor(col.r, col.g, col.b, 40 + vol * 90)
	surface.SetMaterial(wash)
	surface.DrawTexturedRectUV(0, 0, w, h, 0, 0.004, 1, 0.996)

	draw_RoundedBoxEx(round8, 0, 0, w, h, plateColor, true, true, false, false)
	draw_RoundedBox(0, 0, h - bar, w, bar, col)
	draw_RoundedBox(round6, inset, inset, well, well, wellColor)

	if vol > 0.02 then
		wellLit.r, wellLit.g, wellLit.b, wellLit.a = col.r, col.g, col.b, 70 * vol
		draw_RoundedBox(round6, inset, inset, well, well, wellLit)
	end

	local radio = MutinyRadio and MutinyRadio.Talking and MutinyRadio.Talking[ply]
	local onair = radio ~= nil
	if IsValid(self.TalkerModel) and self.TalkerModel:IsVisible() == onair then
		self.TalkerModel:SetVisible(not onair)
	end
	if onair then
		local gang = istable(radio) and radio.channel == MutinyRadio.CH_GANG
		local radioCol = gang and mutinyGangRadioColor or mutinyRadioColor
		local s = math_Round(22 * ss)
		local off = math_Round(inset + (well - s) * 0.5)
		surface.SetMaterial(gang and mutinyGangRadioIcon or mutinyRadioIcon)
		surface.SetDrawColor(radioCol.r, radioCol.g, radioCol.b, 255)
		render.PushFilterMag(TEXFILTER.ANISOTROPIC)
		render.PushFilterMin(TEXFILTER.ANISOTROPIC)
		surface.DrawTexturedRect(off, off, s, s)
		render.PopFilterMag()
		render.PopFilterMin()
	end

	if self.TextKey ~= w then self:BuildText(w, ss) end

	local top = math_Round((meterY - math_Round(3 * ss) - self.NickH - self.JobH) / 2)
	ShadowText(self.NickText, self.NickFont, textX, top, nickColor)
	ShadowText(self.JobText, self.JobFont, textX, top + self.NickH, col)

	DrawMeter(textX, meterY, meterW, meterH, vol, self.VoicePeak, ss)
end

function PANEL:Think()
	if not self.Leaving and self.Talker ~= nil and not IsValid(self.Talker) then
		self:Leave(RealTime())
	end
end

derma.DefineControl("Chifumas_Voice", "", PANEL, "DPanel")

local function Recycle(row, index)
	if index then table.remove(order, index) end
	if voices[row.Talker] == row then voices[row.Talker] = nil end
	row.Talker = nil
	row.Leaving = nil

	if IsValid(row.TalkerModel) then row.TalkerModel:SetModel("") end

	if #pool < POOL_MAX then
		row:SetVisible(false)
		pool[#pool + 1] = row
	else
		row:Remove()
	end
end

local function Layout(list)
	if #order == 0 then return end

	local now = RealTime()
	local ss = VoiceScale()
	local gap = math_Round(8 * ss)
	local slide = SLIDE * ss
	local cursor = list:GetTall()
	local i = 1

	while i <= #order do
		local row = order[i]

		if not IsValid(row) then
			table.remove(order, i)
		else
			local fade = Tween(row.Fade, now)
			local slot, settled = Tween(row.Slot, now)

			if row.Leaving and settled and slot <= 0 then
				Recycle(row, i)
			else
				local h = row:GetTall()
				local x = math_Round((1 - fade) * slide)
				local y = math_Round(cursor - h)

				if x ~= row.LayX or y ~= row.LayY then
					row:SetPos(x, y)
					row.LayX, row.LayY = x, y
				end

				if fade ~= row.LayA then
					local a = 255 * fade
					row:SetAlpha(a)
					if IsValid(row.TalkerModel) then row.TalkerModel:SetAlpha(a) end
					row.LayA = fade
				end

				cursor = cursor - (h + gap) * slot
				i = i + 1
			end
		end
	end
end

local function AddRow(ply)
	local row
	while #pool > 0 and not IsValid(row) do
		row = table.remove(pool)
	end

	if not IsValid(row) then
		row = V.list:Add("Chifumas_Voice")
	end

	row:SetVisible(true)
	row:Setup(ply)
	voices[ply] = row
	order[#order + 1] = row
	Layout(V.list)

	return row
end

hook.Add("PlayerStartVoice", "Chifumas_Voice", function(ply)
	if not IsValid(V.list) then return end

	GAMEMODE:PlayerEndVoice(ply)

	local voice = voices[ply]

	if IsValid(voice) then
		voice:Rejoin(RealTime())
		return
	end

	if IsValid(ply) then
		AddRow(ply)
	end
end)

hook.Add("PlayerEndVoice", "Chifumas_Voice", function(ply)
	local voice = voices[ply]

	if IsValid(voice) then
		voice:Leave(RealTime())
	end
end)

local function CreateList()
	if IsValid(V.list) then return end

	local list = vgui.Create("DPanel")
	list:ParentToHUD()
	list:SetPaintBackground(false)
	list:SetMouseInputEnabled(false)
	list:NoClipping(true)
	list.Think = Layout
	V.list = list

	MutinyHUD.Resolve("chifumas.voicelist")
end

hook.Add("InitPostEntity", "Chifumas_Voice", CreateList)

do
	local element = MutinyHUD.Elements and MutinyHUD.Elements["chifumas.voicelist"]
	local oldApply = element and element.apply
	if isfunction(oldApply) then
		for i = 1, 16 do
			local name, value = debug.getupvalue(oldApply, i)
			if not name then break end
			if name == "pnl" and IsValid(value) and value ~= V.list then value:Remove() end
		end
	end
end

MutinyHUD.Bind("chifumas.voicelist", function(x, y, w, h, scale, hidden)
	RefreshVoiceMetrics()

	if IsValid(V.list) then
		local tall = ScrH() - math_Round(108 * voice_ss)
		V.list:SetSize(math_Round(PANEL_W * voice_ss * scale), tall)
		V.list:SetPos(math_Round(x), math_Round(y + h - tall))
		V.list:SetVisible(not hidden)
		V.list:SetAlpha(255 * MutinyHUD.Opacity("chifumas.voicelist"))
	end

	RelayoutVoices()
end)

hook.Add("OnScreenSizeChanged", "Chifumas_Voice_Rescale", function()
	RefreshVoiceMetrics()
	MutinyHUD.Resolve("chifumas.voicelist")
end)

timer.Create("Chifumas_VoiceClean", 10, 0, function()
	for ply in pairs(voices) do
		if not IsValid(ply) then
			GAMEMODE:PlayerEndVoice(ply)
		end
	end
end)

hook.Remove("InitPostEntity", "CreateVoiceVGUI")

if IsValid(LocalPlayer()) then
	local speaking = {}
	for ply, row in pairs(voices) do
		if IsValid(row) then row:Remove() end
		voices[ply] = nil
		if IsValid(ply) and ply:IsSpeaking() then speaking[#speaking + 1] = ply end
	end

	for i = #order, 1, -1 do
		if IsValid(order[i]) then order[i]:Remove() end
		order[i] = nil
	end

	for i = #pool, 1, -1 do
		if IsValid(pool[i]) then pool[i]:Remove() end
		pool[i] = nil
	end

	if IsValid(V.list) and V.list.Think ~= Layout then
		V.list:Remove()
		V.list = nil
	end

	CreateList()

	for _, ply in ipairs(speaking) do
		AddRow(ply)
	end
end

