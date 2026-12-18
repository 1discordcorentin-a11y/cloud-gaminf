-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/windows/cl_pip.lua
MutinyWindows = MutinyWindows or {}

MutinyWindows.PiP = MutinyWindows.PiP or {}

local PiP = MutinyWindows.PiP

local HEADER = 26
local GRIP = 18
local MIN_WIDTH = 200
local DEFAULT_WIDTH = 340
local DOUBLE_CLICK = 0.35

XeninUI:CreateFont("MutinyWindows.PiPTitle", 15)

local function PiPState()
	if not MutinyHUD or not MutinyHUD.Get then return end

	return MutinyHUD.Get("xenin.pip")
end

local function TitleOf(frame)
	local title = MutinyWindows.TitleOf and MutinyWindows.TitleOf(frame) or ""

	if title ~= "" then return title end

	return "Window"
end

local function ExternalCursor()
	return MutinyWindows.Surface.ExternalCursor()
end

local function BeginMove(pnl)
	local state = PiPState()
	if not state then return end

	local mx, my = gui.MousePos()

	pnl.DragMode = "move"
	pnl.MoveOX = mx - state.x
	pnl.MoveOY = my - state.y
	pnl.Held = true
	pnl:MouseCapture(true)
end

local function BeginSize(pnl)
	pnl.DragMode = "size"
	pnl.SizeLeft = pnl:GetX()
	pnl.Held = true
	pnl:MouseCapture(true)
end

local function FinishDrag(pnl)
	if not pnl.Held then return end

	pnl.Held = false
	pnl.DragMode = nil
	pnl:MouseCapture(false)

	if MutinyHUD and MutinyHUD.Save then
		MutinyHUD.Save()
	end
end

local function DragThink(pnl)
	if not pnl.Held then return end

	if not input.IsMouseDown(MOUSE_LEFT) then
		FinishDrag(pnl)
		return
	end

	if not MutinyHUD then return end

	local mx, my = gui.MousePos()

	if pnl.DragMode == "move" and MutinyHUD.SetOrigin then
		local width = MutinyWindows.PiPWidth()

		MutinyHUD.SetOrigin("xenin.pip",
			math.Clamp(mx - pnl.MoveOX, 0, math.max(ScrW() - width, 0)),
			math.Clamp(my - pnl.MoveOY, 0, math.max(ScrH() - HEADER, 0)))
	elseif pnl.DragMode == "size" and MutinyHUD.SetScale then
		local newW = math.max(mx - pnl.SizeLeft, MIN_WIDTH)

		MutinyHUD.SetScale("xenin.pip", newW / (DEFAULT_WIDTH * MutinyHUD.DesignScale()))
	end
end

local btnIdle = Color(200, 200, 200)
local hintCol = Color(255, 255, 255, 120)
local placeholderCol = Color(24, 26, 30, 255)
local borderCol = Color(0, 0, 0, 160)
local gripIdle = Color(255, 255, 255, 70)
local gripHover = Color(255, 255, 255, 170)

local HEADERBAR = {}

function HEADERBAR:Init()
	self.MutinyPiPChrome = true
	self:SetKeyboardInputEnabled(false)
	self:SetMouseInputEnabled(false)
	self:SetCursor("sizeall")

	self.Restore = self:Add("DButton")
	self.Restore:SetText("")
	self.Restore:SetCursor("hand")
	MutinyHUD.Tooltip(self.Restore, "Restore")
	self.Restore.Paint = function(pnl, w, h)
		local col = pnl:IsHovered() and color_white or btnIdle
		surface.SetDrawColor(col)
		surface.DrawOutlinedRect(w * 0.5 - 6, h * 0.5 - 5, 12, 10, 1)
	end
	self.Restore.DoClick = function()
		MutinyWindows.ExitPiP(self.Frame)
	end

	self.Close = self:Add("DButton")
	self.Close:SetText("")
	self.Close:SetCursor("hand")
	MutinyHUD.Tooltip(self.Close, "Close window")
	self.Close.Paint = function(pnl, w, h)
		local col = pnl:IsHovered() and XeninUI.Theme.Red or btnIdle
		surface.SetDrawColor(col)
		surface.DrawLine(w * 0.5 - 5, h * 0.5 - 5, w * 0.5 + 5, h * 0.5 + 5)
		surface.DrawLine(w * 0.5 + 5, h * 0.5 - 5, w * 0.5 - 5, h * 0.5 + 5)
	end
	self.Close.DoClick = function()
		local frame = self.Frame

		if IsValid(frame) then
			frame:Remove()
		end
	end
end

function HEADERBAR:Setup(frame)
	self.Frame = frame
end

function HEADERBAR:OnMousePressed(code)
	if code ~= MOUSE_LEFT then return end

	self:MoveToFront()
	BeginMove(self)
end

function HEADERBAR:OnMouseReleased()
	FinishDrag(self)
end

