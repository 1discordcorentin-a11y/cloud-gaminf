-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/cl_editor.lua
MutinyHUD = MutinyHUD or {}

XeninUI:CreateFont("MutinyHUD.Title", 21)
XeninUI:CreateFont("MutinyHUD.Row", 17)
XeninUI:CreateFont("MutinyHUD.Small", 14)
XeninUI:CreateFont("MutinyHUD.Ghost", 15)

local HANDLE = 20
local SNAP = 8
local GRID = 10
local NUDGE_DELAY = 0.35
local NUDGE_REPEAT = 0.035
local WHEEL_STEP = 0.05

local ghostFill = Color(255, 255, 255, 10)
local ghostLine = Color(255, 255, 255, 55)
local selectedFill = Color(88, 209, 187, 34)
local selectedLine = Color(88, 209, 187, 220)
local hiddenLine = Color(150, 150, 150, 90)
local guideColor = Color(255, 210, 90, 170)
local labelColor = Color(240, 240, 240)
local mutedColor = Color(130, 130, 130)

local function SaveNow()
	timer.Remove("MutinyHUD.SaveSoon")
	MutinyHUD.Save()
end

local function SaveSoon()
	timer.Create("MutinyHUD.SaveSoon", 0.5, 1, function()
		MutinyHUD.Save()
	end)
end

local function ShiftDown()
	return input.IsKeyDown(KEY_LSHIFT) or input.IsKeyDown(KEY_RSHIFT)
end

local function AltDown()
	return input.IsKeyDown(KEY_LALT) or input.IsKeyDown(KEY_RALT)
end

local function ElementScale(id)
	local state = MutinyHUD.Get(id)
	return state and state.scale or 1
end

local function ElementRect(id)
	local state = MutinyHUD.Get(id)
	if not state then return 0, 0, 0, 0 end
	return state.x, state.y, math.max(state.w, 40), math.max(state.h, 24)
end

local function ClampPos(x, y, w, h)
	return math.Clamp(x, -w * 0.5, ScrW() - w * 0.5), math.Clamp(y, -h * 0.5, ScrH() - h * 0.5)
end

