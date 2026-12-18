-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/ui/notifications.lua
local Scale = FISHING.Scale
local jf = FISHING.Font
local C = FISHING.Colors

local toasts = {}
local queue = {}
local MAX_VISIBLE = 5
local BASE_Y = 120

local plateBg = Color(13, 13, 13, 220)
local plateWash = Color(255, 255, 255, 255)
local plateLine = Color(255, 255, 255, 255)
local wellCol = Color(255, 255, 255, 16)
local gradient = Material("gui/gradient")

local function CreateFishModel(model, size)
	local panel = vgui.Create("DModelPanel")
	panel:SetSize(size, size)
	panel:SetPaintedManually(true)
	panel:SetMouseInputEnabled(false)
	FISHING.SetupModelPanel(panel, model, {fov = 26, rotSpeed = 40})
	return panel
end

local function MeasureToast(data)
	local modelSlot = data.model and Scale(56) or 0

	surface.SetFont(jf(14))
	local kickerW = surface.GetTextSize(string.upper(data.kicker or ""))
	local subW = data.sub and surface.GetTextSize(data.sub) or 0
	local rightKickerW = data.right and surface.GetTextSize(string.upper(data.right.kicker or "")) or 0

	surface.SetFont(jf(20))
	local nameW = math.min(surface.GetTextSize(data.name or ""), Scale(320))
	local rightValueW = data.right and surface.GetTextSize(data.right.value or "") or 0

	local leftW = math.max(kickerW, nameW, subW)
	local rightW = math.max(rightKickerW, rightValueW)

	local w = Scale(14) + modelSlot + leftW + (rightW > 0 and (Scale(28) + rightW) or 0) + Scale(16)
	return math.Clamp(w, Scale(300), Scale(560))
end

local function Activate(data)
	local toast = {
		data = data,
		width = MeasureToast(data),
		height = Scale(66),
		x = ScrW() + Scale(10),
		y = Scale(BASE_Y),
		alpha = 255,
		startTime = CurTime(),
		duration = data.duration or 4,
		leaving = false
	}
	toast.targetX = ScrW() - toast.width - Scale(20)

	if data.model then
		toast.modelSize = Scale(46)
		toast.modelPanel = CreateFishModel(data.model, toast.modelSize)
	end

	table.insert(toasts, 1, toast)
end

local function PushToast(data)
	if #toasts >= MAX_VISIBLE then
		table.insert(queue, data)
		return
	end
	Activate(data)
end

