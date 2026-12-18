-- oink.industries
-- lua source: addons/mutiny/lua/entities/rprotect_scanner/cl_init.lua
include("shared.lua")
include("sh_config.lua")

local pairs = pairs
local ipairs = ipairs
local LocalPlayer = LocalPlayer
local CurTime = CurTime
local EyePos = EyePos
local render_SuppressEngineLighting = render.SuppressEngineLighting
local render_SetMaterial = render.SetMaterial
local render_DrawBeam = render.DrawBeam

local mat = CreateMaterial("rprotect_scanner_beam", "UnlitGeneric", {
	["$basetexture"] = "vgui/white",
	["$additive"] = 1,
	["$vertexcolor"] = 1,
	["$vertexalpha"] = 1,
})

local UI = {}

UI.Font = {
	H1    = "JobCreator:22B",
	H2    = "JobCreator:16B",
	Body  = "JobCreator:14",
	Small = "JobCreator:12",
	Tiny  = "JobCreator:11B",
}

UI.Pad = 18
UI.GapSm = 8
UI.GapMd = 14
UI.GapLg = 18

local PRESET_PREFIX = "scannerpreset_"

local function listPresetNames()
	local files = file.Find(PRESET_PREFIX .. "*.txt", "DATA") or {}
	local out = {}
	for _, f in ipairs(files) do
		out[#out + 1] = string.sub(f, #PRESET_PREFIX + 1, -5)
	end
	table.sort(out)
	return out
end

local function savePreset(name, data)
	if not isstring(name) or name:Trim() == "" then return false end
	file.Write(PRESET_PREFIX .. name .. ".txt", util.TableToJSON(data, true))
	return true
end

local function loadPreset(name)
	local raw = file.Read(PRESET_PREFIX .. name .. ".txt", "DATA")
	if not raw then return nil end
	return util.JSONToTable(raw)
end

local function deletePreset(name)
	file.Delete(PRESET_PREFIX .. name .. ".txt")
end

UI.Color = setmetatable({}, {
	__index = function(_, k)
		local map = {
			Surface     = (XeninUI and XeninUI.Theme and XeninUI.Theme.Navbar) or Color(28, 28, 32),
			SurfaceAlt  = (XeninUI and XeninUI.Theme and XeninUI.Theme.Primary) or Color(38, 38, 44),
			Field       = Color(20, 20, 24),
			Border      = Color(255, 255, 255, 18),
			Accent      = (XeninUI and XeninUI.Theme and XeninUI.Theme.Accent) or Color(140, 80, 220),
			Good        = (XeninUI and XeninUI.Theme and XeninUI.Theme.Green) or Color(80, 200, 120),
			Bad         = (XeninUI and XeninUI.Theme and XeninUI.Theme.Red) or Color(220, 80, 80),
			MVP         = Color(158, 53, 210),
			Text        = Color(225, 225, 225),
			TextMuted   = Color(165, 165, 170),
			TextDim     = Color(120, 120, 128),
		}
		return map[k]
	end,
})

local function drawCard(x, y, w, h)
	XeninUI:DrawRoundedBox(8, x, y, w, h, UI.Color.Surface)
end

local function drawField(x, y, w, h, focused)
	XeninUI:DrawRoundedBox(8, x, y, w, h, UI.Color.Field)
	surface.SetDrawColor(focused and UI.Color.Accent or UI.Color.Border)
	surface.DrawOutlinedRect(x, y, w, h, 1)
end

local function sectionHeader(parent, title, hint)
	local p = parent:Add("Panel")
	p:Dock(TOP)
	p:DockMargin(0, 0, 0, UI.GapSm)
	p:SetTall(hint and 36 or 22)
	p.Paint = function(_, w, h)
		draw.SimpleText(title, "JobCreator:16B", 0, 0, UI.Color.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		if hint then
			draw.SimpleText(hint, "JobCreator:12", 0, 20, UI.Color.TextMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end
	end
	return p
end

local function makeField(parent, placeholder, multiline)
	local wrap = parent:Add("DPanel")
	wrap:Dock(TOP)
	wrap:DockPadding(2, 2, 2, 2)
	wrap.Focused = false
	wrap.Paint = function(pnl, w, h) drawField(0, 0, w, h, pnl.Focused) end

	local entry = wrap:Add("DTextEntry")
	entry:Dock(FILL)
	entry:DockMargin(8, 4, 8, 4)
	entry:SetFont("JobCreator:14")
	entry:SetTextColor(UI.Color.Text)
	entry:SetCursorColor(UI.Color.Text)
	entry:SetHighlightColor(ColorAlpha(UI.Color.Accent, 100))
	entry:SetPlaceholderText(placeholder or "")
	entry:SetPlaceholderColor(UI.Color.TextDim)
	entry:SetDrawBorder(false)
	entry:SetPaintBackground(false)
	if multiline then entry:SetMultiline(true) end

	entry.OnGetFocus = function() wrap.Focused = true end
	entry.OnLoseFocus = function(s) wrap.Focused = false s:UpdateConvarValue() end

	wrap.Entry = entry
	wrap.GetText = function() return entry:GetText() end
	wrap.SetText = function(_, t) entry:SetText(t or "") end
	return wrap
end

local function makeButton(parent, label, kind)
	local btn = parent:Add("DButton")
	btn:SetText("")
	btn.Label = label
	btn.Kind = kind or "neutral"
	btn.Hover = 0

	local function bg(k)
		if k == "primary" then return UI.Color.Accent end
		if k == "success" then return UI.Color.Good end
		if k == "danger" then return UI.Color.Bad end
		if k == "mvp" then return UI.Color.MVP end
		return UI.Color.SurfaceAlt
	end

	btn.Paint = function(pnl, w, h)
		pnl.Hover = Lerp(FrameTime() * 10, pnl.Hover, pnl:IsHovered() and 1 or 0)
		local base = bg(pnl.Kind)
		local hov = Color(math.min(255, base.r + 18), math.min(255, base.g + 18), math.min(255, base.b + 18))
		local col = Color(Lerp(pnl.Hover, base.r, hov.r), Lerp(pnl.Hover, base.g, hov.g), Lerp(pnl.Hover, base.b, hov.b))
		XeninUI:DrawRoundedBox(8, 0, 0, w, h, col)
		draw.SimpleText(pnl.Label, "JobCreator:16B", w / 2, h / 2 - 1, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	return btn
end

local function makeToggle(parent, label, hint, initial)
	local row = parent:Add("Panel")
	row:Dock(TOP)
	row:DockMargin(0, 0, 0, UI.GapSm)
	row:SetTall(54)
	row.Paint = function(_, w, h) drawCard(0, 0, w, h) end

	row.State = initial and true or false
	row.Anim = row.State and 1 or 0

	local toggle = row:Add("DButton")
	toggle:Dock(RIGHT)
	toggle:DockMargin(0, 14, 14, 14)
	toggle:SetWide(46)
	toggle:SetText("")
	toggle.Paint = function(pnl, w, h)
		row.Anim = Lerp(FrameTime() * 12, row.Anim, row.State and 1 or 0)
		local r = Lerp(row.Anim, 60, UI.Color.Accent.r)
		local g = Lerp(row.Anim, 60, UI.Color.Accent.g)
		local b = Lerp(row.Anim, 60, UI.Color.Accent.b)
		XeninUI:DrawRoundedBox(h / 2, 0, 0, w, h, Color(r, g, b))
		local kx = Lerp(row.Anim, 3, w - h + 3)
		XeninUI:DrawRoundedBox((h - 6) / 2, kx, 3, h - 6, h - 6, color_white)
	end
	toggle.DoClick = function()
		row.State = not row.State
		surface.PlaySound("buttons/lightswitch2.wav")
	end

	local txt = row:Add("Panel")
	txt:Dock(FILL)
	txt:DockMargin(14, 0, 0, 0)
	txt.Paint = function(_, w, h)
		draw.SimpleText(label, "JobCreator:14", 0, h / 2 - (hint and 10 or 0), UI.Color.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		if hint then
			draw.SimpleText(hint, "JobCreator:12", 0, h / 2 + 8, UI.Color.TextMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	row.Toggle = toggle
	return row
end

local function makeSegmented(parent, choices, current)
	local row = parent:Add("Panel")
	row:Dock(TOP)
	row:DockMargin(0, 0, 0, UI.GapSm)
	row:SetTall(40)
	row.Paint = function(_, w, h)
		XeninUI:DrawRoundedBox(8, 0, 0, w, h, UI.Color.Field)
	end
	row.Value = current or choices[1]
	row.Buttons = {}

	for _, choice in ipairs(choices) do
		local b = row:Add("DButton")
		b:SetText("")
		b.Choice = choice
		b.Hover = 0
		b.Paint = function(pnl, w, h)
			pnl.Hover = Lerp(FrameTime() * 10, pnl.Hover, pnl:IsHovered() and 1 or 0)
			local active = row.Value == pnl.Choice
			if active then
				XeninUI:DrawRoundedBox(6, 4, 4, w - 8, h - 8, UI.Color.Accent)
			elseif pnl.Hover > 0.01 then
				XeninUI:DrawRoundedBox(6, 4, 4, w - 8, h - 8, ColorAlpha(UI.Color.Accent, 24 * pnl.Hover))
			end
			draw.SimpleText(pnl.Choice, "JobCreator:14", w / 2, h / 2 - 1, active and color_white or UI.Color.TextMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		b.DoClick = function()
			row.Value = choice
			surface.PlaySound("buttons/lightswitch2.wav")
		end
		table.insert(row.Buttons, b)
	end

	row.PerformLayout = function(pnl, w, h)
		local n = #pnl.Buttons
		if n == 0 then return end
		local each = w / n
		for i, b in ipairs(pnl.Buttons) do
			b:SetPos((i - 1) * each, 0)
			b:SetSize(each, h)
		end
	end

	row.GetValue = function(pnl) return pnl.Value end
	row.SetValue = function(pnl, v)
		for _, b in ipairs(pnl.Buttons) do
			if b.Choice == v then pnl.Value = v return end
		end
	end
	return row
end

local function promptName(title, defaultText, onConfirm)
	local popup = vgui.Create("XeninUI.Frame")
	popup:SetSize(420, 180)
	popup:Center()
	popup:SetTitle(title)
	popup:MakePopup()

	local label = popup:Add("DLabel")
	label:Dock(TOP)
	label:DockMargin(14, 14, 14, 0)
	label:SetTall(20)
	label:SetFont("JobCreator:14")
	label:SetTextColor(UI.Color.Text)
	label:SetText("Name your preset:")

	local entry = popup:Add("XeninUI.TextEntry")
	entry:Dock(TOP)
	entry:DockMargin(14, 8, 14, 0)
	entry:SetTall(34)
	entry:SetText(defaultText or "")
	entry:RequestFocus()

	local buttons = popup:Add("DPanel")
	buttons:Dock(BOTTOM)
	buttons:DockMargin(14, 0, 14, 14)
	buttons:SetTall(40)
	buttons.Paint = function() end

	local confirm = buttons:Add("XeninUI.ButtonV2")
	confirm:Dock(LEFT)
	confirm:DockMargin(0, 0, 6, 0)
	confirm:SetWide((420 - 28 - 12) / 2)
	confirm:SetText("Save")
	confirm:SetRoundness(8)
	confirm:SetSolidColor(UI.Color.MVP)
	confirm.DoClick = function()
		local val = (entry:GetText() or ""):Trim()
		if val == "" then
			if XeninUI and XeninUI.Notify then XeninUI:Notify("Name required", NOTIFY_ERROR, 3, UI.Color.Bad) end
			return
		end
		onConfirm(val)
		popup:Remove()
	end

	local cancel = buttons:Add("XeninUI.ButtonV2")
	cancel:Dock(RIGHT)
	cancel:DockMargin(6, 0, 0, 0)
	cancel:SetWide((420 - 28 - 12) / 2)
	cancel:SetText("Cancel")
	cancel:SetRoundness(8)
	cancel:SetSolidColor(UI.Color.SurfaceAlt)
	cancel.DoClick = function() popup:Remove() end

	entry.OnEnter = function() confirm:DoClick() end
end

local function buildPlayerList(parent, group, getQuery)
	local list = parent:Add("DPanel")
	list:Dock(TOP)
	list:SetTall(220)
	list.Paint = function(_, w, h)
		XeninUI:DrawRoundedBox(8, 0, 0, w, h, UI.Color.Field)
	end

	local scroll = list:Add("DScrollPanel")
	scroll:Dock(FILL)
	scroll:DockMargin(6, 6, 6, 6)
	local sbar = scroll:GetVBar()
	sbar:SetWide(4)
	sbar.Paint = function() end
	if sbar.btnUp then sbar.btnUp.Paint = function() end end
	if sbar.btnDown then sbar.btnDown.Paint = function() end end
	if sbar.btnGrip then
		sbar.btnGrip.Paint = function(_, w, h)
			XeninUI:DrawRoundedBox(2, 0, 0, w, h, UI.Color.Border)
		end
	end

	list.Selection = group
	list.Refresh = function()
		for _, c in ipairs(scroll:GetCanvas():GetChildren()) do c:Remove() end

		local q = string.lower(getQuery() or "")
		local players = player.GetAll()
		table.sort(players, function(a, b)
			local sa, sb = list.Selection[a:SteamID()], list.Selection[b:SteamID()]
			if sa and not sb then return true end
			if sb and not sa then return false end
			return a:Nick() < b:Nick()
		end)

		local count = 0
		for _, ply in ipairs(players) do
			if ply == LocalPlayer() then continue end
			if #q > 0 and not string.find(string.lower(ply:Nick()), q, 1, true) then continue end

			count = count + 1
			local row = scroll:Add("DButton")
			row:Dock(TOP)
			row:DockMargin(0, 0, 0, 4)
			row:SetTall(40)
			row:SetText("")
			row.Sid = ply:SteamID()
			row.Hover = 0
			row.Paint = function(pnl, w, h)
				pnl.Hover = Lerp(FrameTime() * 10, pnl.Hover, pnl:IsHovered() and 1 or 0)
				local sel = list.Selection[pnl.Sid] == true
				if sel then
					XeninUI:DrawRoundedBox(6, 0, 0, w, h, ColorAlpha(UI.Color.Accent, 50))
					surface.SetDrawColor(UI.Color.Accent)
					surface.DrawRect(0, 0, 3, h)
				elseif pnl.Hover > 0.01 then
					XeninUI:DrawRoundedBox(6, 0, 0, w, h, ColorAlpha(UI.Color.Accent, 18 * pnl.Hover))
				end
				draw.SimpleText(ply:Nick(), "JobCreator:14", 12, h / 2 - 8, UI.Color.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				draw.SimpleText(team.GetName(ply:Team()), "JobCreator:11B", 12, h / 2 + 8, UI.Color.TextDim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

				local label = sel and "REMOVE" or "ADD"
				local col = sel and UI.Color.Accent or UI.Color.TextMuted
				surface.SetFont("JobCreator:11B")
				local tw = surface.GetTextSize(label)
				XeninUI:DrawRoundedBox(999, w - tw - 24, h / 2 - 9, tw + 14, 18, ColorAlpha(col, 32))
				draw.SimpleText(label, "JobCreator:11B", w - 17 - tw / 2, h / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
			row.DoClick = function(pnl)
				if list.Selection[pnl.Sid] then
					list.Selection[pnl.Sid] = nil
				else
					list.Selection[pnl.Sid] = true
				end
			end
		end

		if count == 0 then
			local empty = scroll:Add("DLabel")
			empty:Dock(TOP)
			empty:SetTall(60)
			empty:SetFont("JobCreator:14")
			empty:SetTextColor(UI.Color.TextDim)
			empty:SetContentAlignment(5)
			empty:SetText(#q > 0 and "No matches." or "No other players online.")
		end
	end

	return list
end

net.Receive("rprotect_scanner_settings", function()
	local ent = net.ReadEntity()
	if not IsValid(ent) then return end

	local sound = net.ReadString()
	if not ent.Sounds[sound] then return end

	local mode = net.ReadBit()
	local group = {}
	for i = 1, net.ReadUInt(8) do
		group[net.ReadString()] = true
	end

	local textAlertsEnabled = ent.TextAlertsEnabled
	local sendText
	if textAlertsEnabled then
		sendText = net.ReadBool()
	end

	local mvp = net.ReadBool()
	local webhookEnabled, webhookUrl, webhookMessage = false, "", ""
	if mvp then
		webhookEnabled = net.ReadBool()
		webhookUrl = net.ReadString()
		webhookMessage = net.ReadString()
	end

	local popup = vgui.Create("XeninUI.Popup")
	popup:SetAlpha(0)
	popup:AlphaTo(255, 0.15)
	popup:SetSize(ScrW(), ScrH())
	popup:MakePopup()
	popup:SetTitle("Scanner Settings")
	popup:SetBackgroundWidth(560)
	popup:SetBackgroundHeight(mvp and 820 or 540)

	local bg = popup.background

	local scroll = bg:Add("DScrollPanel")
	scroll:Dock(FILL)
	scroll:DockMargin(UI.Pad, 14, UI.Pad, UI.Pad)
	local sbar = scroll:GetVBar()
	sbar:SetWide(4)
	sbar.Paint = function() end
	if sbar.btnUp then sbar.btnUp.Paint = function() end end
	if sbar.btnDown then sbar.btnDown.Paint = function() end end
	if sbar.btnGrip then
		sbar.btnGrip.Paint = function(_, w, h)
			XeninUI:DrawRoundedBox(2, 0, 0, w, h, UI.Color.Border)
		end
	end

	local body = scroll
	local state = { mode = mode, sel = group }

	local presetCard, presetSaveBtn, presetLoadBtn
	if mvp then
		presetCard = body:Add("DPanel")
		presetCard:Dock(TOP)
		presetCard:DockMargin(0, 0, 0, UI.GapMd)
		presetCard:SetTall(78)
		presetCard.Paint = function(_, w, h)
			XeninUI:DrawRoundedBox(8, 0, 0, w, h, ColorAlpha(UI.Color.MVP, 36))
			surface.SetDrawColor(UI.Color.MVP)
			surface.DrawRect(0, 0, 3, h)
			draw.SimpleText("Presets", "JobCreator:16B", 14, 10, UI.Color.MVP, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			draw.SimpleText("Save and load full scanner configurations", "JobCreator:12", 14, 32, UI.Color.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end

		presetSaveBtn = makeButton(presetCard, "Save", "mvp")
		presetLoadBtn = makeButton(presetCard, "Load", "primary")

		presetCard.PerformLayout = function(pnl, w, h)
			presetLoadBtn:SetSize(80, 30)
			presetLoadBtn:SetPos(w - 14 - 80, h - 14 - 30)
			presetSaveBtn:SetSize(80, 30)
			presetSaveBtn:SetPos(w - 14 - 80 - 88, h - 14 - 30)
		end
	end

	sectionHeader(body, "Sound")
	local sounds = table.GetKeys(ent.Sounds)
	table.sort(sounds)
	local soundSeg = makeSegmented(body, sounds, sound)

	if textAlertsEnabled then
		local sp = body:Add("Panel") sp:Dock(TOP) sp:SetTall(UI.GapSm) sp.Paint = function() end
		sectionHeader(body, "Alerts")
		state.sendTextRow = makeToggle(body, "Send text alert", "Chat owner & party when tripped", sendText)
	end

	local sp = body:Add("Panel") sp:Dock(TOP) sp:SetTall(UI.GapSm) sp.Paint = function() end
	sectionHeader(body, "Group")

	local modeSeg = makeSegmented(body, { "Include", "Exclude" }, mode == 0 and "Include" or "Exclude")

	local search = makeField(body, "Search players...")
	search:SetTall(34)

	local plist = buildPlayerList(body, state.sel, function() return search:GetText() end)
	search.Entry.OnChange = function() plist.Refresh() end
	plist.Refresh()

	local toggleRow, urlField, msgField
	if mvp then
		local sp2 = body:Add("Panel") sp2:Dock(TOP) sp2:SetTall(UI.GapSm) sp2.Paint = function() end

		local intro = body:Add("DPanel")
		intro:Dock(TOP)
		intro:DockMargin(0, 0, 0, UI.GapSm)
		intro:SetTall(56)
		intro.Paint = function(_, w, h)
			XeninUI:DrawRoundedBox(8, 0, 0, w, h, ColorAlpha(UI.Color.MVP, 36))
			surface.SetDrawColor(UI.Color.MVP)
			surface.DrawRect(0, 0, 3, h)
			draw.SimpleText("MVP+ Discord Webhook", "JobCreator:16B", 14, 10, UI.Color.MVP, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			draw.SimpleText("Tokens: {scanner}, {player}, {team}, {time}", "JobCreator:12", 14, 32, UI.Color.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end

		toggleRow = makeToggle(body, "Webhook enabled", "Fire on every trip", webhookEnabled)

		local urlLabel = body:Add("DLabel")
		urlLabel:Dock(TOP)
		urlLabel:DockMargin(2, UI.GapSm, 0, 4)
		urlLabel:SetFont("JobCreator:11B")
		urlLabel:SetTextColor(UI.Color.TextDim)
		urlLabel:SetText("WEBHOOK URL")

		urlField = makeField(body, "https://discord.com/api/webhooks/...")
		urlField:SetTall(36)
		urlField:SetText(webhookUrl or "")

		local msgLabel = body:Add("DLabel")
		msgLabel:Dock(TOP)
		msgLabel:DockMargin(2, UI.GapSm, 0, 4)
		msgLabel:SetFont("JobCreator:11B")
		msgLabel:SetTextColor(UI.Color.TextDim)
		msgLabel:SetText("MESSAGE")

		msgField = makeField(body, "{scanner} tripped by {player} ({team}) at {time}", true)
		msgField:SetTall(96)
		msgField:SetText(webhookMessage or "")

		local testBtn = makeButton(body, "Send Test Webhook", "mvp")
		testBtn:Dock(TOP)
		testBtn:DockMargin(0, UI.GapSm, 0, 0)
		testBtn:SetTall(40)
		testBtn.DoClick = function()
			net.Start("rprotect_scanner_webhook_test")
			net.WriteEntity(ent)
			net.WriteString(urlField:GetText() or "")
			net.WriteString(msgField:GetText() or "")
			net.SendToServer()
			if XeninUI and XeninUI.Notify then XeninUI:Notify("Test fired", NOTIFY_GENERIC, 3, UI.Color.MVP) end
		end
	end

	local function gatherPreset()
		local sel = {}
		for sid in pairs(plist.Selection) do sel[#sel + 1] = sid end
		return {
			sound = soundSeg:GetValue(),
			mode = modeSeg:GetValue(),
			selection = sel,
			sendText = (textAlertsEnabled and IsValid(state.sendTextRow)) and state.sendTextRow.State or nil,
			webhookEnabled = toggleRow and toggleRow.State or false,
			webhookUrl = urlField and urlField:GetText() or "",
			webhookMessage = msgField and msgField:GetText() or "",
		}
	end

	local function applyPreset(data)
		if not istable(data) then return end

		if data.sound and ent.Sounds[data.sound] then
			soundSeg:SetValue(data.sound)
		end
		if data.mode == "Include" or data.mode == "Exclude" then
			modeSeg:SetValue(data.mode)
		end
		if istable(data.selection) then
			local newSel = {}
			for _, sid in ipairs(data.selection) do
				if isstring(sid) then newSel[sid] = true end
			end
			for k in pairs(plist.Selection) do plist.Selection[k] = nil end
			for k, v in pairs(newSel) do plist.Selection[k] = v end
			plist.Refresh()
		end
		if textAlertsEnabled and IsValid(state.sendTextRow) and data.sendText ~= nil then
			state.sendTextRow.State = data.sendText and true or false
		end
		if toggleRow and data.webhookEnabled ~= nil then
			toggleRow.State = data.webhookEnabled and true or false
		end
		if urlField and data.webhookUrl ~= nil then
			urlField:SetText(tostring(data.webhookUrl))
		end
		if msgField and data.webhookMessage ~= nil then
			msgField:SetText(tostring(data.webhookMessage))
		end
	end

	if mvp and IsValid(presetSaveBtn) then
		presetSaveBtn.DoClick = function()
			promptName("Save Preset", "", function(name)
				if savePreset(name, gatherPreset()) then
					if XeninUI and XeninUI.Notify then XeninUI:Notify("Preset saved: " .. name, NOTIFY_GENERIC, 3, UI.Color.MVP) end
				end
			end)
		end

		presetLoadBtn.DoClick = function()
			local names = listPresetNames()
			if #names == 0 then
				if XeninUI and XeninUI.Notify then XeninUI:Notify("No saved presets", NOTIFY_ERROR, 3, UI.Color.Bad) end
				return
			end

			local mx, my = input.GetCursorPos()
			local dd = XeninUI:DropdownPopup(mx, my)
			for _, name in ipairs(names) do
				dd:AddChoice(name, function()
					local data = loadPreset(name)
					if not data then
						if XeninUI and XeninUI.Notify then XeninUI:Notify("Failed to load: " .. name, NOTIFY_ERROR, 3, UI.Color.Bad) end
						return
					end
					applyPreset(data)
					if XeninUI and XeninUI.Notify then XeninUI:Notify("Loaded: " .. name, NOTIFY_GENERIC, 3, UI.Color.MVP) end
				end, color_white, UI.Color.MVP)

				dd:AddChoice("Delete " .. name, function()
					deletePreset(name)
					if XeninUI and XeninUI.Notify then XeninUI:Notify("Deleted: " .. name, NOTIFY_GENERIC, 3, UI.Color.Bad) end
				end, color_white, UI.Color.Bad)
			end
		end
	end

	popup.OnRemove = function()
		local soundVal = soundSeg:GetValue()
		if not ent.Sounds[soundVal] then soundVal = sound end

		local modeVal = modeSeg:GetValue() == "Include" and 0 or 1
		local sendTextVal = sendText
		if textAlertsEnabled and IsValid(state.sendTextRow) then
			sendTextVal = state.sendTextRow.State
		end

		net.Start("rprotect_scanner_settings")
			net.WriteEntity(ent)
			net.WriteString(soundVal)
			net.WriteBit(modeVal == 1)
			net.WriteUInt(table.Count(plist.Selection), 8)
			for sid in pairs(plist.Selection) do
				net.WriteString(sid)
			end
			if textAlertsEnabled then
				net.WriteBool(sendTextVal and true or false)
			end
		net.SendToServer()

		if mvp then
			net.Start("rprotect_scanner_webhook")
				net.WriteEntity(ent)
				net.WriteBool(toggleRow and toggleRow.State or false)
				net.WriteString(urlField and urlField:GetText() or "")
				net.WriteString(msgField and msgField:GetText() or "")
			net.SendToServer()
		end
	end
end)

function ENT:Initialize()
	self:SetRenderBounds(
		self:OBBMins() - Vector(self.BeamLength, 0, 0),
		self:OBBMaxs()
	)
end

local col = Color(255, 0, 0, 255)
function ENT:Draw()
	self.BaseClass.Draw(self)

	local cullSqr = self.beamCullDistSqr
	if not cullSqr then
		local d = (self.BeamLength or 0) + 3000
		cullSqr = d * d
		self.beamCullDistSqr = cullSqr
	end
	if EyePos():DistToSqr(self:GetPos()) > cullSqr then return end

	if self.Damageable and self:GetHP() <= 0 then return end

	local now = CurTime()
	local trace = self.beamTraceCache
	if not trace or (now - self.beamTraceTime) > 0.1 then
		trace = self:TraceBeam()
		self.beamTraceCache = trace
		self.beamTraceTime = now
	end

	render_SuppressEngineLighting(true)
		render_SetMaterial(mat)
		render_DrawBeam(
			trace.StartPos,
			trace.HitPos,
			0.2,
			0, 1,
			col
		)
	render_SuppressEngineLighting(false)
end