local function VisibleElements()
	local list = {}

	for _, id in ipairs(MutinyHUD.Order) do
		if MutinyHUD.Available(id) and MutinyHUD.Get(id) then
			list[#list + 1] = id
		end
	end

	return list
end

local function InRect(mx, my, x, y, w, h)
	return mx >= x and mx <= x + w and my >= y and my <= y + h
end

local function Draggable(id)
	return id ~= nil and MutinyHUD.Available(id) and MutinyHUD.Get(id) ~= nil
end

local function HitTest(mx, my, prefer)
	local list = VisibleElements()
	local best, bestHandle, bestArea

	for i = 1, #list do
		local id = list[i]
		local x, y, w, h = ElementRect(id)

		if InRect(mx, my, x, y, w, h) then
			local onHandle = mx >= x + w - HANDLE and my >= y + h - HANDLE

			if id == prefer then return id, onHandle end

			if not bestArea or w * h < bestArea then
				best, bestHandle, bestArea = id, onHandle, w * h
			end
		end
	end

	return best, bestHandle
end

local function InEditorPanel(mx, my)
	local panel = MutinyHUD.Panel
	if not IsValid(panel) then return false end

	local x, y = panel:GetPos()
	local w, h = panel:GetSize()

	return InRect(mx, my, x, y, w, h)
end

local function RaiseEditorPanel()
	if IsValid(MutinyHUD.Panel) then
		MutinyHUD.Panel:MoveToFront()
	end
end

local function TypingSomewhere()
	if gui.IsConsoleVisible() then return true end

	local focus = vgui.GetKeyboardFocus()
	if not IsValid(focus) then return false end

	local panel = MutinyHUD.Panel

	if IsValid(panel) and IsValid(panel.ImportEntry) then
		if focus == panel.ImportEntry then return true end
		if focus == panel.ImportEntry.textentry then return true end
	end

	return isfunction(focus.SetNumeric)
end

local function SnapAxis(value, size, screen)
	local positions = {0, screen * 0.5 - size * 0.5, screen - size}
	local guides = {0, screen * 0.5, screen - 1}

	for i = 1, #positions do
		if math.abs(value - positions[i]) <= SNAP then
			return positions[i], guides[i]
		end
	end

	return value
end

local OVERLAY = {}

function OVERLAY:Init()
	self:SetSize(ScrW(), ScrH())
	self:SetPos(0, 0)
	self:MakePopup()
	self:SetKeyboardInputEnabled(false)

	self.Selected = nil
	self.Mode = nil
	self.GuideX = nil
	self.GuideY = nil
	self.NudgeHeld = false
	self.NudgeNext = 0
end

function OVERLAY:Select(id, scroll)
	self.Selected = id
	self.NudgeHeld = false

	if scroll and IsValid(MutinyHUD.Panel) then
		MutinyHUD.Panel:Highlight(id)
	end
end

function OVERLAY:OnMousePressed(code)
	if code == MOUSE_RIGHT then
		if not IsValid(MutinyHUD.Panel) then
			MutinyHUD.CloseEditor()
			return
		end

		self:Select(nil)
		RaiseEditorPanel()
		return
	end

	if code ~= MOUSE_LEFT then return end

	local mx, my = self:CursorPos()

	if InEditorPanel(mx, my) then
		RaiseEditorPanel()
		return
	end

	local id, onHandle = HitTest(mx, my, self.Selected)

	if not id then
		self:Select(nil)
		return
	end

	self:Select(id, true)

	local x, y = ElementRect(id)
	local element = MutinyHUD.Elements[id]

	if onHandle and element and element.scalable then
		self.Mode = "scale"
		self.GrabScale = ElementScale(id)
		self.GrabDist = math.max(math.Distance(mx, my, x, y), 1)
	else
		self.Mode = "move"
		self.GrabX = mx - x
		self.GrabY = my - y
	end

	self:MouseCapture(true)
	RaiseEditorPanel()
end

function OVERLAY:FinishDrag()
	if not self.Mode then return end

	self.Mode = nil
	self.GuideX = nil
	self.GuideY = nil
	self:MouseCapture(false)

	SaveNow()
end

function OVERLAY:OnMouseReleased(code)
	if code and code ~= MOUSE_LEFT then return end
	self:FinishDrag()
end

function OVERLAY:OnMouseWheeled(delta)
	local id = self.Selected

	if self.Mode or not Draggable(id) then return end

	local element = MutinyHUD.Elements[id]
	if not element or not element.scalable then return end

	MutinyHUD.SetScale(id, ElementScale(id) + delta * WHEEL_STEP)
	SaveSoon()

	return true
end

function OVERLAY:Drag()
	local id = self.Selected

	if not Draggable(id) then
		self:FinishDrag()
		return
	end

	local mx, my = self:CursorPos()

	if self.Mode == "scale" then
		local x, y = ElementRect(id)
		local dist = math.max(math.Distance(mx, my, x, y), 1)

		MutinyHUD.SetScale(id, (self.GrabScale or 1) * (dist / math.max(self.GrabDist or 1, 1)))
		return
	end

	local _, _, w, h = ElementRect(id)
	local nx, ny = mx - (self.GrabX or 0), my - (self.GrabY or 0)

	if ShiftDown() then
		nx = math.Round(nx / GRID) * GRID
		ny = math.Round(ny / GRID) * GRID
	end

	if AltDown() then
		self.GuideX = nil
		self.GuideY = nil
	else
		local sx, guideX = SnapAxis(nx, w, ScrW())
		local sy, guideY = SnapAxis(ny, h, ScrH())

		nx, ny = sx, sy
		self.GuideX = guideX
		self.GuideY = guideY
	end

	nx, ny = ClampPos(nx, ny, w, h)

	MutinyHUD.SetOrigin(id, nx, ny)
end

function OVERLAY:Nudge()
	local id = self.Selected

	if not Draggable(id) or TypingSomewhere() then
		self.NudgeHeld = false
		return
	end

	local dx, dy = 0, 0

	if input.IsKeyDown(KEY_LEFT) then dx = dx - 1 end
	if input.IsKeyDown(KEY_RIGHT) then dx = dx + 1 end
	if input.IsKeyDown(KEY_UP) then dy = dy - 1 end
	if input.IsKeyDown(KEY_DOWN) then dy = dy + 1 end

	if dx == 0 and dy == 0 then
		self.NudgeHeld = false
		return
	end

	local now = SysTime()

	if self.NudgeHeld and now < self.NudgeNext then return end

	self.NudgeNext = now + (self.NudgeHeld and NUDGE_REPEAT or NUDGE_DELAY)
	self.NudgeHeld = true

	local step = ShiftDown() and GRID or 1
	local x, y, w, h = ElementRect(id)
	local nx, ny = ClampPos(x + dx * step, y + dy * step, w, h)

	MutinyHUD.SetOrigin(id, nx, ny)
	SaveSoon()
end

function OVERLAY:Think()
	if self:GetWide() ~= ScrW() or self:GetTall() ~= ScrH() then
		self:SetSize(ScrW(), ScrH())
		self:SetPos(0, 0)
	end

	if self.Mode then
		if input.IsMouseDown(MOUSE_LEFT) then
			self:Drag()
		else
			self:FinishDrag()
		end

		return
	end

	self:Nudge()
end

function OVERLAY:Paint(w, h)
	surface.SetDrawColor(0, 0, 0, 90)
	surface.DrawRect(0, 0, w, h)

	local list = VisibleElements()

	for i = 1, #list do
		local id = list[i]
		local element = MutinyHUD.Elements[id]
		local hidden = MutinyHUD.Hidden(id)
		local selected = self.Selected == id
		local ex, ey, ew, eh = ElementRect(id)

		if selected then
			surface.SetDrawColor(selectedFill)
			surface.DrawRect(ex, ey, ew, eh)
			surface.SetDrawColor(selectedLine)
			surface.DrawOutlinedRect(ex, ey, ew, eh, 2)
		else
			surface.SetDrawColor(ghostFill)
			surface.DrawRect(ex, ey, ew, eh)
			surface.SetDrawColor(hidden and hiddenLine or ghostLine)
			surface.DrawOutlinedRect(ex, ey, ew, eh, 1)
		end

		local label = element and element.label or id
		if hidden then label = label .. "  (hidden)" end

		draw.SimpleText(label, "MutinyHUD.Ghost", ex + 6, ey + 5, selected and selectedLine or labelColor)

		if selected and element and element.scalable then
			surface.SetDrawColor(selectedLine)
			surface.DrawRect(ex + ew - HANDLE, ey + eh - HANDLE, HANDLE, HANDLE)
			draw.SimpleText(math.Round(ElementScale(id) * 100) .. "%", "MutinyHUD.Small",
				ex + ew - HANDLE - 6, ey + eh - HANDLE * 0.5, labelColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end

	if self.GuideX then
		surface.SetDrawColor(guideColor)
		surface.DrawRect(self.GuideX, 0, 1, h)
	end

	if self.GuideY then
		surface.SetDrawColor(guideColor)
		surface.DrawRect(0, self.GuideY, w, 1)
	end
end

function OVERLAY:OnRemove()
	if MutinyHUD.Overlay ~= self then return end
	MutinyHUD.CloseEditor()
end

vgui.Register("MutinyHUD.Overlay", OVERLAY, "EditablePanel")

local ROW = {}

function ROW:Init()
	self:SetTall(38)
	self:SetMouseInputEnabled(true)
	self:SetPaintBackground(false)
	self.Hovered = false
end

function ROW:Setup(id)
	self.ElementID = id
	self.Element = MutinyHUD.Elements[id]

	if not self.Element then return end

	if self.Element.hideable then
		self.Eye = self:Add("DButton")
		self.Eye:SetText("")
		self.Eye:SetWide(30)
		self.Eye:Dock(RIGHT)
		self.Eye:SetCursor("hand")
		MutinyHUD.Tooltip(self.Eye, "Show or hide this element")
		self.Eye.Paint = function(pnl, w, h)
			local hidden = MutinyHUD.Hidden(id)
			local col = hidden and Color(150, 150, 150) or (XeninUI.Theme.Green or Color(80, 200, 120))
			XeninUI:DrawRoundedBox(4, w * 0.5 - 7, h * 0.5 - 7, 14, 14, col)
		end
		self.Eye.DoClick = function()
			MutinyHUD.SetHidden(id, not MutinyHUD.Hidden(id))
			SaveNow()
			surface.PlaySound("garrysmod/ui_click.wav")
		end
	end

	self.Reset = self:Add("DButton")
	self.Reset:SetText("")
	self.Reset:SetWide(58)
	self.Reset:Dock(RIGHT)
	self.Reset:SetCursor("hand")
	MutinyHUD.Tooltip(self.Reset, "Put this element back where it started")
	self.Reset.Paint = function(pnl, w, h)
		local col = pnl:IsHovered() and XeninUI.Theme.Red or Color(60, 60, 68)
		XeninUI:DrawRoundedBox(4, 0, h * 0.5 - 11, w, 22, col)
		draw.SimpleText("Reset", "MutinyHUD.Small", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.Reset.DoClick = function()
		MutinyHUD.Reset(id)
		SaveNow()
		surface.PlaySound("garrysmod/ui_click.wav")
	end
end

function ROW:OnCursorEntered()
	self.Hovered = true

	if MutinyHUD.Available(self.ElementID) then
		self:SetCursor("hand")
		MutinyHUD.Tooltip(self, nil)
	else
		self:SetCursor("arrow")
		MutinyHUD.Tooltip(self, "This is not on your screen right now, so it cannot be moved yet.")
	end
end

function ROW:OnCursorExited()
	self.Hovered = false
end

function ROW:OnMousePressed()
	if not IsValid(MutinyHUD.Overlay) then return end
	if not MutinyHUD.Available(self.ElementID) then return end

	MutinyHUD.Overlay:Select(self.ElementID)
	surface.PlaySound("garrysmod/ui_click.wav")
end

function ROW:Paint(w, h)
	local selected = IsValid(MutinyHUD.Overlay) and MutinyHUD.Overlay.Selected == self.ElementID

	if selected then
		XeninUI:DrawRoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Accent, 60))
	elseif self.Hovered then
		XeninUI:DrawRoundedBox(4, 0, 0, w, h, Color(255, 255, 255, 12))
	end

	local available = MutinyHUD.Available(self.ElementID)
	local col = available and color_white or mutedColor
	local label = self.Element and self.Element.label or self.ElementID

	draw.SimpleText(label, "MutinyHUD.Row", 10, h * 0.5, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	if not available then
		draw.SimpleText("not active", "MutinyHUD.Small", w - 100, h * 0.5, mutedColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		return
	end

	local scale = ElementScale(self.ElementID)

	if math.abs(scale - 1) > 0.005 then
		draw.SimpleText(math.Round(scale * 100) .. "%", "MutinyHUD.Small", w - 100, h * 0.5,
			mutedColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end
end

vgui.Register("MutinyHUD.Row", ROW, "DPanel")

local function EntryText(entry)
	if not IsValid(entry) then return "" end

	local panels = {entry, entry.textentry}

	for i = 1, #panels do
		local panel = panels[i]

		if IsValid(panel) then
			local getters = {panel.GetValue, panel.GetText}

			for j = 1, #getters do
				if isfunction(getters[j]) then
					local ok, value = pcall(getters[j], panel)

					if ok and isstring(value) and string.Trim(value) ~= "" then
						return value
					end
				end
			end
		end
	end

	return ""
end

local function ClearEntry(entry)
	if not IsValid(entry) then return end

	local panels = {entry.textentry, entry}

	for i = 1, #panels do
		local panel = panels[i]

		if IsValid(panel) and isfunction(panel.SetText) then
			pcall(panel.SetText, panel, "")
			return
		end
	end
end

local STRIP_TALL = 34
local STRIP_MARGIN = 110
local STRIP_GAP = 6

local function StripSize(frame)
	local fw = frame:GetWide()
	local tall = STRIP_TALL
	local right

	local top = frame.top

	if IsValid(top) then
		local th = top:GetTall()
		if th > 8 then tall = th end
	end

	local fx = frame:LocalToScreen(0, 0)
	local buttons = {frame.closeBtn, frame.MutinyPiPButton}

	for i = 1, #buttons do
		local button = buttons[i]

		if IsValid(button) then
			local bx = button:LocalToScreen(0, 0)
			local edge = bx - fx - STRIP_GAP

			if edge > 0 and (not right or edge < right) then right = edge end
		end
	end

	if not right then right = fw - STRIP_MARGIN end

	return math.Clamp(right, 0, fw), tall
end

local DRAG = {}

function DRAG:Init()
	self:SetZPos(31000)
	self:SetCursor("sizeall")
	self:SetMouseInputEnabled(true)
	self:SetPaintBackground(false)
	self.Dragging = false
end

function DRAG:OnMousePressed(code)
	if code ~= MOUSE_LEFT then return end

	local frame = self:GetParent()
	if not IsValid(frame) then return end

	local mx, my = gui.MousePos()
	local fx, fy = frame:GetPos()

	self.Dragging = true
	self.GrabX = mx - fx
	self.GrabY = my - fy
	self.StartFX = fx
	self.StartFY = fy

	frame:MoveToFront()
	self:MouseCapture(true)
end

function DRAG:OnMouseReleased()
	if not self.Dragging then return end

	self.Dragging = false
	self:MouseCapture(false)

	local frame = self:GetParent()
	if not IsValid(frame) then return end

	local x, y = frame:GetPos()
	if x == self.StartFX and y == self.StartFY then return end

	if MutinyWindows and isfunction(MutinyWindows.Remember) then
		MutinyWindows.Remember(frame)
	end
end

function DRAG:Think()
	local frame = self:GetParent()
	if not IsValid(frame) then return end

	local wide, tall = StripSize(frame)

	self:SetSize(wide, tall)
	self:SetPos(0, 0)

	if not self.Dragging then return end

	if not input.IsMouseDown(MOUSE_LEFT) then
		self:OnMouseReleased()
		return
	end

	local mx, my = gui.MousePos()
	local fw = frame:GetWide()

	frame:SetPos(
		math.Clamp(mx - self.GrabX, -fw + 120, ScrW() - 120),
		math.Clamp(my - self.GrabY, 0, ScrH() - 40)
	)
end

vgui.Register("MutinyHUD.DragStrip", DRAG, "DPanel")

local PANEL = {}

function PANEL:Init()
	self.MutinyNoPiP = true
	self.Rows = {}

	self.DragStrip = vgui.Create("MutinyHUD.DragStrip", self)

	local top = self:Add("Panel")
	top:Dock(TOP)
	top:SetTall(44)
	top:DockPadding(10, 8, 10, 4)

	local function MakeButton(parent, text, colour, click)
		local btn = parent:Add("XeninUI.ButtonV2")
		btn:Dock(LEFT)
		btn:DockMargin(0, 0, 8, 0)
		btn:SetWide(96)
		btn:SetText(text)
		btn:SetFont("MutinyHUD.Small")
		btn:SetRoundness(6)
		btn:SetSolidColor(colour)
		btn.DoClick = click
		return btn
	end

	MakeButton(top, "Reset all", XeninUI.Theme.Red, function()
		MutinyHUD.Reset()
		SaveNow()
		XeninUI:Notify("HUD layout reset to defaults.", NOTIFY_GENERIC, 4, XeninUI.Theme.Accent)
	end)

	MakeButton(top, "Copy code", XeninUI.Theme.Accent, function()
		local code = MutinyHUD.Export()
		SetClipboardText(code)
		XeninUI:Notify("Layout code copied to your clipboard.", NOTIFY_GENERIC, 4, XeninUI.Theme.Accent)
	end)

	MakeButton(top, "Close", XeninUI.Theme.Green, function()
		MutinyHUD.CloseEditor()
	end)

	local importRow = self:Add("Panel")
	importRow:Dock(TOP)
	importRow:SetTall(40)
	importRow:DockPadding(10, 2, 10, 6)

	local apply = importRow:Add("XeninUI.ButtonV2")
	apply:Dock(RIGHT)
	apply:DockMargin(8, 0, 0, 0)
	apply:SetWide(80)
	apply:SetText("Import")
	apply:SetFont("MutinyHUD.Small")
	apply:SetRoundness(6)
	apply:SetSolidColor(XeninUI.Theme.Blue or XeninUI.Theme.Accent)

	self.ImportEntry = importRow:Add("XeninUI.TextEntry")
	self.ImportEntry:Dock(FILL)
	self.ImportEntry:SetFont("MutinyHUD.Small")
	self.ImportEntry:SetPlaceholder("Paste a layout code here")

	apply.DoClick = function()
		local ok, err = MutinyHUD.Import(EntryText(self.ImportEntry))

		if ok then
			SaveNow()
			ClearEntry(self.ImportEntry)
			XeninUI:Notify("Layout imported.", NOTIFY_GENERIC, 4, XeninUI.Theme.Green)
		else
			XeninUI:Notify(err or "That layout code is corrupt.", NOTIFY_ERROR, 4, XeninUI.Theme.Red)
		end
	end

	local hintLines = {
		"Drag to move. Corner or scroll to resize.",
		"Arrows nudge. Shift = big steps. Alt = no snap.",
		"Click a row to pick a buried element.",
	}

	local hint = self:Add("Panel")
	hint:Dock(BOTTOM)
	hint:SetTall(#hintLines * 17 + 10)
	hint.Paint = function(pnl, w, h)
		for i = 1, #hintLines do
			draw.SimpleText(hintLines[i], "MutinyHUD.Small", w * 0.5, 5 + (i - 1) * 17 + 8,
				Color(160, 160, 160), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	self.Opacity = self:Add("DNumSlider")
	self.Opacity:Dock(BOTTOM)
	self.Opacity:DockMargin(15, 4, 15, 4)
	self.Opacity:SetTall(32)
	self.Opacity:SetText("Opacity (%)")
	self.Opacity:SetMinMax(0, 100)
	self.Opacity:SetDecimals(0)
	self.Opacity:SetValue(100)
	self.Opacity.OnValueChanged = function(slider, value)
		if slider.MutinyUpdating then return end
		local id = IsValid(MutinyHUD.Overlay) and MutinyHUD.Overlay.Selected
		if not id then return end
		MutinyHUD.SetOpacity(id, value / 100)
		SaveNow()
	end
	self.Opacity.Think = function(slider)
		local id = IsValid(MutinyHUD.Overlay) and MutinyHUD.Overlay.Selected
		slider:SetEnabled(id ~= nil)
		local state = id and MutinyHUD.Get(id)
		local value = math.Round((state and state.opacity or 1) * 100)
		if math.abs(slider:GetValue() - value) > 0.5 then
			slider.MutinyUpdating = true
			slider:SetValue(value)
			slider.MutinyUpdating = nil
		end
	end

	self.List = self:Add("XeninUI.ScrollPanel")
	self.List:Dock(FILL)
	self.List:DockMargin(10, 0, 10, 0)

	self:Populate()
end

function PANEL:Populate()
	self.List:Clear()
	self.Rows = {}

	local byGroup = {}

	for _, id in ipairs(MutinyHUD.Order) do
		local element = MutinyHUD.Elements[id]
		byGroup[element.group] = byGroup[element.group] or {}
		table.insert(byGroup[element.group], id)
	end

	for _, group in ipairs(MutinyHUD.Groups) do
		local ids = byGroup[group]
		if not ids then continue end

		local header = self.List:Add("Panel")
		header:Dock(TOP)
		header:SetTall(30)
		header.Paint = function(pnl, w, h)
			draw.SimpleText(string.upper(group), "MutinyHUD.Small", 4, h - 8,
				XeninUI.Theme.Accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		end

		for _, id in ipairs(ids) do
			local row = self.List:Add("MutinyHUD.Row")
			row:Dock(TOP)
			row:DockMargin(0, 2, 0, 0)
			row:Setup(id)
			self.Rows[id] = row
		end
	end
end

function PANEL:Highlight(id)
	local row = id and self.Rows[id]
	if not IsValid(row) then return end
	if not isfunction(self.List.ScrollToChild) then return end

	pcall(self.List.ScrollToChild, self.List, row)
end

function PANEL:OnRemove()
	if MutinyHUD.Panel ~= self then return end
	MutinyHUD.CloseEditor()
end

vgui.Register("MutinyHUD.Editor", PANEL, "XeninUI.Frame")

function MutinyHUD.OpenEditor()
	if IsValid(MutinyHUD.Overlay) or IsValid(MutinyHUD.Panel) then
		MutinyHUD.CloseEditor()
		return
	end

	if _lplualoader and _lplualoader.status ~= "finished" then
		chat.AddText(Color(88, 209, 187), "MUTINY HUD", color_white, " | Wait for the server to finish loading first.")
		return
	end

	MutinyHUD.ResolveAll()

	local overlay = vgui.Create("MutinyHUD.Overlay")
	if not IsValid(overlay) then return end

	MutinyHUD.Overlay = overlay

	local frame = vgui.Create("MutinyHUD.Editor")

	if not IsValid(frame) then
		MutinyHUD.Overlay = nil
		overlay:Remove()
		chat.AddText(Color(230, 52, 52), "MUTINY HUD", color_white, " | The HUD editor could not open.")
		return
	end

	MutinyHUD.Panel = frame

	frame:SetSize(math.min(ScrW() * 0.32, 520), math.min(ScrH() * 0.8, 720))
	frame:SetPos(ScrW() - frame:GetWide() - 40, ScrH() * 0.5 - frame:GetTall() * 0.5)
	frame:SetTitle("MUTINY HUD Editor")
	frame:MakePopup()
	frame:MoveToFront()
end

function MutinyHUD.CloseEditor()
	local overlay = MutinyHUD.Overlay
	local panel = MutinyHUD.Panel

	MutinyHUD.Overlay = nil
	MutinyHUD.Panel = nil

	if IsValid(overlay) then
		overlay.Mode = nil
		overlay:MouseCapture(false)
		overlay:Remove()
	end

	if IsValid(panel) then
		panel:Remove()
	end

	SaveNow()
end

hook.Add("OnPauseMenuShow", "MutinyHUD.CloseOnEscape", function()
	if not IsValid(MutinyHUD.Overlay) and not IsValid(MutinyHUD.Panel) then return end

	MutinyHUD.CloseEditor()

	return false
end)

if IsValid(MutinyHUD.Overlay) or IsValid(MutinyHUD.Panel) then
	MutinyHUD.CloseEditor()
end

