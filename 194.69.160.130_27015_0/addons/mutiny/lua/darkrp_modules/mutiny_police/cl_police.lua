-- oink.industries
-- lua source: addons/mutiny/lua/darkrp_modules/mutiny_police/cl_police.lua
MutinyPolice = MutinyPolice or {}

local MP = MutinyPolice

MP.Notices = MP.Notices or {}

for i = #MP.Notices, 1, -1 do
	local panel = MP.Notices[i]

	if IsValid(panel) then
		MutinyHUD.BannerRelease(panel)
		panel:Remove()
	end

	MP.Notices[i] = nil
end

local WANTED, CLEARED, WARRANT, ARRESTED = 1, 2, 3, 4

local PLATE_H = 58
local PRIORITY = 80
local MAX = 3

local WHITE = Color(255, 255, 255)
local LIGHT = Color(205, 205, 205)
local MUTED = Color(140, 140, 140)

local STYLE = {
	[WANTED] = { accent = Color(252, 29, 59), icon = "icon16/error.png", life = 7 },
	[CLEARED] = { accent = Color(30, 215, 96), icon = "icon16/tick.png", life = 5 },
	[WARRANT] = { accent = Color(241, 196, 15), icon = "icon16/magnifier.png", life = 7 },
	[ARRESTED] = { accent = Color(0, 138, 255), icon = "icon16/shield.png", life = 7 },
}

local mats = {}

for _, style in pairs(STYLE) do
	mats[style.icon] = Material(style.icon, "smooth mips")
end

local function Icon(path)
	if MutinyEvent and MutinyEvent.HQIcon then
		local hq = MutinyEvent.HQIcon(path)
		if hq then return hq end
	end

	local mat = mats[path]

	if not mat then
		mat = Material(path, "smooth mips")
		mats[path] = mat
	end

	return mat
end

local function Clock(seconds)
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function Describe(kind, mine, name, actor, reason)
	local by = actor ~= "" and ("by " .. actor) or ""
	local shown = mine and "" or name

	if kind == WANTED then
		return mine and "You are wanted" or "Wanted", shown, reason, by
	elseif kind == CLEARED then
		return mine and "You are no longer wanted" or "No longer wanted", shown, "", actor ~= "" and ("Revoked by " .. actor) or "Wanted time ran out"
	elseif kind == WARRANT then
		return mine and "Search warrant on you" or "Search warrant", shown, reason, by
	end

	return mine and "You have been arrested" or "Arrested", shown, "", by
end

local function ConsoleLine(kind, name, actor, reason)
	local who = actor ~= "" and actor or DarkRP.getPhrase("disconnected_player")

	if kind == WANTED then
		return DarkRP.getPhrase("wanted_by_police_print", who, name, reason)
	elseif kind == WARRANT then
		return DarkRP.getPhrase("warrant_ordered", who, name, reason)
	elseif kind == CLEARED then
		return actor ~= "" and DarkRP.getPhrase("wanted_revoked", name, actor) or DarkRP.getPhrase("wanted_expired", name)
	end
end

local function Layout(self, w, s)
	local pad = math.Round(18 * s)
	local textX = pad + math.Round(20 * s) + math.Round(12 * s)
	local big = MutinyHUD.Font(20, s)
	local small = MutinyHUD.Font(15, s)
	local value = MutinyHUD.Font(24, s)
	local budget = w - textX - pad

	if self.Value then
		surface.SetFont(value)
		budget = budget - surface.GetTextSize("00:00") - math.Round(14 * s)
	end

	self.Line1 = MutinyHUD.LayoutSegments({
		{ text = self.Title, col = self.Accent },
		{ text = self.Name, col = WHITE },
	}, big, budget)

	self.Left2, self.Right2, self.Right2W, self.Left2Muted = nil, nil, 0, false

	if self.Reason ~= "" and self.Tail ~= "" then
		local tail, tailW = MutinyHUD.TrimTo(self.Tail, small, budget * 0.45)
		self.Right2, self.Right2W = tail, tailW
		self.Left2 = MutinyHUD.TrimTo(self.Reason, small, budget - tailW - math.Round(16 * s))
	elseif self.Reason ~= "" then
		self.Left2 = MutinyHUD.TrimTo(self.Reason, small, budget)
	elseif self.Tail ~= "" then
		self.Left2 = MutinyHUD.TrimTo(self.Tail, small, budget)
		self.Left2Muted = true
	end

	self.Pad = pad
	self.TextX = textX
	self.BigFont = big
	self.SmallFont = small
	self.ValueFont = value
	self.LayoutScale = s