function HEADERBAR:Think()
	if not IsValid(self.Frame) then
		self:Remove()
		return
	end

	local wanted = ExternalCursor()

	if self:IsMouseInputEnabled() ~= wanted then
		self:SetMouseInputEnabled(wanted)
	end

	DragThink(self)
end

function HEADERBAR:PerformLayout(w, h)
	self.Close:SetSize(HEADER, HEADER)
	self.Close:SetPos(w - HEADER, 0)

	self.Restore:SetSize(HEADER, HEADER)
	self.Restore:SetPos(w - HEADER * 2, 0)
end

function HEADERBAR:Paint(w, h)
	local frame = self.Frame

	if not IsValid(frame) then return end

	XeninUI:DrawRoundedBoxEx(6, 0, 0, w, h, XeninUI.Theme.Primary, true, true, false, false)

	draw.SimpleText(TitleOf(frame), "MutinyWindows.PiPTitle", 8, h * 0.5,
		color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	if not vgui.CursorVisible() then
		draw.SimpleText("!pip", "MutinyWindows.PiPTitle", w - HEADER * 2 - 8, h * 0.5,
			hintCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end
end

vgui.Register("MutinyWindows.PiPHeader", HEADERBAR, "EditablePanel")

local CARD = {}

function CARD:Init()
	self.MutinyPiPChrome = true
	self:SetKeyboardInputEnabled(false)
	self:SetMouseInputEnabled(false)
end

function CARD:Setup(frame)
	self.Frame = frame
end

function CARD:InCorner()
	local x, y = self:CursorPos()

	return x >= self:GetWide() - GRIP and y >= self:GetTall() - GRIP
end

function CARD:OnMousePressed(code)
	if code ~= MOUSE_LEFT then return end

	self:MoveToFront()

	if self:InCorner() then
		BeginSize(self)
		return
	end

	local now = SysTime()

	if self.LastClick and now - self.LastClick < DOUBLE_CLICK then
		self.LastClick = nil
		MutinyWindows.ExitPiP(self.Frame)
		return
	end

	self.LastClick = now
	BeginMove(self)
end

function CARD:OnMouseReleased()
	FinishDrag(self)
end

function CARD:Think()
	if not IsValid(self.Frame) then
		self:Remove()
		return
	end

	local wanted = ExternalCursor()

	if self:IsMouseInputEnabled() ~= wanted then
		self:SetMouseInputEnabled(wanted)
	end

	if wanted and self:IsHovered() then
		self:SetCursor(self:InCorner() and "sizenwse" or "sizeall")
	end

	DragThink(self)
end

function CARD:Paint(w, h)
	local frame = self.Frame

	if not IsValid(frame) then return end

	if not MutinyWindows.Surface.Draw(frame, 0, 0, w, h) then
		surface.SetDrawColor(placeholderCol)
		surface.DrawRect(0, 0, w, h)
	end

	surface.SetDrawColor(borderCol)
	surface.DrawOutlinedRect(0, 0, w, h, 1)

	if self:IsMouseInputEnabled() then
		local active = self.DragMode == "size" or (self:IsHovered() and self:InCorner())

		surface.SetDrawColor(active and gripHover or gripIdle)

		for i = 1, 4 do
			local offset = (i - 1) * 4
			surface.DrawLine(w - 4 - offset, h - 4, w - 4, h - 4 - offset)
		end
	end
end

vgui.Register("MutinyWindows.PiPCard", CARD, "EditablePanel")

function MutinyWindows.PiPWidth(state)
	state = state or PiPState()

	local width = DEFAULT_WIDTH * (ScrH() / 1080)

	if state and isnumber(state.w) then
		width = state.w
	end

	return math.Round(math.max(width, MIN_WIDTH))
end

function MutinyWindows.LayoutHost()
	for i = #PiP, 1, -1 do
		if not IsValid(PiP[i]) then
			table.remove(PiP, i)
		end
	end

	if #PiP == 0 then return end

	local state = PiPState()
	local ss = ScrH() / 1080
	local width = MutinyWindows.PiPWidth(state)
	local gap = math.Round(8 * ss)

	local x = ScrW() - width - math.Round(24 * ss)
	local y = math.Round(120 * ss)

	if state and isnumber(state.x) and isnumber(state.y) then
		x, y = state.x, state.y
	end

	x = math.Clamp(x, 0, math.max(ScrW() - width, 0))
	y = math.max(y, 0)

	for i = 1, #PiP do
		local frame = PiP[i]
		local header = frame.MutinyPiPHeader
		local card = frame.MutinyPiPCard

		if not IsValid(header) then
			header = vgui.Create("MutinyWindows.PiPHeader")
			header:Setup(frame)
			frame.MutinyPiPHeader = header
		end

		if not IsValid(card) then
			card = vgui.Create("MutinyWindows.PiPCard")
			card:Setup(frame)
			frame.MutinyPiPCard = card
		end

		local fw = math.max(frame:GetWide(), 1)
		local fh = math.max(frame:GetTall(), 1)
		local height = math.Round(width * (fh / fw))

		MutinyWindows.Surface.ClampOnScreen(frame)

		local opacity = (state and state.opacity or 1) * 255
		header:SetAlpha(opacity)
		card:SetAlpha(opacity)
		header:SetSize(width, HEADER)
		header:SetPos(x, y)

		card:SetSize(width, height)
		card:SetPos(x, y + HEADER)

		y = y + HEADER + height + gap
	end
end

function MutinyWindows.IsPiP(frame)
	return IsValid(frame) and frame.MutinyPiP ~= nil
end

function MutinyWindows.EnterPiP(frame)
	if not IsValid(frame) then return end
	if frame.MutinyPiP then return end

	if MutinyWindows.IsZoomed(frame) then
		MutinyWindows.DropZoom(frame)
	end

	local keyboard = frame:IsKeyboardInputEnabled()

	if not MutinyWindows.Surface.Claim(frame) then
		chat.AddText(Color(88, 209, 187), "MUTINY", color_white, " | You can only shrink three menus at once.")
		return
	end

	local x, y = frame:GetPos()
	local w, h = frame:GetSize()

	frame.MutinyPiP = {
		x = x,
		y = y,
		w = w,
		h = h,
		keyboard = keyboard,
	}

	frame:SetPos(
		math.Clamp(x, 0, math.max(ScrW() - w, 0)),
		math.Clamp(y, 0, math.max(ScrH() - h, 0))
	)

	MutinyWindows.SetChromeVisible(frame, false)

	frame:SetKeyboardInputEnabled(false)
	frame:SetMouseInputEnabled(false)
	frame:SetPaintedManually(true)

	PiP[#PiP + 1] = frame

	if not frame.MutinyPiPRemoveHooked then
		frame.MutinyPiPRemoveHooked = true

		local original = frame.OnRemove

		frame.OnRemove = function(pnl, ...)
			MutinyWindows.Drop(pnl)

			if original then return original(pnl, ...) end
		end
	end

	MutinyWindows.LayoutHost()

	hook.Run("MutinyWindows.PiPEntered", frame)
end

function MutinyWindows.Drop(frame)
	for i = #PiP, 1, -1 do
		if PiP[i] == frame then
			table.remove(PiP, i)
		end
	end

	if IsValid(frame) and not istable(frame.MutinyPiP) then
		MutinyWindows.LayoutHost()
		return
	end

	if IsValid(frame) then
		local saved = frame.MutinyPiP

		if IsValid(frame.MutinyPiPHeader) then
			frame.MutinyPiPHeader:Remove()
		end

		if IsValid(frame.MutinyPiPCard) then
			frame.MutinyPiPCard:Remove()
		end

		frame.MutinyPiPHeader = nil
		frame.MutinyPiPCard = nil
		frame.MutinyPiP = nil
		frame.MutinyPiPRect = nil

		frame:SetPaintedManually(false)

		MutinyWindows.SetChromeVisible(frame, true)

		if istable(saved) then
			if isnumber(saved.w) and isnumber(saved.h) then
				frame:SetSize(saved.w, saved.h)
			end

			if isnumber(saved.x) and isnumber(saved.y) then
				local w, h = frame:GetSize()

				frame:SetPos(
					math.Clamp(saved.x, 0, math.max(ScrW() - w, 0)),
					math.Clamp(saved.y, 0, math.max(ScrH() - h, 0))
				)
			end

			frame:InvalidateLayout(true)
		end
	end

	MutinyWindows.Surface.Release(frame)

	MutinyWindows.LayoutHost()
end

function MutinyWindows.ExitPiP(frame)
	if not IsValid(frame) or not frame.MutinyPiP then return end

	local saved = frame.MutinyPiP

	MutinyWindows.Drop(frame)

	frame:MakePopup()
	frame:SetKeyboardInputEnabled(saved.keyboard)
	frame:MoveToFront()

	hook.Run("MutinyWindows.PiPExited", frame)
end

function MutinyWindows.TogglePiP()
	local frame = PiP[#PiP]

	if IsValid(frame) then
		MutinyWindows.ExitPiP(frame)
		return
	end

	local top = MutinyWindows.LastFrame

	if not IsValid(top) or not top:IsVisible() or top.MutinyNoPiP == true or top.MutinyPiP or top.MutinyZoom then
		top = nil

		for _, panel in ipairs(vgui.GetWorldPanel():GetChildren()) do
			if IsValid(panel) and panel.MutinyChrome and panel:IsVisible() and not panel.MutinyPiP and not panel.MutinyZoom and panel.MutinyNoPiP ~= true then
				top = panel
			end
		end
	end

	if IsValid(top) then
		MutinyWindows.EnterPiP(top)
	end
end

hook.Add("Think", "MutinyWindows.PiPLayout", function()
	if #PiP == 0 then return end

	MutinyWindows.LayoutHost()
end)

