-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/cl_banners.lua
MutinyHUD = MutinyHUD or {}
MutinyHUD.Banners = MutinyHUD.Banners or {}

local Banners = MutinyHUD.Banners

local WIDTH = 560
local GAP = 6

local function Sort(a, b)
	return (a.MutinyBannerPriority or 50) < (b.MutinyBannerPriority or 50)
end

local function Prune()
	for i = #Banners, 1, -1 do
		if not IsValid(Banners[i]) then
			table.remove(Banners, i)
		end
	end
end

function MutinyHUD.BannerSlot(panel, priority)
	if not IsValid(panel) then return end
	if panel.MutinyBannerSlotted then return end

	Prune()

	panel.MutinyBannerSlotted = true
	panel.MutinyBannerPriority = priority or 50
	panel:SetPaintedManually(true)

	Banners[#Banners + 1] = panel
	table.sort(Banners, Sort)
end

function MutinyHUD.BannerRelease(panel)
	for i = #Banners, 1, -1 do
		if Banners[i] == panel then
			table.remove(Banners, i)
			if IsValid(panel) then
				panel.MutinyBannerSlotted = nil
				panel:SetPaintedManually(false)
			end
			return
		end
	end
end

hook.Add("HUDPaint", "MutinyHUD.Banners", function()
	if #Banners == 0 then return end

	Prune()

	if #Banners == 0 then return end
	if MutinyHUD.Hidden("events.banner") then return end

	local x, y, scale = MutinyHUD.Origin("events.banner")
	local ss = MutinyHUD.DesignScale()
	local centre = x + WIDTH * 0.5 * ss * scale
	local cursor = y

	for i = 1, #Banners do
		local panel = Banners[i]

		if IsValid(panel) and panel:IsVisible() then
			local w, h = panel:GetSize()
			if MutinyHUD.BeginOpacity("events.banner") then
				MutinyHUD.PaintScaled(panel, centre - w * scale * 0.5, cursor, scale)
				MutinyHUD.End()
			end
			cursor = cursor + h * scale + GAP * ss * scale
		end
	end
end)

function MutinyHUD.BannerBounds()
	local ss = MutinyHUD.DesignScale()
	local total, count = 0, 0

	for i = 1, #Banners do
		local panel = Banners[i]
		if IsValid(panel) and panel:IsVisible() then
			local _, h = panel:GetSize()
			total = total + h / ss
			count = count + 1
		end
	end

	if count > 1 then
		total = total + GAP * (count - 1)
	end

	return WIDTH, math.max(total, 88)
end

do
	MutinyHUD.Revenge = MutinyHUD.Revenge or {}

	local RV = MutinyHUD.Revenge

	RV.active = RV.active == true
	RV.endsAt = RV.endsAt or 0
	RV.length = RV.length or 0

	if IsValid(RV.banner) then
		MutinyHUD.BannerRelease(RV.banner)
		RV.banner:Remove()
		RV.banner = nil
	end

	local ACCENT = Color(214, 58, 48)
	local TITLE = "Directors Revenge"
	local PLATE_W = 560
	local PLATE_H = 72
	local PRIORITY = 40

	local function Create()
		if IsValid(RV.banner) then return end

		local ss = ScrH() / 1080
		local panel = vgui.Create("DPanel")

		panel:SetSize(PLATE_W * ss, PLATE_H * ss)
		MutinyHUD.BannerSlot(panel, PRIORITY)
		panel:SetMouseInputEnabled(false)
		panel:SetAlpha(0)
		panel:AlphaTo(255, 0.4)

		RV.banner = panel

		function panel:Paint(w, h)
			local s = ScrH() / 1080
			local left = math.max(0, RV.endsAt - CurTime())
			local frac = RV.length > 0 and math.Clamp(left / RV.length, 0, 1) or 0
			local pad = math.Round(22 * s)

			MutinyHUD.EventPlate(self, w, h, ACCENT, { ss = s, frac = frac })

			draw.SimpleText(TITLE, MutinyHUD.Font(22, s), pad, h * 0.46, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(string.format("%d:%02d", math.floor(left / 60), math.floor(left % 60)), MutinyHUD.Font(28, s), w - pad, h * 0.46, color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end

	local function Drop()
		local panel = RV.banner
		if not IsValid(panel) then return end

		RV.banner = nil

		panel:AlphaTo(0, 0.4, 0, function()
			if IsValid(panel) then
				MutinyHUD.BannerRelease(panel)
				panel:Remove()
			end
		end)
	end

	net.Receive("zpn_Revenge", function()
		RV.active = net.ReadBool()

		if RV.active then
			RV.endsAt = CurTime() + net.ReadFloat()
			RV.length = net.ReadUInt(16)
		end
	end)

	hook.Add("Think", "MutinyHUD.Revenge", function()
		local hidden = MutinyBackrooms ~= nil and MutinyBackrooms.Client ~= nil and MutinyBackrooms.Client.inside == true

		if not RV.active or hidden then
			if IsValid(RV.banner) then
				Drop()
			end

			return
		end

		if not IsValid(RV.banner) then
			Create()
		end
	end)
end

do
	MutinyAdminGiveawayUI = MutinyAdminGiveawayUI or {}
	local GV = MutinyAdminGiveawayUI

	hook.Remove("HUDPaint", "MTGiveaway.Wheel")
	if IsValid(GV.Panel) then
		MutinyHUD.BannerRelease(GV.Panel)
		GV.Panel:Remove()
		GV.Panel = nil
	end

	local function gvs() return ScrH() / 1080 end
	local function jcf(n, s) return "JobCreator:" .. math.Clamp(math.Round(n * s), 6, 100) end

	local C_GOLD = Color(232, 196, 118)
	local C_LATE = Color(232, 92, 80)
	local C_WHITE = Color(255, 255, 255)
	local C_MUTED = Color(165, 165, 172)
	local C_INK = Color(22, 18, 10)
	local C_SHADOW = Color(0, 0, 0, 190)
	local C_PLATE = Color(13, 13, 13, 230)

	local function label(str, font, x, y, col, ax, ay, alpha)
		draw.SimpleText(str, font, x + 1, y + 1, MutinyHUD.Fade(C_SHADOW, alpha or 1), ax, ay)
		draw.SimpleText(str, font, x, y, MutinyHUD.Fade(col, alpha or 1), ax, ay)
	end

	function GV.RemovePanel()
		if IsValid(GV.Panel) then
			local p = GV.Panel
			p:AlphaTo(0, 0.3, 0, function() if IsValid(p) then p:Remove() end end)
			GV.Panel = nil
		end
	end

	function GV.CreatePanel(endCur, window, title, count)
		if IsValid(GV.Panel) then GV.Panel:Remove() end
		local s = gvs()
		local panel = vgui.Create("DPanel")
		panel:SetSize(560 * s, 84 * s)
		MutinyHUD.BannerSlot(panel, 60)
		panel:SetMouseInputEnabled(false)
		panel:SetAlpha(0)
		panel:AlphaTo(255, 0.4)
		panel.EndCur = endCur
		panel.Window = (window and window > 0) and window or 120
		panel.Title = title or "Mystery"
		panel.Count = count or 0

		function panel:Paint(w, h)
			local ss = gvs()
			local left = math.max(0, self.EndCur - CurTime())
			local accent = left < 30 and C_LATE or C_GOLD
			MutinyHUD.EventPlate(self, w, h, accent, { ss = ss, frac = math.Clamp(left / self.Window, 0, 1) })

			local pad = 20 * ss
			local clock = string.format("%d:%02d", math.floor(left / 60), math.floor(left % 60))
			local clockFont = jcf(34, ss)
			surface.SetFont(clockFont)
			local clockW = surface.GetTextSize(clock)
			local titleFont = jcf(24, ss)
			local name = MutinyHUD.TrimTo(self.Title, titleFont, w - pad * 3 - clockW)

			label("GIVEAWAY", jcf(13, ss), pad, 13 * ss, accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			label(name, titleFont, pad, 29 * ss, C_WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			label("Type /enter to join", jcf(14, ss), pad, 57 * ss, C_MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			label(clock, clockFont, w - pad, 11 * ss, C_WHITE, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
			label(self.Count .. " entered", jcf(14, ss), w - pad, 57 * ss, C_MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

			if left <= 0 then self:Remove() end
		end

		GV.Panel = panel
	end

	hook.Remove("HUDPaint", "MutinyGiveaway.Wheel")
	GV.Reel = GV.Reel or {}
	local R = GV.Reel
	local SPIN, HOLD = 9, 6
	local TILE_W, TILE_H, GAP = 132, 148, 10
	local MIN_TILES = 70
	local edgeL = Material("vgui/gradient-l")
	local edgeR = Material("vgui/gradient-r")
	local C_RAIL = Color(13, 13, 13, 235)
	local C_TILE = Color(32, 32, 37)
	local C_TILE_EDGE = Color(48, 48, 55)
	local C_SHADE = Color(13, 13, 13, 150)
	local easeSpin = function(t) return 1 - (1 - t) ^ 4 end
	local easeIn = function(t) return 1 - (1 - t) ^ 3 end

	R.avatars = R.avatars or {}

	local function avatar(sid, budget)
		if not sid or sid == "" or sid == "0" then return nil end
		local panel = R.avatars[sid]
		if IsValid(panel) then return panel end
		if budget.left <= 0 then return nil end
		budget.left = budget.left - 1
		panel = vgui.Create("AvatarImage")
		panel:SetPaintedManually(true)
		panel:SetMouseInputEnabled(false)
		panel:SetVisible(false)
		panel:SetSize(64, 64)
		local pl = player.GetBySteamID64 and player.GetBySteamID64(sid)
		if IsValid(pl) then panel:SetPlayer(pl, 64) else panel:SetSteamID(sid, 64) end
		R.avatars[sid] = panel
		return panel
	end

	function GV.StartWheel(data)
		GV.RemovePanel()
		local names, sids = data.names or {}, data.sids or {}
		local n = #names
		if n < 1 then names, sids, n = { data.winnerName or "?" }, { data.winnerSID or "" }, 1 end
		local winner = math.Clamp(data.winnerIndex or 1, 1, n)

		local order = {}
		for i = 1, n do order[i] = i end
		for i = n, 2, -1 do
			local j = math.random(i)
			order[i], order[j] = order[j], order[i]
		end

		local seq = {}
		repeat
			for _, i in ipairs(order) do seq[#seq + 1] = i end
		until #seq >= MIN_TILES
		local land = #seq + 1
		seq[land] = winner
		for k = 1, 8 do seq[land + k] = order[(land + k) % n + 1] end

		R.active = true
		R.start = CurTime()
		R.title = data.title or "Mystery"
		R.names, R.sids, R.n = names, sids, n
		R.winner, R.seq, R.land = winner, seq, land
		R.offset = math.Rand(-0.36, 0.36)
		R.lastIndex, R.lastTick, R.landed = -1, 0, false

		for sid, panel in pairs(R.avatars) do
			if IsValid(panel) then panel:Remove() end
			R.avatars[sid] = nil
		end

		GV.haveAvatar = false
		local sid = data.winnerSID or sids[winner]
		if sid and sid ~= "" and sid ~= "0" then
			if not IsValid(GV.Avatar) then
				GV.Avatar = vgui.Create("AvatarImage")
				GV.Avatar:SetPaintedManually(true)
				GV.Avatar:SetMouseInputEnabled(false)
				GV.Avatar:SetVisible(false)
			end
			GV.Avatar:SetSize(184, 184)
			local pl = player.GetBySteamID64 and player.GetBySteamID64(sid)
			if IsValid(pl) then GV.Avatar:SetPlayer(pl, 184) else GV.Avatar:SetSteamID(sid, 184) end
			GV.haveAvatar = true
		end
		R.winnerName = data.winnerName or names[winner]

		surface.PlaySound("garrysmod/ui_return.wav")
	end

	hook.Add("HUDPaint", "MutinyGiveaway.Reel", function()
		if not R.active then return end
		local t = CurTime() - R.start
		if t > SPIN + HOLD then R.active = false return end

		local scrw, scrh = ScrW(), ScrH()
		local s = gvs()
		local a = math.Clamp(math.min(t / 0.35, (SPIN + HOLD - t) / 0.6), 0, 1)
		local landed = t >= SPIN

		surface.SetDrawColor(0, 0, 0, 175 * a)
		surface.DrawRect(0, 0, scrw, scrh)

		local tw, th, gap = math.Round(TILE_W * s), math.Round(TILE_H * s), math.Round(GAP * s)
		local step = tw + gap
		local railW = math.Round(math.min(scrw - 120 * s, 1180 * s))
		local railH = th + math.Round(28 * s)
		local railX = math.Round((scrw - railW) / 2)
		local railY = math.Round(scrh * 0.4 - railH / 2)
		local cx = railX + railW / 2

		label("GIVEAWAY", jcf(15, s), cx, railY - 92 * s, C_GOLD, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, a)
		label(R.title, jcf(34, s), cx, railY - 64 * s, C_WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, a)
		label(R.n .. (R.n == 1 and " entry" or " entries"), jcf(15, s), cx, railY - 33 * s, C_MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, a)

		draw.RoundedBox(math.Round(10 * s), railX, railY, railW, railH, MutinyHUD.Fade(C_RAIL, a))

		local startS = tw / 2
		local endS = (R.land - 1) * step + tw / 2 + R.offset * tw
		local scroll = startS + (endS - startS) * easeSpin(math.Clamp(t / SPIN, 0, 1))

		local under = math.floor((scroll + gap / 2) / step) + 1
		if not landed and under ~= R.lastIndex then
			R.lastIndex = under
			local ct = CurTime()
			if ct - R.lastTick > 0.035 then
				R.lastTick = ct
				surface.PlaySound("garrysmod/ui_hover.wav")
			end
		end

		local tileY = railY + math.Round(14 * s)
		local first = math.max(1, math.floor((scroll - railW / 2) / step))
		local last = math.min(#R.seq, math.ceil((scroll + railW / 2) / step) + 1)
		local budget = { left = 4 }
		local avS = math.Round(64 * s)
		local nameFont = jcf(16, s)

		render.SetScissorRect(railX, railY, railX + railW, railY + railH, true)
		for i = first, last do
			local x = math.Round(cx - scroll + (i - 1) * step)
			if x + tw >= railX and x <= railX + railW then
				local idx = R.seq[i]
				local win = landed and i == R.land
				local fade = (landed and not win) and 0.45 or 1
				draw.RoundedBox(math.Round(6 * s), x, tileY, tw, th, MutinyHUD.Fade(win and C_GOLD or C_TILE_EDGE, a))
				draw.RoundedBox(math.Round(6 * s), x + 1, tileY + 1, tw - 2, th - 2, MutinyHUD.Fade(win and C_GOLD or C_TILE, a))
				local av = avatar(R.sids[idx], budget)
				local ax, ay = x + math.Round((tw - avS) / 2), tileY + math.Round(18 * s)
				if IsValid(av) then
					av:SetSize(avS, avS)
					av:PaintAt(ax, ay)
				else
					draw.RoundedBox(0, ax, ay, avS, avS, MutinyHUD.Fade(C_TILE_EDGE, a))
				end
				local name = MutinyHUD.TrimTo(R.names[idx] or "", nameFont, tw - 16 * s)
				draw.SimpleText(name, nameFont, x + tw / 2, tileY + th - 30 * s, MutinyHUD.Fade(win and C_INK or C_WHITE, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				if fade < 1 then
					draw.RoundedBox(math.Round(6 * s), x, tileY, tw, th, MutinyHUD.Fade(C_SHADE, a))
				end
			end
		end
		render.SetScissorRect(0, 0, 0, 0, false)

		local edgeW = math.Round(150 * s)
		surface.SetDrawColor(C_RAIL.r, C_RAIL.g, C_RAIL.b, 255 * a)
		surface.SetMaterial(edgeL)
		surface.DrawTexturedRect(railX, railY, edgeW, railH)
		surface.SetMaterial(edgeR)
		surface.DrawTexturedRect(railX + railW - edgeW, railY, edgeW, railH)

		local mw = math.max(2, math.Round(3 * s))
		draw.RoundedBox(0, math.Round(cx - mw / 2), railY - math.Round(6 * s), mw, railH + math.Round(12 * s), MutinyHUD.Fade(C_GOLD, a))
		local pw, ph = 10 * s, 12 * s
		draw.NoTexture()
		surface.SetDrawColor(C_GOLD.r, C_GOLD.g, C_GOLD.b, 255 * a)
		surface.DrawPoly({
			{ x = cx - pw, y = railY - 6 * s - ph, u = 0, v = 0 },
			{ x = cx + pw, y = railY - 6 * s - ph, u = 0, v = 0 },
			{ x = cx, y = railY - 6 * s, u = 0, v = 0 },
		})
		surface.DrawPoly({
			{ x = cx, y = railY + railH + 6 * s, u = 0, v = 0 },
			{ x = cx + pw, y = railY + railH + 6 * s + ph, u = 0, v = 0 },
			{ x = cx - pw, y = railY + railH + 6 * s + ph, u = 0, v = 0 },
		})

		if landed then
			if not R.landed then
				R.landed = true
				surface.PlaySound("garrysmod/save_load4.wav")
			end
			local k = easeIn(math.Clamp((t - SPIN) / 0.4, 0, 1)) * a
			local cw, ch = math.Round(460 * s), math.Round(92 * s)
			local x0, y0 = math.Round(cx - cw / 2), math.Round(railY + railH + 40 * s + (1 - k) * 10 * s)
			local barH = math.max(1, math.Round(4 * s))
			draw.RoundedBoxEx(math.Round(8 * s), x0, y0, cw, ch, MutinyHUD.Fade(C_PLATE, k), true, true, false, false)
			draw.RoundedBox(0, x0, y0 + ch - barH, cw, barH, MutinyHUD.Fade(C_GOLD, k))
			local pad = 18 * s
			local tx = x0 + pad
			if GV.haveAvatar and IsValid(GV.Avatar) then
				local av = math.Round(56 * s)
				GV.Avatar:SetSize(av, av)
				GV.Avatar:PaintAt(x0 + pad, y0 + math.Round((ch - barH - av) / 2))
				tx = tx + av + 14 * s
			end
			local nameFontW = jcf(28, s)
			local winner = MutinyHUD.TrimTo(R.winnerName or "", nameFontW, x0 + cw - pad - tx)
			label("WINNER", jcf(13, s), tx, y0 + 14 * s, C_GOLD, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, k)
			label(winner, nameFontW, tx, y0 + 30 * s, C_WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, k)
			label(R.title, jcf(14, s), tx, y0 + 64 * s, C_MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, k)
		end
	end)

	function GV.OpenMenu(isActive)
		if IsValid(GV.Menu) then GV.Menu:Remove() end
		local s = gvs()
		local frame = vgui.Create("XeninUI.Frame")
		frame:SetSize(460 * s, 392 * s)
		frame:Center()
		frame:MakePopup()
		frame:SetTitle("MUTINY Giveaway")
		GV.Menu = frame

		local body = frame:Add("DPanel")
		body:Dock(FILL)
		body:DockMargin(16 * s, 8 * s, 16 * s, 16 * s)
		body.Paint = nil

		GV.NewTitle = GV.NewTitle or ""
		GV.NewDuration = GV.NewDuration or 120
		GV.NewMoney = GV.NewMoney or 0

		local lblT = body:Add("DLabel")
		lblT:Dock(TOP)
		lblT:SetTall(18 * s)
		lblT:SetFont("JobCreator:14")
		lblT:SetTextColor(Color(150, 150, 150))
		lblT:SetText("PRIZE / TITLE")

		local titleBox = body:Add("DTextEntry")
		titleBox:Dock(TOP)
		titleBox:DockMargin(0, 4 * s, 0, 10 * s)
		titleBox:SetTall(34 * s)
		titleBox:SetFont("JobCreator:16")
		titleBox:SetText(GV.NewTitle)
		titleBox:SetUpdateOnType(true)
		titleBox:SetPlaceholderText("e.g. $1,000,000 Drop")
		titleBox.Paint = MutinyUI.PaintEntry
		titleBox.OnChange = function(p) GV.NewTitle = p:GetValue() end

		local lblM = body:Add("DLabel")
		lblM:Dock(TOP)
		lblM:SetTall(18 * s)
		lblM:SetFont("JobCreator:14")
		lblM:SetTextColor(Color(150, 150, 150))
		lblM:SetText("PRIZE MONEY (optional)")

		local moneyBox = body:Add("DTextEntry")
		moneyBox:Dock(TOP)
		moneyBox:DockMargin(0, 4 * s, 0, 10 * s)
		moneyBox:SetTall(34 * s)
		moneyBox:SetFont("JobCreator:16")
		moneyBox:SetNumeric(true)
		moneyBox:SetText((GV.NewMoney and GV.NewMoney > 0) and tostring(GV.NewMoney) or "")
		moneyBox:SetUpdateOnType(true)
		moneyBox:SetPlaceholderText("0 = no money prize")
		moneyBox.Paint = MutinyUI.PaintEntry
		moneyBox.OnChange = function(p)
			local n = tonumber((string.gsub(p:GetValue() or "", "[^%d]", ""))) or 0
			GV.NewMoney = math.Clamp(math.floor(n), 0, 1000000000000)
		end

		local lblD = body:Add("DLabel")
		lblD:Dock(TOP)
		lblD:SetTall(18 * s)
		lblD:SetFont("JobCreator:14")
		lblD:SetTextColor(Color(150, 150, 150))
		lblD:SetText("TIME UNTIL DRAW")

		local durRow = body:Add("Panel")
		durRow:Dock(TOP)
		durRow:DockMargin(0, 4 * s, 0, 10 * s)
		durRow:SetTall(34 * s)
		durRow.Paint = nil
		local durLabel
		local presets = {{"30s", 30}, {"1m", 60}, {"2m", 120}, {"5m", 300}, {"10m", 600}}
		local bw = 1 / #presets
		for i, p in ipairs(presets) do
			local b = MutinyUI.FlatButton(durRow, p[1], Color(50, 50, 54), "JobCreator:14")
			b.DoClick = function()
				GV.NewDuration = p[2]
				if IsValid(durLabel) then durLabel:SetText("Draw in " .. p[1]) end
			end
			b.PerformLayout = function(s2, w, h)
				local rw = durRow:GetWide()
				s2:SetPos((i - 1) * rw * bw + (i - 1) * 4, 0)
				s2:SetSize(rw * bw - 4, h)
			end
		end

		durLabel = body:Add("DLabel")
		durLabel:Dock(TOP)
		durLabel:SetTall(20 * s)
		durLabel:SetFont("JobCreator:14")
		durLabel:SetTextColor(Color(190, 190, 190))
		durLabel:SetContentAlignment(5)
		durLabel:SetText("Draw in 2m")

		local startBtn = MutinyUI.FlatButton(body, isActive and "A giveaway is already running" or "Start Giveaway", isActive and Color(80, 80, 84) or XeninUI.Theme.Green, "JobCreator:17")
		startBtn:Dock(BOTTOM)
		startBtn:SetTall(40 * s)
		startBtn:DockMargin(0, 6 * s, 0, 0)
		if not isActive then
			startBtn.DoClick = function()
				local t = string.Trim(GV.NewTitle or "")
				if t == "" then
					surface.PlaySound("buttons/button10.wav")
					if IsValid(titleBox) then titleBox:RequestFocus() end
					return
				end
				net.Start("MutinyAdminGiveaway.Create")
					net.WriteString(t:sub(1, 64))
					net.WriteUInt(math.Clamp(GV.NewDuration or 120, 30, 7200), 16)
					net.WriteDouble(GV.NewMoney or 0)
				net.SendToServer()
				frame:Remove()
			end
		end

		if isActive then
			local cancelBtn = MutinyUI.FlatButton(body, "Cancel current giveaway", XeninUI.Theme.Red, "JobCreator:16")
			cancelBtn:Dock(BOTTOM)
			cancelBtn:SetTall(34 * s)
			cancelBtn:DockMargin(0, 6 * s, 0, 0)
			cancelBtn.DoClick = function()
				net.Start("MutinyAdminGiveaway.Cancel")
				net.SendToServer()
				frame:Remove()
			end
		end
	end

	local createPanel, removePanel, startWheel, openMenu = GV.CreatePanel, GV.RemovePanel, GV.StartWheel, GV.OpenMenu

	local function recvState()
		local active = net.ReadBool()
		if active then
			local endCur = net.ReadFloat()
			local window = net.ReadUInt(16)
			local title = net.ReadString()
			local count = net.ReadUInt(16)
			if IsValid(GV.Panel) then
				GV.Panel.EndCur = endCur
				GV.Panel.Window = (window and window > 0) and window or 120
				GV.Panel.Title = title
				GV.Panel.Count = count
			else
				createPanel(endCur, window, title, count)
			end
		else
			removePanel()
		end
	end

	local function recvReel()
		local title = net.ReadString()
		local winnerName = net.ReadString()
		local winnerSID = net.ReadString()
		local winnerIndex = net.ReadUInt(16)
		local n = net.ReadUInt(16)
		local names, sids = {}, {}
		for i = 1, n do names[i] = net.ReadString() sids[i] = net.ReadString() end
		startWheel({ title = title, winnerName = winnerName, winnerSID = winnerSID, winnerIndex = winnerIndex, names = names, sids = sids })
	end

	local function recvOpen()
		openMenu(net.ReadBool())
	end

	local function install()
		hook.Remove("HUDPaint", "MTGiveaway.Wheel")
		GV.CreatePanel, GV.RemovePanel, GV.StartWheel, GV.OpenMenu = createPanel, removePanel, startWheel, openMenu
		net.Receive("MutinyAdminGiveaway.State", recvState)
		net.Receive("MutinyAdminGiveaway.Reel", recvReel)
		net.Receive("MutinyAdminGiveaway.OpenMenu", recvOpen)
	end

	install()
	timer.Simple(20, install)
	hook.Add("InitPostEntity", "MutinyGiveaway.Install", function() timer.Simple(10, install) end)
end

do
	MutinyHUD.HearLine = MutinyHUD.HearLine or {}
	local HL = MutinyHUD.HearLine

	HL.typing = HL.typing == true
	HL.voice = HL.voice == true
	HL.words = HL.words or {}
	HL.next = 0

	local C_MUTED = Color(170, 170, 176)
	local C_NOBODY = Color(252, 29, 59)
	local C_EVERYONE = Color(88, 209, 187)
	local C_VOICE = Color(46, 204, 113)
	local C_TALK = Color(225, 225, 225)
	local C_SHADOW = Color(0, 0, 0, 190)
	local C_LINE = Color(20, 20, 22, 235)
	local C_DIVIDE = Color(255, 255, 255, 18)
	local OOC = { ["/ooc"] = true, ["//"] = true, ["/a"] = true, ["/advert"] = true }

	local function Configs()
		local fn = DarkRP and DarkRP.addChatReceiver
		if not isfunction(fn) then return end
		for i = 1, 8 do
			local name, value = debug.getupvalue(fn, i)
			if not name then return end
			if name == "receiverConfigs" then return value end
		end
	end

	local function Readable(col)
		if 0.299 * col.r + 0.587 * col.g + 0.114 * col.b >= 90 then return col end
		return C_MUTED
	end

	local function Refresh()
		local configs = Configs()
		if not configs then HL.list = nil return end

		local prefix = string.lower(HL.words[1] or "")
		local config
		if HL.typing then
			config = configs[prefix] or configs[""]
			HL.mode = OOC[prefix] and "ooc" or "talk"
		else
			config = configs["speak"]
			HL.mode = "voice"
		end
		if not config or not isfunction(config.hearFunc) then HL.list = nil return end

		local lp = LocalPlayer()
		local origin = lp:GetPos()
		local list = {}
		for _, ply in ipairs(player.GetAll()) do
			if ply ~= lp and IsValid(ply) and not ply:GetNoDraw() and not hook.Run("chatHideRecipient", ply) then
				local ok, val = pcall(config.hearFunc, ply, HL.words)
				if not ok or val == nil then HL.list = nil return end
				if val == true then list[#list + 1] = ply end
			end
		end

		table.sort(list, function(a, b) return origin:DistToSqr(a:GetPos()) < origin:DistToSqr(b:GetPos()) end)
		HL.list = list
		HL.everyone = #list > 0 and #list >= player.GetCount() - 1
	end

	local function Text(str, font, x, y, col)
		draw.SimpleText(str, font, x + 1, y + 1, C_SHADOW, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(str, font, x, y, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		surface.SetFont(font)
		return (surface.GetTextSize(str))
	end

	hook.Add("HUDShouldDraw", "MutinyHUD.HearLine", function(name)
		if name == "DarkRP_ChatReceivers" then return false end
	end)

	hook.Add("StartChat", "MutinyHUD.HearLine", function()
		HL.typing = true
		HL.words = {}
		HL.next = 0
	end)

	hook.Add("FinishChat", "MutinyHUD.HearLine", function()
		HL.typing = false
		HL.next = 0
	end)

	hook.Add("ChatTextChanged", "MutinyHUD.HearLine", function(text)
		HL.words = string.Explode(" ", text or "")
		HL.next = 0
	end)

	hook.Add("PlayerStartVoice", "MutinyHUD.HearLine", function(ply)
		if ply ~= LocalPlayer() then return end
		HL.voice = true
		HL.next = 0
	end)

	hook.Add("PlayerEndVoice", "MutinyHUD.HearLine", function(ply)
		if ply ~= LocalPlayer() then return end
		HL.voice = false
		HL.next = 0
	end)

	local function Names(list, font, tx, mid, limit)
		tx = tx + Text("Heard by ", font, tx, mid, C_MUTED)
		surface.SetFont(font)
		for i, ply in ipairs(list) do
			if IsValid(ply) then
				local name = ply:Nick() .. (i < #list and "," or "")
				local rest = #list - i
				local nameW = surface.GetTextSize(name)
				local moreW = rest > 0 and surface.GetTextSize(" and " .. rest .. " more") or 0
				if i > 1 and tx + nameW + moreW > limit then
					Text("and " .. (#list - i + 1) .. " more", font, tx, mid, C_MUTED)
					return
				end
				tx = tx + Text(name, font, tx, mid, Readable(team.GetColor(ply:Team()))) + surface.GetTextSize(" ")
				surface.SetFont(font)
			end
		end
	end

	local function RowIcon(mat, col, tx, mid, size)
		if not mat then return end
		surface.SetMaterial(mat)
		surface.SetDrawColor(col.r, col.g, col.b, 255)
		surface.DrawTexturedRect(tx, math.Round(mid - size / 2), size, size)
	end

	hook.Add("HUDPaint", "MutinyHUD.HearLine", function()
		if not HL.typing and not HL.voice then return end

		local now = RealTime()
		if now >= HL.next then
			HL.next = now + 0.2
			Refresh()
		end

		local list = HL.list
		local radioLabel, radioAccent, radioIcon, radioList
		if HL.voice and MutinyRadio and MutinyRadio.HearRow then
			radioLabel, radioAccent, radioIcon, radioList = MutinyRadio.HearRow()
		end
		if not list and not radioLabel then return end

		local x, y = chat.GetChatBoxPos()
		local cw = chat.GetChatBoxSize()
		if not x or not cw or cw <= 0 then return end

		local ss = MutinyHUD.DesignScale()
		local h = math.Round(30 * ss)
		local rows = (list and 1 or 0) + (radioLabel and 1 or 0)
		local top = y - h * rows
		local alone = not HL.typing
		local font = MutinyHUD.Font(15, ss)
		local size = math.Round(14 * ss)
		local pad = math.Round(12 * ss)
		local limit = x + cw - pad

		MutinyHUD.Blur(x, top, cw, h * rows)
		local theme = scb and scb.SUI
		local bg = theme and isfunction(theme.GetColor) and theme.GetColor("header")
		draw.RoundedBoxEx(math.Round(6 * ss), x, top, cw, h * rows, istable(bg) and bg or C_LINE, true, true, alone, alone)
		surface.SetDrawColor(C_DIVIDE)
		if not alone then
			surface.DrawRect(x + math.Round(10 * ss), y - 1, cw - math.Round(20 * ss), 1)
		end
		if rows > 1 then
			surface.DrawRect(x + math.Round(10 * ss), top + h, cw - math.Round(20 * ss), 1)
		end

		if radioLabel then
			local mid = top + h / 2
			local tx = x + pad
			RowIcon(radioIcon, radioAccent, tx, mid, size)
			tx = tx + size + math.Round(8 * ss)
			tx = tx + Text(radioLabel, font, tx, mid, radioAccent) + math.Round(10 * ss)
			if radioList and #radioList == 0 then
				Text("Nobody is listening", font, tx, mid, C_NOBODY)
			elseif radioList then
				Names(radioList, font, tx, mid, limit)
			end
		end

		if not list then return end

		local mode = HL.mode
		local accent = (#list == 0 and C_NOBODY) or (mode == "voice" and C_VOICE) or ((mode == "ooc" or HL.everyone) and C_EVERYONE) or C_TALK
		local mid = y - h / 2
		local tx = x + pad
		RowIcon(MutinyHUD.Icon(mode == "voice" and "mty_hear_voice" or (mode == "ooc" and "mty_hear_ooc" or "mty_hear_talk")), accent, tx, mid, size)
		tx = tx + size + math.Round(8 * ss)

		if #list == 0 then
			Text("Nobody can hear you", font, tx, mid, C_NOBODY)
			return
		end
		if HL.everyone or mode == "ooc" then
			Text("Everyone can hear you", font, tx, mid, C_EVERYONE)
			return
		end

		Names(list, font, tx, mid, limit)
	end)
end