end

local function Paint(self, w, h)
	local s = ScrH() / 1080
	local now = CurTime()
	local accent = self.Accent

	MutinyHUD.EventPlate(self, w, h, accent, { ss = s, blur = 1, frac = (self.Dies - now) / math.max(self.Dies - self.Born, 0.01) })

	if self.LayoutScale ~= s then
		Layout(self, w, s)
	end

	local pad = self.Pad
	local body = h - math.max(1, math.Round(4 * s))
	local icon = math.Round(20 * s)
	local twoLines = self.Left2 ~= nil and self.Left2 ~= ""
	local y1 = twoLines and math.Round(body * 0.37) or math.Round(body * 0.5)
	local y2 = math.Round(body * 0.7)

	surface.SetMaterial(Icon(self.IconPath))
	surface.SetDrawColor(accent.r, accent.g, accent.b, 255)
	surface.DrawTexturedRect(pad, math.Round((body - icon) * 0.5), icon, icon)

	for _, seg in ipairs(self.Line1) do
		draw.SimpleText(seg.text, self.BigFont, self.TextX + seg.x, y1, seg.col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	if twoLines then
		draw.SimpleText(self.Left2, self.SmallFont, self.TextX, y2, self.Left2Muted and MUTED or LIGHT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	if self.Right2 then
		draw.SimpleText(self.Right2, self.SmallFont, w - pad, y2, MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	if self.Value then
		local text = self.EndsAt and Clock(self.EndsAt - now) or self.Value
		draw.SimpleText(text, self.ValueFont, w - pad, math.Round(body * 0.5), WHITE, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end
end

local function Drop(panel, fast)
	if not IsValid(panel) or panel.Dropping then return end

	panel.Dropping = true
	panel:AlphaTo(0, fast and 0.15 or 0.3, 0, function()
		if IsValid(panel) then
			MutinyHUD.BannerRelease(panel)
			panel:Remove()
		end
	end)
end

local function Push(kind, target, name, actor, reason, seconds)
	local style = STYLE[kind]
	if not style then return end

	local mine = IsValid(target) and target == LocalPlayer()
	local now = CurTime()
	local live = {}

	for i = #MP.Notices, 1, -1 do
		if not IsValid(MP.Notices[i]) then
			table.remove(MP.Notices, i)
		end
	end

	for _, other in ipairs(MP.Notices) do
		if other.Kind == kind and other.Target == target and now - other.Born < 1.5 then return end
		if not other.Dropping then live[#live + 1] = other end
	end

	for i = 1, #live - MAX + 1 do
		Drop(live[i], true)
	end

	MP.Seq = (MP.Seq or 0) + 1

	local title, shown, why, tail = Describe(kind, mine, name, actor, reason)
	local s = ScrH() / 1080
	local panel = vgui.Create("DPanel")

	panel:SetSize(math.Round(ScrW() * 0.28), math.Round(PLATE_H * s))
	panel:SetMouseInputEnabled(false)
	panel:SetAlpha(0)
	MutinyHUD.BannerSlot(panel, PRIORITY + MP.Seq * 0.0001)
	panel:AlphaTo(255, 0.25)

	panel.Kind = kind
	panel.Target = target
	panel.Accent = style.accent
	panel.IconPath = style.icon
	panel.Title = title
	panel.Name = shown
	panel.Reason = why
	panel.Tail = tail
	panel.Born = now
	panel.Dies = now + style.life + (mine and 3 or 0)

	if kind == ARRESTED and seconds > 0 then
		panel.Value = Clock(seconds)
		panel.EndsAt = mine and now + seconds or nil
	end

	panel.Paint = Paint

	MP.Notices[#MP.Notices + 1] = panel

	timer.Simple(panel.Dies - now, function()
		Drop(panel)
	end)
end

MP.Push = Push

net.Receive("MutinyPolice.Notice", function()
	local kind = net.ReadUInt(3)
	local target = net.ReadEntity()
	local name = net.ReadString()
	local actor = net.ReadString()
	local reason = net.ReadString()
	local seconds = net.ReadUInt(16)

	local line = ConsoleLine(kind, name, actor, reason)
	if line then print(line) end

	if kind == ARRESTED and IsValid(target) and target == LocalPlayer() then
		MP.ArrestEnds = CurTime() + seconds
	end

	Push(kind, target, name, actor, reason, seconds)
end)

do
	local ID = "police_arrested"
	local chip = { text = "Arrested", color = Color(0, 138, 255) }

	timer.Create("MutinyPolice.ArrestChip", 0.5, 0, function()
		if not MutinyEvent or not MutinyEvent.SetChip then return end

		local me = LocalPlayer()
		local arrested = IsValid(me) and me.getDarkRPVar and me:getDarkRPVar("Arrested")

		if not arrested then
			if MutinyEvent.CustomChips[ID] then
				MutinyEvent.RemoveChip(ID)
			end
			return
		end

		local left = MP.ArrestEnds and MP.ArrestEnds - CurTime()
		chip.text = (left and left > 0) and ("Arrested " .. Clock(left)) or "Arrested"

		if MutinyEvent.CustomChips[ID] ~= chip then
			chip.icon = "icon16/shield.png"
			MutinyEvent.SetChip(ID, chip)
		end
	end)
end

do
	local LD = MP.Lockdown or {}
	MP.Lockdown = LD

	local RED = Color(255, 81, 81)
	local PLATE = Color(39, 42, 49, 220)
	local GRAD = Material("purgegrad/purgegradient.png", "smooth")
	local flash = Color(255, 50, 50, 255)

	local function Release()
		local panel = LD.panel
		LD.panel = nil

		if IsValid(panel) then
			MutinyHUD.BannerRelease(panel)
			panel:Remove()
		end
	end

	local function Paint(self, w, h)
		if not LD.active and (timer.TimeLeft("lockdownTime") or 600) <= 540 then
			LD.active = true
		end

		flash.r = 255 * math.abs(math.sin(CurTime() * 2))

		local active = LD.active
		local line = active and RED or flash

		surface.SetDrawColor(line)
		surface.SetMaterial(GRAD)
		surface.DrawTexturedRectRotated(w * 0.5, h * 0.5, h + 2, w + 2, 90)

		draw.RoundedBox(0, 0, 0, w, h, PLATE)
		draw.RoundedBox(0, 0, h - 3, w, 3, line)

		if Eradication and Eradication.Materials and Eradication.Materials.LOCK then
			surface.SetDrawColor(flash)
			surface.SetMaterial(Eradication.Materials.LOCK)
			surface.DrawTexturedRect(10, 8, 40, 40)
			surface.DrawTexturedRect(w - 50, 8, 40, 40)
		end

		local clock = Eradication and Eradication.SecondsToClock

		if active then
			draw.SimpleText("Lockdown Active!", "JobCreator:25", w * 0.5, h * 0.25, RED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			if clock then
				draw.SimpleText(clock(timer.TimeLeft("lockdownTime") or 0), "JobCreator:25", w * 0.5, h * 0.68, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		else
			draw.SimpleText("Lockdown Commencing - Return to your homes!", "JobCreator:20", w * 0.5, h * 0.25, RED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			if clock then
				draw.SimpleText(clock(timer.TimeLeft("lockdownStatus") or 0), "JobCreator:25", w * 0.5, h * 0.68, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end
	end

	local function Create()
		Release()

		local panel = vgui.Create("DPanel")
		panel:SetSize(ScrW() * 0.28, 60)
		panel:SetMouseInputEnabled(false)
		MutinyHUD.BannerSlot(panel, 25)
		panel.Paint = Paint

		LD.panel = panel
	end

	local function Install()
		function LockdownHUD()
			LD.active = false
			timer.Create("lockdownStatus", 60, 0, function() LD.active = true end)
			timer.Create("lockdownTime", 600, 0, function() LD.active = true end)
			Create()
		end

		net.Receive("lockdownEnded", function()
			Release()
		end)
	end

	if GAMEMODE then
		Install()
	else
		hook.Add("PostGamemodeLoaded", "MutinyPolice.Lockdown", function()
			Install()
		end)
	end

	if IsValid(LD.panel) then
		LD.panel.Paint = Paint
	end

	local function Legacy(panel)
		if not IsValid(panel) or panel.MutinyBannerSlotted or not isfunction(panel.Paint) then return false end

		local info = debug.getinfo(panel.Paint, "S")
		return info ~= nil and string.find(info.short_src, "hud/cl_hud.lua", 1, true) ~= nil
	end

	local found = false

	for _, root in ipairs({ vgui.GetWorldPanel(), GetHUDPanel() }) do
		if IsValid(root) then
			for _, child in ipairs(root:GetChildren()) do
				if Legacy(child) then
					child:Remove()
					found = true
				end
			end
		end
	end

	if found and not IsValid(LD.panel) and GetGlobalBool("DarkRP_LockDown") then
		LD.active = false
		Create()
	end
end

do
	local WR = MP.Warrant or {}
	MP.Warrant = WR

	local MAX_REASON = 200

	local C = {
		Text = Color(255, 255, 255),
		Body = Color(220, 220, 220),
		Muted = Color(150, 150, 150),
		Faint = Color(105, 105, 105),
		Red = Color(230, 58, 64),
		Row = Color(49, 49, 49),
		RowSel = Color(56, 56, 56),
	}

	local KINDS = {
		confirm = { Color(46, 204, 113), Color(60, 220, 128), Color(21, 21, 21) },
		disabled = { Color(30, 30, 30), Color(30, 30, 30), Color(105, 105, 105) },
	}

	local function S(v)
		return math.Round(v * (ScrH() / 1080))
	end

	local function jf(n)
		return "JobCreator:" .. math.Clamp(math.Round(n * (ScrH() / 1080)), 12, 100)
	end

	local function Card(pnl)
		pnl.Paint = function(s, w, h)
			draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
		end
	end

	local function Label(parent, text, right)
		local pnl = parent:Add("Panel")
		pnl:Dock(TOP)
		pnl:SetTall(S(22))
		pnl:DockMargin(0, 0, S(6), S(8))
		pnl.Paint = function(s, w, h)
			draw.SimpleText(text, jf(14), S(2), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			if right then
				local value, col = right()
				draw.SimpleText(value, jf(14), w - S(2), h / 2, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			end
		end
		return pnl
	end

	local function Entry(parent, placeholder)
		local entry = parent:Add("XeninUI.TextEntry")
		entry:Dock(TOP)
		entry:SetTall(S(38))
		entry:DockMargin(0, 0, S(6), S(8))
		entry:SetPlaceholder(placeholder)
		entry:SetBackgroundColor(XeninUI.Theme.Background)
		entry:SetFont(jf(16))
		entry.OnValueChange = function() end
		return entry
	end

	local function SetKind(btn, kind)
		if btn.Kind == kind then return end

		local def = KINDS[kind]
		btn.Kind = kind
		if btn.EndAnimations then btn:EndAnimations() end
		btn:SetSolidColor(def[1])
		btn:SetHoverColor(def[2])
		btn:SetTextColor(def[3])
		btn.TextCol = def[3]
		btn:SetCursor(kind == "disabled" and "arrow" or "hand")
	end

	local teamCols = {}

	local function TeamCol(t)
		if teamCols[t] then return teamCols[t] end

		local col = team.GetColor(t)
		local k = 255 / math.max(col.r, col.g, col.b, 1)
		teamCols[t] = Color(Lerp(0.3, col.r * k, 255), Lerp(0.3, col.g * k, 255), Lerp(0.3, col.b * k, 255))

		return teamCols[t]
	end

	local function Mayors()
		local out = {}

		for _, ply in ipairs(player.GetAll()) do
			local job = RPExtraTeams and RPExtraTeams[ply:Team()]
			if job and job.mayor then out[#out + 1] = ply end
		end

		return out
	end

	local function Status(target, reason)
		local me = LocalPlayer()

		if not me:isCP() then return "Only police can issue search warrants", false end
		if not me:Alive() then return "You need to be alive to issue a warrant", false end
		if not IsValid(target) then return "Pick a suspect from the list", false, true end
		if reason == "" then return "Say why you want to search them", false, true end

		local job = RPExtraTeams and RPExtraTeams[me:Team()]
		if job and job.mayor then return "You are the mayor, so it goes straight through.", true end

		local mayors = Mayors()
		if #mayors == 1 then
			local name = mayors[1]:Nick()
			if not string.find(string.lower(name), "^mayor") then name = "Mayor " .. name end
			return name .. " has to approve it.", true
		end
		if #mayors > 1 then return "A mayor has to approve it.", true end

		return "No mayor online, so it goes straight through.", true
	end

	local function Roster()
		local me = LocalPlayer()
		local out = {}

		for _, ply in ipairs(player.GetAll()) do
			if ply ~= me then out[#out + 1] = ply end
		end

		table.sort(out, function(a, b)
			local wa = a:getDarkRPVar("wanted") and 1 or 0
			local wb = b:getDarkRPVar("wanted") and 1 or 0
			if wa ~= wb then return wa > wb end
			return string.lower(a:Nick()) < string.lower(b:Nick())
		end)

		return out
	end

	local function Row(frame, list, ply)
		local row = list:Add("DButton")
		row:SetText("")
		row:Dock(TOP)
		row:SetTall(S(50))
		row:DockMargin(0, 0, S(6), S(6))
		row:SetCursor("hand")
		row.Player = ply

		local avatar = row:Add("XeninUI.Avatar")
		avatar:SetMouseInputEnabled(false)
		avatar:SetVertices(90)
		if IsValid(avatar.avatar) then
			avatar.avatar:SetMouseInputEnabled(false)
			avatar:SetPlayer(ply, 64)
		end

		row.PerformLayout = function(s, w, h)
			local size = S(34)
			avatar:SetSize(size, size)
			avatar:SetPos(S(8), math.Round((h - size) / 2))
			s.FitW = nil
		end

		row.Refresh = function(s)
			s.Name = ply:Nick()
			s.Search = string.lower(s.Name)
			s.Job = ply:getDarkRPVar("job") or team.GetName(ply:Team())
			s.JobCol = TeamCol(ply:Team())
			s.Wanted = ply:getDarkRPVar("wanted") and true or false
			s.FitW = nil
			s.NextRefresh = RealTime() + 0.5
		end

		row:Refresh()

		row.Think = function(s)
			if not IsValid(ply) then
				if frame.Target == ply then frame.Target = nil end
				s:Remove()
				return
			end

			if RealTime() >= s.NextRefresh then s:Refresh() end
		end

		row.Paint = function(s, w, h)
			local sel = frame.Target == ply
			s.HoverAmt = Lerp(FrameTime() * 12, s.HoverAmt or 0, (s:IsHovered() and not sel) and 1 or 0)

			draw.RoundedBox(S(6), 0, 0, w, h, sel and C.RowSel or C.Row)
			if s.HoverAmt > 0.01 then
				draw.RoundedBox(S(6), 0, 0, w, h, ColorAlpha(color_white, 8 * s.HoverAmt))
			end

			local textX = S(54)
			local right = w - S(12)

			if s.Wanted then
				local font = jf(13)
				surface.SetFont(font)
				local pw = surface.GetTextSize("Wanted") + S(16)
				local ph = S(20)
				draw.RoundedBox(ph / 2, right - pw, math.Round((h - ph) / 2), pw, ph, XeninUI.Theme.Background)
				draw.SimpleText("Wanted", font, right - pw / 2, h / 2, C.Red, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				right = right - pw - S(10)
			end

			if s.FitW ~= right then
				s.FitW = right
				s.NameFit = MutinyHUD.TrimTo(s.Name, jf(16), right - textX)
				s.JobFit = MutinyHUD.TrimTo(s.Job, jf(13), right - textX)
			end

			draw.SimpleText(s.NameFit, jf(16), textX, h / 2 + S(1), sel and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
			draw.SimpleText(s.JobFit, jf(13), textX, h / 2 + S(2), s.JobCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end

		row.DoClick = function()
			frame.Target = ply
			if IsValid(frame.Reason) then frame.Reason.textentry:RequestFocus() end
		end

		return row
	end

	function WR.Open()
		if IsValid(WR.Menu) then WR.Menu:Remove() end

		local frame = vgui.Create("XeninUI.Frame")
		WR.Menu = frame
		frame:SetSize(S(520), math.min(S(640), ScrH() - S(40)))
		frame:Center()
		frame:SetTitle("Search Warrant")
		frame:MakePopup()
		frame:SetAlpha(0)
		frame:AlphaTo(255, 0.18, 0)

		local bottom = frame:Add("Panel")
		bottom:Dock(BOTTOM)
		bottom:SetTall(S(176))
		bottom:DockMargin(S(16), S(10), S(16), S(16))
		bottom:DockPadding(S(12), S(12), S(6), S(12))
		Card(bottom)

		local picker = frame:Add("Panel")
		picker:Dock(FILL)
		picker:DockMargin(S(16), S(14), S(16), 0)
		picker:DockPadding(S(12), S(12), S(6), S(12))
		Card(picker)

		Label(picker, "SUSPECT")

		local search = Entry(picker, "Search by name")
		search:SetUpdateOnType(true)
		frame.Search = search

		local list = picker:Add("XeninUI.ScrollPanel")
		list:Dock(FILL)

		frame.Rows = {}

		for _, ply in ipairs(Roster()) do
			frame.Rows[#frame.Rows + 1] = Row(frame, list, ply)
		end

		frame.Shown = #frame.Rows

		list.PaintOver = function(s, w, h)
			if frame.Shown > 0 then return end
			draw.SimpleText(#frame.Rows == 0 and "Nobody else is online" or "No players match", jf(15), w / 2, S(40), C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		local function Filter(text)
			text = string.lower(string.Trim(text or ""))
			local shown = 0

			for _, row in ipairs(frame.Rows) do
				if IsValid(row) then
					local on = text == "" or string.find(row.Search, text, 1, true) ~= nil
					row:SetVisible(on)
					if on then shown = shown + 1 end
				end
			end

			frame.Shown = shown
			list:InvalidateLayout()
		end

		search.OnValueChange = function(s, text)
			Filter(text)
		end

		search.textentry.OnEnter = function()
			for _, row in ipairs(frame.Rows) do
				if IsValid(row) and row:IsVisible() then
					row:DoClick()
					return
				end
			end
		end

		local reason

		Label(bottom, "REASON", function()
			local n = IsValid(reason) and #reason:GetText() or 0
			return n .. " / " .. MAX_REASON, n >= MAX_REASON and C.Red or C.Faint
		end)

		reason = Entry(bottom, "What are you searching them for?")
		frame.Reason = reason

		reason.textentry.AllowInput = function(s)
			return #s:GetText() >= MAX_REASON
		end

		local status = bottom:Add("Panel")
		status:Dock(TOP)
		status:SetTall(S(24))
		status:DockMargin(0, 0, S(6), S(8))
		status.Paint = function(s, w, h)
			local font = jf(14)

			if frame.StatusOk and IsValid(frame.Target) then
				local segs = MutinyHUD.LayoutSegments({
					{ text = "For", col = C.Muted },
					{ text = frame.Target:Nick() .. ".", col = C.Body },
					{ text = frame.StatusText, col = C.Muted },
				}, font, w - S(4))

				for _, seg in ipairs(segs) do
					draw.SimpleText(seg.text, font, S(2) + seg.x, h / 2, seg.col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				end

				return
			end

			local col = frame.StatusSoft and C.Faint or C.Red
			draw.SimpleText(MutinyHUD.TrimTo(frame.StatusText or "", font, w - S(4)), font, S(2), h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end

		local submit = bottom:Add("XeninUI.ButtonV2")
		submit:Dock(BOTTOM)
		submit:SetTall(S(42))
		submit:DockMargin(0, 0, S(6), 0)
		submit:SetText("")
		if submit.SetRoundness then submit:SetRoundness(S(6)) end
		SetKind(submit, "disabled")

		submit.PaintOver = function(s, w, h)
			draw.SimpleText("ISSUE WARRANT", jf(16), w / 2, h / 2, s.TextCol or color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		local function Submit()
			if not frame.StatusOk or frame.Sent then return end

			local target = frame.Target
			local text = string.sub(string.Trim(reason:GetText()), 1, MAX_REASON)
			if not IsValid(target) or text == "" then return end

			frame.Sent = true

			net.Start("SubmitWarrant")
				net.WriteString(target:SteamID())
				net.WriteString(text)
			net.SendToServer()

			frame:AlphaTo(0, 0.15, 0, function()
				if IsValid(frame) then frame:Remove() end
			end)
		end

		submit.DoClick = Submit
		reason.textentry.OnEnter = Submit

		bottom.Think = function()
			local text, ok, soft = Status(frame.Target, string.Trim(reason:GetText()))
			frame.StatusText, frame.StatusOk, frame.StatusSoft = text, ok, soft
			SetKind(submit, (ok and not frame.Sent) and "confirm" or "disabled")
		end

		search.textentry:RequestFocus()
	end

	local function Install()
		net.Receive("OpenWarrantMenu", function()
			WR.Open()
		end)
	end

	if GAMEMODE then
		Install()
	else
		hook.Add("PostGamemodeLoaded", "MutinyPolice.Warrant", function()
			Install()
		end)
	end
end