hook.Add("HUDPaint", "FishingNotifications", function()
	if #toasts == 0 then return end

	local dt = FrameTime()
	local now = CurTime()

	local targetY = Scale(BASE_Y)
	for i = 1, #toasts do
		local toast = toasts[i]
		toast.targetY = targetY
		targetY = targetY + toast.height + Scale(8)
	end

	local drawing = MutinyHUD.Begin("fishing.toasts")

	local activations = 0
	for i = #toasts, 1, -1 do
		local toast = toasts[i]
		local elapsed = now - toast.startTime

		if elapsed > toast.duration and not toast.leaving then
			toast.leaving = true
			toast.targetX = ScrW() + Scale(10)
		end

		local removed = false
		if toast.leaving then
			toast.alpha = math.max(0, toast.alpha - dt * 500)
			if toast.alpha <= 0 then
				if IsValid(toast.modelPanel) then
					toast.modelPanel:Remove()
				end
				table.remove(toasts, i)
				activations = activations + 1
				removed = true
			end
		end

		if not removed then
			toast.x = Lerp(dt * 12, toast.x, toast.targetX)
			toast.y = Lerp(dt * 12, toast.y, toast.targetY)

			if drawing then
				local x, y, w, h = math.floor(toast.x), math.floor(toast.y), math.floor(toast.width), math.floor(toast.height)
				local data = toast.data
				local a = toast.alpha / 255
				local r = Scale(8)
				local lineH = math.max(1, Scale(2))
				local accent = data.accent

				MutinyHUD.Blur(x, y, w, h)

				plateWash.r, plateWash.g, plateWash.b = accent.r, accent.g, accent.b
				plateWash.a = 0.3 * 255 * a
				surface.SetDrawColor(plateWash)
				surface.SetMaterial(gradient)
				surface.DrawTexturedRectRotated(x + w * 0.5, y + h * 0.5, h, w, 90)

				plateBg.a = 220 * a
				draw.RoundedBoxEx(r, x, y, w, h, plateBg, true, true, false, false)

				plateLine.r, plateLine.g, plateLine.b = accent.r, accent.g, accent.b
				plateLine.a = 255 * a
				draw.RoundedBox(0, x, y + h - lineH, w, lineH, plateLine)

				local textX = x + Scale(14)
				if IsValid(toast.modelPanel) then
					local ms = toast.modelSize or Scale(46)
					local wellS = ms + Scale(6)
					draw.RoundedBox(Scale(6), x + Scale(9), y + (h - wellS) / 2, wellS, wellS, ColorAlpha(wellCol, 16 * a))

					local mw = math.Round(MutinyHUD.ScaleVal(ms))
					if toast.modelPanel:GetTall() ~= mw then
						toast.modelPanel:SetSize(mw, mw)
					end
					toast.modelPanel:SetPos(MutinyHUD.ToScreen(x + Scale(12), y + (h - ms) / 2))
					toast.modelPanel:SetAlpha(toast.alpha)
					toast.paintModel = true
					textX = textX + Scale(56)
				end

				local rightW = 0
				if data.right then
					surface.SetFont(jf(20))
					rightW = surface.GetTextSize(data.right.value or "")
					surface.SetFont(jf(14))
					rightW = math.max(rightW, surface.GetTextSize(data.right.kicker or "")) + Scale(28)
				end

				local leftMax = x + w - Scale(16) - rightW - textX

				draw.SimpleText(FISHING.FitText(string.upper(data.kicker or ""), jf(14), leftMax), jf(14), textX, y + Scale(9), ColorAlpha(data.kickerColor or accent, 255 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
				draw.SimpleText(FISHING.FitText(data.name or "", jf(20), leftMax), jf(20), textX, y + Scale(25), ColorAlpha(C.Text, 255 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
				if data.sub then
					draw.SimpleText(FISHING.FitText(data.sub, jf(14), leftMax), jf(14), textX, y + Scale(46), ColorAlpha(data.subColor or C.Second, 255 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
				end

				if data.right then
					local rx = x + w - Scale(16)
					draw.SimpleText(string.upper(data.right.kicker or ""), jf(14), rx, y + Scale(14), ColorAlpha(C.Muted, 255 * a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
					FISHING.Num(data.right.value or "", jf(20), rx, y + Scale(31), ColorAlpha(data.right.valueColor or C.Money, 255 * a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
				end
			end
		end
	end

	if drawing then
		MutinyHUD.End()
	end

	for i = 1, #toasts do
		local toast = toasts[i]
		if toast.paintModel then
			toast.paintModel = false
			if IsValid(toast.modelPanel) then
				toast.modelPanel:PaintManual()
			end
		end
	end

	for i = 1, activations do
		if queue[1] and #toasts < MAX_VISIBLE then
			Activate(table.remove(queue, 1))
		end
	end
end)

net.Receive("Fishing:ShowReward", function()
	local fishName = net.ReadString()
	local fishRarity = net.ReadString()
	local fishValue = net.ReadUInt(32)
	local _ = net.ReadBool()
	local fishWeight = net.ReadFloat()

	local rarityData = FISHING.Rarities[fishRarity]
	if not rarityData then return end

	local fishInfo = FISHING.FishIndex[fishName]
	local species = FISHING.SpeciesByName and FISHING:SpeciesByName(fishName)
	local tag = species and species.tag

	PushToast({
		accent = tag and species.glow or rarityData.color,
		model = fishInfo and fishInfo.model or FISHING.DefaultFishModel,
		kicker = tag and (tag .. "   " .. rarityData.name) or rarityData.name,
		name = fishName,
		sub = string.format("%.1f lb   +%d XP", fishWeight, rarityData.xp or 0),
		subColor = C.Second,
		right = {kicker = "Value", value = FISHING.Money(fishValue), valueColor = C.Money},
		duration = tag and 6 or 4
	})

	surface.PlaySound("buttons/lightswitch2.wav")
	hook.Run("Fishing.CatchRevealed", fishName, fishRarity)
end)

net.Receive("Fishing:NewDiscovery", function()
	local fishName = net.ReadString()
	local fishRarity = net.ReadString()
	local bonusMoney = net.ReadUInt(32)
	local bonusXP = net.ReadUInt(16)

	local rarityData = FISHING.Rarities[fishRarity]
	if not rarityData then return end

	local fishInfo = FISHING.FishIndex[fishName]

	PushToast({
		accent = C.Gold,
		model = fishInfo and fishInfo.model or FISHING.DefaultFishModel,
		kicker = "New Species",
		name = fishName,
		sub = rarityData.name .. "   +" .. string.Comma(bonusXP) .. " XP",
		subColor = rarityData.color,
		right = {kicker = "Bonus", value = FISHING.Money(bonusMoney), valueColor = C.Money},
		duration = 5
	})

	surface.PlaySound("garrysmod/save_load1.wav")
end)

net.Receive("Fishing:COTDClaim", function()
	local fishName = net.ReadString()
	local fishModel = net.ReadString()
	local fishWeight = net.ReadFloat()
	local payout = net.ReadUInt(32)
	local streak = net.ReadUInt(8)
	local mult = net.ReadFloat()
	local hasPet = net.ReadBool()
	local petName, petRarity, petR, petG, petB
	if hasPet then
		petName = net.ReadString()
		petRarity = net.ReadString()
		petR = net.ReadUInt(8)
		petG = net.ReadUInt(8)
		petB = net.ReadUInt(8)
	end

	local cotdColor = (FISHING.COTDConfig and FISHING.COTDConfig.color) or Color(255, 195, 70)

	PushToast({
		accent = cotdColor,
		model = (fishModel and fishModel ~= "") and fishModel or FISHING.DefaultFishModel,
		kicker = "Catch of the Day   Day " .. streak,
		name = fishName,
		sub = string.format("%.1f lb   x%.2f streak bonus", fishWeight, mult),
		subColor = C.Second,
		right = {kicker = "Payout", value = FISHING.Money(payout), valueColor = C.Money},
		duration = 5
	})

	surface.PlaySound("garrysmod/save_load1.wav")
	hook.Run("Fishing.CatchRevealed", fishName, "cotd")

	if hasPet then
		local petColor = Color(petR, petG, petB)
		timer.Simple(0.4, function()
			PushToast({
				accent = petColor,
				kicker = "New Pet",
				name = petName or "",
				sub = "Sent to your unboxing inventory",
				right = {kicker = "Rarity", value = petRarity or "", valueColor = petColor},
				duration = 6
			})
			surface.PlaySound("ambient/levels/labs/teleport_postblast_thunder1.wav")
		end)
	end
end)

net.Receive("Fishing:LevelUp", function()
	local level = net.ReadTable()

	PushToast({
		accent = FISHING.LevelColor(level.level or 1),
		kicker = "Level Up",
		name = "Level " .. (level.level or 1) .. "   " .. (level.title or ""),
		sub = "+" .. math.floor((level.bonus or 0) * 100) .. "% rare fish chance",
		subColor = C.Money,
		duration = 5
	})

	surface.PlaySound("garrysmod/save_load1.wav")
	hook.Run("Fishing:CatchConfetti", "mythic")
end)

