-- oink.industries
-- lua source: addons/mutiny/lua/zhitman/cl_core.lua
local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local PlyTeam = PlyMeta.Team
local PlyGetActiveWeapon = PlyMeta.GetActiveWeapon
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local ScrW = ScrW
local ScrH = ScrH
local zhits = zhits
local Entity = Entity
local CurTime = CurTime
local FrameTime = FrameTime

local poses = {
	'pose_standing_01',
	'pose_standing_04',
	'pose_standing_03',
	'pose_standing_02'
}

local function randPose(ent)
	return ent:LookupSequence(poses[math.random(1, #poses)])
end

XeninUI:CreateFont("zHits.HUD.Title", 14)
XeninUI:CreateFont("zHits.HUD.Name", 16)
XeninUI:CreateFont("zHits.HUD.Info", 13)
XeninUI:CreateFont("zHits.HUD.Bar", 11)
XeninUI:CreateFont("zHits.Title", 24)
XeninUI:CreateFont("zHits.Header", 18)
XeninUI:CreateFont("zHits.Name", 16)
XeninUI:CreateFont("zHits.Info", 14)
XeninUI:CreateFont("zHits.Button", 16)
XeninUI:CreateFont("zHits.Small", 13)
XeninUI:CreateFont("zHits.Money", 20)
XeninUI:CreateFont("zHits.Popup.Title", 26)
XeninUI:CreateFont("zHits.Popup.Sub", 15)

local Colors = {
	bg = Color(22, 22, 22),
	panel = Color(32, 32, 32),
	panelLight = Color(42, 42, 42),
	accent = Color(220, 50, 50),
	accentDim = Color(220, 50, 50, 80),
	text = Color(255, 255, 255),
	textMuted = Color(156, 163, 175),
	textDark = Color(107, 114, 128),
	health = Color(239, 68, 68),
	healthBg = Color(60, 30, 30),
	armor = Color(59, 130, 246),
	armorBg = Color(30, 40, 60),
	success = Color(34, 197, 94),
	money = Color(34, 197, 94),
	border = Color(50, 50, 50)
}

local function ShadowText(text, font, x, y, color, alignX, alignY)
	local sa = color.a and math.min(color.a, 150) or 150
	draw.SimpleText(text, font, x + 1, y + 1, Color(0, 0, 0, sa), alignX, alignY)
	draw.SimpleText(text, font, x, y, color, alignX, alignY)
end

local function cfg(var)
	return (not var and zhits.cfg or zhits.cfg[var].value)
end

local function translate(var)
	return (not var and zhits.language or zhits.language[var])
end

local function numToBool(val)
	return (tonumber(val) > 0)
end

net.Receive('zhits.notify', function()
	local msg = net.ReadString()
	LocalPlayer():ChatPrint("{red MUTINY Hitman |} " .. msg)
end)

zhits.targ = zhits.targ or nil

net.Receive('zhits.setHitTarget', function()
	local new = net.ReadEntity()
	if new:IsWorld() then
		zhits.targ = nil
		return
	end
	zhits.targ = new
end)

local hudAlpha = 0
local hudModelPanel = nil
local hudModelTarget = nil

hook.Add('HUDPaint', 'displayTargetHit', function()
	if not cfg 'displayTarget' then return end

	local pl = LocalPlayer()
	local hasTarg = zhits.targ and IsValid(zhits.targ) and zhits.targ:IsPlayer()

	hudAlpha = Lerp(FrameTime() * 8, hudAlpha, hasTarg and 1 or 0)
	if hudAlpha < 0.01 then
		if IsValid(hudModelPanel) then hudModelPanel:SetVisible(false) end
		return
	end

	local targ = zhits.targ
	local a = hudAlpha * 255

	local scrW, scrH = ScrW(), ScrH()
	local previewSize = 100
	local infoW = 240
	local panelW = previewSize + infoW
	local barH = 14
	local gap = 6
	local panelH = 12 + 18 + gap + barH + gap + barH + gap + 16 + 12
	if panelH < previewSize + 8 then panelH = previewSize + 8 end
	local panelX = scrW / 2 - panelW / 2
	local panelY = scrH - panelH - 15

	draw.RoundedBox(8, panelX, panelY, panelW, panelH, ColorAlpha(Colors.bg, 230 * hudAlpha))
	draw.RoundedBox(0, panelX, panelY, 3, panelH, ColorAlpha(Colors.accent, a))
	draw.RoundedBox(0, panelX + panelW - 3, panelY, 3, panelH, ColorAlpha(Colors.accent, a))

	if not hasTarg then
		if IsValid(hudModelPanel) then hudModelPanel:SetVisible(false) end
		return
	end

	if not IsValid(hudModelPanel) then
		hudModelPanel = vgui.Create("DModelPanel")
		hudModelPanel:SetMouseInputEnabled(false)
		hudModelPanel:SetKeyboardInputEnabled(false)
		hudModelPanel:SetFOV(28)
		hudModelPanel:SetAnimated(true)
		hudModelPanel.LayoutEntity = function(s, ent)
			if s.bAnimated then s:RunAnimation() end
		end
		hudModelPanel:SetPaintedManually(true)
	end

	hudModelPanel:SetVisible(true)
	hudModelPanel:SetSize(previewSize, panelH - 8)
	hudModelPanel:SetPos(panelX + 4, panelY + 4)

	local targModel = targ:GetModel()
	if hudModelTarget ~= targModel then
		hudModelPanel:SetModel(targModel)
		local lookPos = Vector(0, 0, 62)
		hudModelPanel:SetCamPos(lookPos + Vector(80, 0, 0))
		hudModelPanel:SetLookAt(lookPos)
		hudModelTarget = targModel
	end

	hudModelPanel:SetAlpha(a)
	hudModelPanel:PaintManual()

	local infoX = panelX + previewSize
	local centerX = infoX + infoW / 2
	local cy = panelY + 12

	ShadowText("HIT CONTRACT", "zHits.HUD.Title", centerX, cy, ColorAlpha(Colors.accent, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	cy = cy + 18 + gap

	local barX = infoX + 12
	local barW = infoW - 24

	local hp = math.Clamp(targ:Health() / targ:GetMaxHealth(), 0, 1)
	draw.RoundedBox(3, barX, cy, barW, barH, ColorAlpha(Colors.healthBg, a))
	if hp > 0 then
		draw.RoundedBox(3, barX, cy, math.max(6, barW * hp), barH, ColorAlpha(Colors.health, a))
	end
	ShadowText(targ:Health() .. " HP", "zHits.HUD.Bar", centerX, cy + barH / 2, ColorAlpha(Colors.text, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	cy = cy + barH + gap

	local ap = math.Clamp(targ:Armor() / 100, 0, 1)
	draw.RoundedBox(3, barX, cy, barW, barH, ColorAlpha(Colors.armorBg, a))
	if ap > 0 then
		draw.RoundedBox(3, barX, cy, math.max(6, barW * ap), barH, ColorAlpha(Colors.armor, a))
	end
	ShadowText(targ:Armor() .. " AP", "zHits.HUD.Bar", centerX, cy + barH / 2, ColorAlpha(Colors.text, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	cy = cy + barH + gap

	local dist = math.Clamp(math.Round(EntGetPos(targ):Distance(EntGetPos(pl)) / 50), 1, 99999)
	local job = targ:getDarkRPVar('job') or 'Unknown'
	ShadowText(targ:Name() .. "  •  " .. dist .. "m  •  " .. job, "zHits.HUD.Bar", centerX, cy + 8, ColorAlpha(Colors.textMuted, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)

local bgclr = Color(0, 0, 0, 200)

local childData = {
	['number'] = function(parent, val)
		local newShit = parent:Add 'zhits_panel'
			newShit:SetSize(parent:GetWide(), 75)
			newShit.sendVal = function(self)
				return self.numInput:GetValue()
			end

		newShit.numInput = newShit:Add 'DTextEntry'
			newShit.numInput:SetSize(newShit:GetWide() * .05, 25)
			newShit.numInput:SetPos(newShit:GetWide() - newShit.numInput:GetWide() - 5, 5)
			newShit.numInput:SetNumeric(true)

		if val and isnumber(val) then
			newShit.numInput:SetValue(val)
		end

		return newShit
	end,
	['string'] = function(parent, val)
		local newShit = parent:Add 'zhits_panel'
			newShit:SetSize(parent:GetWide(), 75)
			newShit.sendVal = function(self)
				return self.strInput:GetValue()
			end

		newShit.strInput = newShit:Add 'DTextEntry'
			newShit.strInput:SetSize(newShit:GetWide() * .15, 25)
			newShit.strInput:SetPos(newShit:GetWide() - (newShit.strInput:GetWide()) - 5, 5)
			newShit.strInput:SetValue(val)

		return newShit
	end,
	['bool'] = function(parent, isTicked)
		local newShit = parent:Add 'zhits_panel'
			newShit:SetSize(parent:GetWide(), 75)
			newShit.sendVal = function(self)
				return (self.check:GetChecked() and 1 or 0)
			end

		newShit.check = newShit:Add 'DCheckBox'
			newShit.check:SetPos(newShit:GetWide() - 20, 5)
			newShit.check:SetValue(isTicked or false)

		return newShit
	end,
	['table'] = function(parent)
	end
}

local function adminMenu()
	local w, h = ScrW(), ScrH()
	local sideSize = w * .15
	local sideButtonHeight = 45

	local bg = vgui.Create 'zhits_frame'
		bg:SetSize(w, h)
		bg:Center()
		bg:AddClose()
		bg.title = translate 'adminMenuTitle'
		bg.titleDesc = translate 'adminMenuDesc'
		bg.sideTitle = translate 'adminMenuSideTitle'

	local default = 'Search for a config variable'
	local textEntryColor = color_white

	local search = bg:Add 'DTextEntry'
		search:SetSize(w - 10, 23)
		search:SetPos(5, bg.topSize + 10)
		search:SetText(default)
		search:SetFont 'JobCreator:20'
		search.Paint = function(_, w, h)
			zhits.box(0, 0, w, h, bgclr)
			_:DrawTextEntryText(textEntryColor, Color(150, 150, 150, 150), textEntryColor)
		end
		search.OnGetFocus = function(self)
			if self:GetValue() == default then
				self:SetValue ''
			end
		end

	local scroll = bg:Add 'DScrollPanel'
		scroll:SetSize(w - 10, h - bg.topSize - 15 - 28)
		scroll:SetPos(5, bg.topSize + 10 + 28)
		scroll:GetVBar():SetWide(0)
		scroll.display = function(self, str)
			self:Clear()
			toDisplay = {}

			if str then
				Print(str)
				for id, d in pairs(zhits.cfg) do
					if not d.id then continue end
					if string.find(string.lower(d.name), string.lower(str), 1, true) ~= nil then
						table.insert(toDisplay, d)
					end
				end
			else
				toDisplay = zhits.cfg
			end

			local curY = 0
			local trim = 100

			for _, data in pairs(toDisplay) do
				if childData[data.type] then
					if data.desc:len() > trim then
						data.desc = data.desc:sub(1, trim - 3) .. '...'
					end

					local newShit = childData[data.type](scroll, data.value)
						newShit:SetPos(0, curY)
						newShit.outline = false

						local ex, ey

						if newShit.check then
							ex, ey = newShit.check:GetPos()
							ex = ex - 75
							ey = ey - 3
						end

						newShit.PaintOver = function(_, w, h)
							zhits.text('Name: ' .. data.name, 19, 3, 3, color_white)
							zhits.text('Description: ' .. data.desc, 19, 3, 22, color_white)
							zhits.text('Type: ' .. data.type, 19, 3, 40, color_white)
							zhits.text('Default: ' .. tostring(zhits.defaults[data.id]), 19, 3, 58, color_white)

							if data.type == 'bool' then
								zhits.text('Enabled: ', 19, ex, ey, color_white)
							end
						end

					local saveCur = newShit:Add 'zhits_button'
						saveCur:SetSize(newShit:GetWide() * .1, 35)
						saveCur:SetPos(newShit:GetWide() - (newShit:GetWide() * .1) - 5, newShit:GetTall() - 40)
						saveCur.text = 'Save'
						saveCur.DoClick = function()
							if newShit:sendVal() ~= data.value then
								net.Start 'zhits.sendConfigValue'
									net.WriteString(data.id)
									net.WriteString(tostring(newShit:sendVal()))
								net.SendToServer()
							end
						end

					curY = curY + newShit:GetTall() + 5
				end
			end
		end
		scroll.display(scroll)

		search.OnChange = function(_)
			local str = _:GetValue()
			scroll.display(scroll, str)
		end
end

net.Receive('zhits.config', adminMenu)

local function hitMenu()
	local scrW, scrH = ScrW(), ScrH()
	local w, h = scrW * 0.55, scrH * 0.65
	local curPl = nil
	local curDesc = ''

	if IsValid(zhits.menuFrame) then zhits.menuFrame:Remove() end

	zhits.menuFrame = vgui.Create("XeninUI.Frame")
	zhits.menuFrame:SetSize(w, h)
	zhits.menuFrame:Center()
	zhits.menuFrame:SetTitle(translate 'hitMenuTitle')
	zhits.menuFrame:MakePopup()

	local body = zhits.menuFrame:Add("DPanel")
	body:Dock(FILL)
	body:DockMargin(8, 8, 8, 8)
	body.Paint = function() end

	local leftW = math.floor(w * 0.25)
	local rightW = math.floor(w * 0.22)

	local leftPanel = body:Add("DPanel")
	leftPanel:Dock(LEFT)
	leftPanel:SetWide(leftW)
	leftPanel:DockMargin(0, 0, 6, 0)
	leftPanel.Paint = function(_, pw, ph)
		XeninUI:DrawRoundedBox(8, 0, 0, pw, ph, XeninUI.Theme.Navbar)
	end

	local leftHeader = leftPanel:Add("DPanel")
	leftHeader:Dock(TOP)
	leftHeader:SetTall(32)
	leftHeader.Paint = function(_, pw, ph)
		draw.SimpleText("TARGETS", "zHits.Header", 12, ph / 2, Colors.textMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	local searchEntry = leftPanel:Add("XeninUI.TextEntry")
	searchEntry:Dock(TOP)
	searchEntry:SetTall(32)
	searchEntry:DockMargin(8, 0, 8, 6)
	searchEntry:SetFont("zHits.Small")
	searchEntry:SetPlaceholder(translate 'searchForAPlayer')

	local playerScroll = leftPanel:Add("DScrollPanel")
	playerScroll:Dock(FILL)
	playerScroll:DockMargin(4, 0, 4, 4)
	playerScroll:GetVBar():SetWide(0)

	local rightPanel = body:Add("DPanel")
	rightPanel:Dock(RIGHT)
	rightPanel:SetWide(rightW)
	rightPanel:DockMargin(6, 0, 0, 0)
	rightPanel.Paint = function(_, pw, ph)
		XeninUI:DrawRoundedBox(8, 0, 0, pw, ph, XeninUI.Theme.Navbar)
	end

	local rightHeader = rightPanel:Add("DPanel")
	rightHeader:Dock(TOP)
	rightHeader:SetTall(32)
	rightHeader.Paint = function(_, pw, ph)
		draw.SimpleText("HITMEN", "zHits.Header", 12, ph / 2, Colors.textMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	local hitmenScroll = rightPanel:Add("DScrollPanel")
	hitmenScroll:Dock(FILL)
	hitmenScroll:DockMargin(4, 0, 4, 4)
	hitmenScroll:GetVBar():SetWide(0)

	local hitmenCount = 0
	for _, pl in ipairs(player.GetAll()) do
		if not pl:IsHitman() then continue end
		hitmenCount = hitmenCount + 1

		local row = hitmenScroll:Add("DPanel")
		row:Dock(TOP)
		row:SetTall(40)
		row:DockMargin(0, 0, 0, 4)
		row.Paint = function(_, pw, ph)
			XeninUI:DrawRoundedBox(6, 0, 0, pw, ph, XeninUI.Theme.Background)
		end

		local avt = row:Add("AvatarImage")
		avt:SetSize(32, 32)
		avt:SetPos(4, 4)
		avt:SetPlayer(pl, 32)

		local plRef = pl
		row.PaintOver = function(_, pw, ph)
			if not IsValid(plRef) then return end
			draw.SimpleText(plRef:Name(), "zHits.Small", 42, 8, Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			draw.SimpleText(team.GetName(PlyTeam(plRef)), "zHits.Small", 42, 22, Colors.textMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end
	end

	if hitmenCount <= 0 then
		rightPanel.PaintOver = function(_, pw, ph)
			draw.SimpleText("No hitmen online", "zHits.Small", pw / 2, ph / 2, Colors.textDark, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	local centerPanel = body:Add("DPanel")
	centerPanel:Dock(FILL)
	centerPanel.Paint = function(_, pw, ph)
		XeninUI:DrawRoundedBox(8, 0, 0, pw, ph, XeninUI.Theme.Navbar)
	end

	local mdlContainer = centerPanel:Add("DPanel")
	mdlContainer:Dock(TOP)
	mdlContainer:SetTall(math.floor(h * 0.4))
	mdlContainer:DockMargin(12, 12, 12, 0)
	mdlContainer.Paint = function(_, pw, ph)
		XeninUI:DrawRoundedBox(6, 0, 0, pw, ph, XeninUI.Theme.Background)
		if not curPl or not IsValid(curPl) then
			draw.SimpleText("Select a target", "zHits.Header", pw / 2, ph / 2, Colors.textDark, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	local mdl = mdlContainer:Add("DModelPanel")
	mdl:Dock(FILL)
	mdl:DockMargin(4, 4, 4, 4)
	mdl:SetVisible(false)
	mdl:SetFOV(35)
	mdl.LayoutEntity = function(self, ent) self:RunAnimation() end

	local infoPanel = centerPanel:Add("DPanel")
	infoPanel:Dock(TOP)
	infoPanel:SetTall(50)
	infoPanel:DockMargin(12, 8, 12, 0)
	infoPanel.Paint = function(_, pw, ph)
		if not curPl or not IsValid(curPl) then return end
		draw.SimpleText(curPl:Name(), "zHits.Name", 0, 4, Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(team.GetName(PlyTeam(curPl)), "zHits.Info", 0, 22, Colors.textMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(DarkRP.formatMoney(curPl:getDarkRPVar('money') or 0), "zHits.Info", 0, 36, Colors.money, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end

	local formContainer = centerPanel:Add("DPanel")
	formContainer:Dock(FILL)
	formContainer:DockMargin(12, 8, 12, 12)
	formContainer.Paint = function(_, pw, ph)
		XeninUI:DrawRoundedBox(6, 0, 0, pw, ph, XeninUI.Theme.Background)
	end

	local priceLabel = formContainer:Add("DLabel")
	priceLabel:Dock(TOP)
	priceLabel:SetTall(20)
	priceLabel:DockMargin(12, 12, 12, 0)
	priceLabel:SetText("Hit Price")
	priceLabel:SetFont("zHits.Info")
	priceLabel:SetTextColor(Colors.textMuted)

	local priceEntry = formContainer:Add("XeninUI.TextEntry")
	priceEntry:Dock(TOP)
	priceEntry:SetTall(36)
	priceEntry:DockMargin(12, 4, 12, 0)
	priceEntry:SetFont("zHits.Info")
	priceEntry:SetPlaceholder(tostring(cfg 'minimumOffer'))
	priceEntry.textentry:SetNumeric(true)

	local descLabel = formContainer:Add("DLabel")
	descLabel:Dock(TOP)
	descLabel:SetTall(20)
	descLabel:DockMargin(12, 12, 12, 0)
	descLabel:SetText("Notes")
	descLabel:SetFont("zHits.Info")
	descLabel:SetTextColor(Colors.textMuted)

	local descEntry = formContainer:Add("XeninUI.TextEntry")
	descEntry:Dock(TOP)
	descEntry:SetTall(36)
	descEntry:DockMargin(12, 4, 12, 0)
	descEntry:SetFont("zHits.Small")
	descEntry:SetPlaceholder(translate 'enterADesc')

	local placeBtn = formContainer:Add("XeninUI.ButtonV2")
	placeBtn:Dock(BOTTOM)
	placeBtn:SetTall(42)
	placeBtn:DockMargin(12, 0, 12, 12)
	placeBtn:SetText("PLACE HIT")
	placeBtn:SetFont("zHits.Button")
	placeBtn:SetRoundness(6)
	placeBtn:SetSolidColor(Colors.accent)
	placeBtn:SetHoverColor(Color(180, 40, 40))
	placeBtn.DoClick = function()
		if not curPl or not IsValid(curPl) then return end
		local price = tonumber(priceEntry.textentry:GetValue()) or 0
		local minOffer = tonumber(cfg 'minimumOffer') or 0
		local maxOffer = tonumber(cfg 'maxOffer') or 0

		if price <= 0 then
			XeninUI:Notify("Enter a valid amount!", NOTIFY_ERROR, 4, Colors.accent)
			return
		end

		if minOffer > 0 and price < minOffer then
			XeninUI:Notify("Minimum hit price is " .. DarkRP.formatMoney(minOffer), NOTIFY_ERROR, 4, Colors.accent)
			return
		end

		if maxOffer > 0 and price > maxOffer then
			XeninUI:Notify("Maximum hit price is " .. DarkRP.formatMoney(maxOffer), NOTIFY_ERROR, 4, Colors.accent)
			return
		end

		if not LocalPlayer():canAfford(price) then
			XeninUI:Notify("You can't afford this!", NOTIFY_ERROR, 4, Colors.accent)
			return
		end

		local desc = descEntry.textentry:GetValue() or ''
		net.Start('zhits.newHit')
			net.WriteEntity(curPl)
			net.WriteInt(price, 32)
			net.WriteString(desc)
		net.SendToServer()
		zhits.menuFrame:Remove()
	end

	local function populatePlayerList(filter)
		playerScroll:Clear()
		for _, pl in ipairs(player.GetAll()) do
			if pl == LocalPlayer() then continue end
			if filter and filter ~= '' then
				if not string.find(string.lower(pl:Name()), string.lower(filter), 1, true) then
					continue
				end
			end

			local plRef = pl
			local row = playerScroll:Add("DButton")
			row:Dock(TOP)
			row:SetTall(48)
			row:DockMargin(0, 0, 0, 3)
			row:SetText("")

			row.Paint = function(self, pw, ph)
				local bg = (curPl == plRef) and Colors.accentDim or (self:IsHovered() and Colors.panelLight or XeninUI.Theme.Background)
				XeninUI:DrawRoundedBox(6, 0, 0, pw, ph, bg)
			end

			local avt = row:Add("AvatarImage")
			avt:SetSize(36, 36)
			avt:SetPos(6, 6)
			avt:SetPlayer(pl, 32)
			avt:SetMouseInputEnabled(false)

			row.PaintOver = function(_, pw, ph)
				if not IsValid(plRef) then return end
				draw.SimpleText(plRef:Name(), "zHits.Small", 50, 10, Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
				draw.SimpleText(team.GetName(PlyTeam(plRef)), "zHits.Small", 50, 26, Colors.textMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			end

			row.DoClick = function()
				curPl = plRef
				mdl:SetVisible(true)
				mdl:SetModel(plRef:GetModel())
				local lookPos = Vector(0.025778, -0.303267, 62.222530)
				mdl:SetCamPos(lookPos - Vector(-100, 0, 16))
				mdl:SetLookAt(lookPos)
				local pose = randPose(mdl.Entity)
				mdl:GetEntity():SetSequence(pose)
			end
		end
	end

	populatePlayerList()

	searchEntry.textentry.OnChange = function(self)
		populatePlayerList(self:GetValue())
	end
end

net.Receive('zhits.openHitMenu', hitMenu)

local dismissedHits = {}

local function populateHits(scroll)
	scroll:Clear()

	local localSID = LocalPlayer():SteamID64()
	local hitCount = 0
	local seenIDs = {}

	for _, hit in ipairs(zhits.activeHits) do
		if hit.id then seenIDs[hit.id] = true end
	end

	for id in pairs(dismissedHits) do
		if not seenIDs[id] then dismissedHits[id] = nil end
	end

	for _, hit in ipairs(zhits.activeHits) do
		if not hit.target or not IsValid(hit.target) then continue end
		hitCount = hitCount + 1

		local holders = 0

		if hit.hitmen then
			for _ in pairs(hit.hitmen) do
				holders = holders + 1
			end
		end

		local mine = hit.hitmen ~= nil and hit.hitmen[localSID] == true

		local row = scroll:Add("DPanel")
		row:Dock(TOP)
		row:SetTall(80)
		row:DockMargin(0, 0, 0, 6)
		row.dismissed = hit.id ~= nil and dismissedHits[hit.id] == true

		row.Paint = function(_, pw, ph)
			XeninUI:DrawRoundedBox(6, 0, 0, pw, ph, XeninUI.Theme.Background)
			surface.SetDrawColor(mine and Colors.success or Colors.accent)
			surface.DrawRect(0, 0, 3, ph)
		end

		row.Think = function(self)
			if not hit.target or not IsValid(hit.target) then
				self:Remove()
			end
		end

		local btnContainer = row:Add("DPanel")
		btnContainer:Dock(RIGHT)
		btnContainer:SetWide(100)
		btnContainer:DockMargin(0, 10, 10, 10)
		btnContainer.Paint = function() end

		local acceptBtn = btnContainer:Add("XeninUI.ButtonV2")
		acceptBtn:Dock(TOP)
		acceptBtn:SetTall(26)
		acceptBtn:DockMargin(0, 0, 0, 4)
		acceptBtn:SetFont("zHits.Small")
		acceptBtn:SetRoundness(6)

		local dismissBtn = btnContainer:Add("XeninUI.ButtonV2")
		dismissBtn:Dock(TOP)
		dismissBtn:SetTall(26)
		dismissBtn:SetText("Dismiss")
		dismissBtn:SetFont("zHits.Small")
		dismissBtn:SetRoundness(6)
		dismissBtn:SetSolidColor(Colors.panel)
		dismissBtn:SetHoverColor(Colors.panelLight)

		if row.dismissed then
			acceptBtn:SetVisible(false)
			dismissBtn:SetVisible(false)
		end

		row.PaintOver = function(_, pw, ph)
			if row.dismissed then
				draw.RoundedBox(6, 0, 0, pw, ph, Color(0, 0, 0, 180))
				draw.SimpleText("Dismissed", "zHits.Name", pw / 2, ph / 2, Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				return
			end

			local tx = 16
			draw.SimpleText(hit.target:Name(), "zHits.Name", tx, 12, Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

			local reqName = hit.isRandom and 'Automated' or (hit.requester and IsValid(hit.requester) and hit.requester:Name() or 'Disconnected')
			draw.SimpleText(translate 'requester' .. ': ' .. reqName, "zHits.Small", tx, 32, Colors.textMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

			if hit.desc and hit.desc ~= '' then
				draw.SimpleText(hit.desc, "zHits.Small", tx, 50, Colors.textDark, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			end

			draw.SimpleText(DarkRP.formatMoney(hit.offer), "zHits.Money", pw - 120, 12, Colors.money, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

			if holders > 0 then
				local label = (holders == 1) and "1 hitman on this contract" or (holders .. " hitmen on this contract")
				draw.SimpleText(label, "zHits.Small", pw - 120, 40, mine and Colors.success or Colors.textDark, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
			end
		end

		if mine then
			acceptBtn:SetText("Accepted")
			acceptBtn:SetSolidColor(Colors.panel)
			acceptBtn:SetHoverColor(Colors.panel)
			acceptBtn.DoClick = function() end
		else
			acceptBtn:SetText("Accept")
			acceptBtn:SetSolidColor(Colors.success)
			acceptBtn:SetHoverColor(Color(28, 160, 76))
			acceptBtn.DoClick = function()
				net.Start('zhits.acceptHit')
					net.WriteInt(hit.id or 0, 32)
				net.SendToServer()
			end
		end

		dismissBtn.DoClick = function()
			row.dismissed = true
			if hit.id then dismissedHits[hit.id] = true end
			acceptBtn:SetVisible(false)
			dismissBtn:SetVisible(false)
		end
	end

	return hitCount
end

local function hitmanMenu()
	zhits.activeHits = net.ReadTable()

	local scrW, scrH = ScrW(), ScrH()
	local w, h = scrW * 0.5, scrH * 0.55

	if IsValid(zhits.hitmanFrame) then zhits.hitmanFrame:Remove() end

	zhits.hitmanFrame = vgui.Create("XeninUI.Frame")
	zhits.hitmanFrame:SetSize(w, h)
	zhits.hitmanFrame:Center()
	zhits.hitmanFrame:SetTitle("MUTINY Hits")
	zhits.hitmanFrame:MakePopup()

	local body = zhits.hitmanFrame:Add("DPanel")
	body:Dock(FILL)
	body:DockMargin(8, 8, 8, 8)
	body.Paint = function(_, pw, ph)
		XeninUI:DrawRoundedBox(8, 0, 0, pw, ph, XeninUI.Theme.Navbar)
	end

	local headerPanel = body:Add("DPanel")
	headerPanel:Dock(TOP)
	headerPanel:SetTall(32)
	headerPanel.Paint = function(_, pw, ph)
		draw.SimpleText("ACTIVE CONTRACTS", "zHits.Header", 12, ph / 2, Colors.textMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	local scroll = body:Add("DScrollPanel")
	scroll:Dock(FILL)
	scroll:DockMargin(8, 0, 8, 8)
	scroll:GetVBar():SetWide(0)

	local emptyState = false

	body.PaintOver = function(_, pw, ph)
		if not emptyState then return end
		draw.SimpleText("No active contracts", "zHits.Header", pw / 2, ph / 2 + 16, Colors.textDark, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local function refresh()
		emptyState = populateHits(scroll) <= 0
	end

	zhits.refreshHitmanList = refresh
	refresh()
end

net.Receive('zhits.hitmanMenu', hitmanMenu)

net.Receive('zhits.updateHits', function()
	zhits.activeHits = net.ReadTable()

	if IsValid(zhits.hitmanFrame) and zhits.refreshHitmanList then
		zhits.refreshHitmanList()
	end
end)

local types = {
	['string'] = tostring,
	['number'] = tonumber,
	['bool'] = tobool
}

local function convert(var, tp)
	if types[tp] then
		return types[tp](var)
	end
end

net.Receive('zhits.broadcastAll', function()
	local newCfg = net.ReadTable()
	if newCfg then
		for id, data in pairs(newCfg) do
			data.value = convert(data.value, data.type)
		end
		zhits.cfg = newCfg
	end
end)

net.Receive('zhits.broadcastVariable', function()
	local var = net.ReadString()
	local val = net.ReadString()
	if zhits.cfg[var] then
		val = convert(val, zhits.cfg[var].type)
		zhits.cfg[var].value = val
	end
end)

local blurMat = Material('pp/blurscreen')

local function showHitmanKillPopup()
	if IsValid(zhits.killPopup) then
		zhits.killPopup:Remove()
	end

	local scrW, scrH = ScrW(), ScrH()
	local pw, ph = 460, 100

	zhits.killPopup = vgui.Create("DPanel")
	zhits.killPopup:SetSize(pw, ph)
	zhits.killPopup:SetPos(scrW / 2 - pw / 2, scrH / 2 - ph / 2)
	zhits.killPopup:SetMouseInputEnabled(false)
	zhits.killPopup:SetAlpha(0)
	zhits.killPopup:AlphaTo(255, 0.3, 0)

	zhits.killPopup.Paint = function(self, w, h)
		local sx, sy = self:LocalToScreen(0, 0)
		surface.SetDrawColor(255, 255, 255, 255)
		surface.SetMaterial(blurMat)
		for i = 1, 6 do
			blurMat:SetFloat('$blur', (i / 3) * 6)
			blurMat:Recompute()
			render.UpdateScreenEffectTexture()
			surface.DrawTexturedRect(sx * -1, sy * -1, ScrW(), ScrH())
		end

		draw.RoundedBox(8, 0, 0, w, h, Color(20, 20, 20, 240))
		draw.RoundedBoxEx(8, 0, 0, w, 3, Colors.accent, true, true, false, false)

		surface.SetDrawColor(Colors.accent.r, Colors.accent.g, Colors.accent.b, 40)
		surface.DrawOutlinedRect(0, 0, w, h, 1)

		draw.SimpleText("ELIMINATED", "zHits.Popup.Title", w / 2, h / 2 - 12, Colors.accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText("You were killed by a Hitman with an active hit on you", "zHits.Popup.Sub", w / 2, h / 2 + 18, Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	timer.Simple(4.5, function()
		if IsValid(zhits.killPopup) then
			zhits.killPopup:AlphaTo(0, 0.5, 0, function()
				if IsValid(zhits.killPopup) then
					zhits.killPopup:Remove()
				end
			end)
		end
	end)

	surface.PlaySound("buttons/button9.wav")
end

net.Receive('zhits.hitmanKillNotification', function()
	showHitmanKillPopup()
end)

