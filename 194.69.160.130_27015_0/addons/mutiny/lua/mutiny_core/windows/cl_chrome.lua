-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/windows/cl_chrome.lua
MutinyWindows = MutinyWindows or {}

local GRIP = 18
local EDGE = 5
local TOP_Z = 32000
local DOUBLE_CLICK = 0.35
local ZOOM_ENTER = 0.99

local gripColor = Color(255, 255, 255, 70)
local gripHover = Color(255, 255, 255, 170)

function MutinyWindows.MinSize(frame)
	local min = frame.MutinyMinSize

	if istable(min) and isnumber(min[1]) and isnumber(min[2]) then
		return min[1], min[2]
	end

	local w = math.max(frame.MutinyBaseW or frame:GetWide(), 1)
	local h = math.max(frame.MutinyBaseH or frame:GetTall(), 1)

	local minW = math.min(math.max(math.Round(w * 0.45), 320), w)
	local minH = math.min(math.max(math.Round(h * 0.45), 200), h)

	return minW, minH
end

function MutinyWindows.MaxSize(frame)
	local max = frame.MutinyMaxSize

	if istable(max) and isnumber(max[1]) and isnumber(max[2]) then
		return math.min(max[1], ScrW()), math.min(max[2], ScrH())
	end

	return ScrW(), ScrH()
end

local GRIPPER = {}

function GRIPPER:Init()
	self:SetZPos(TOP_Z)
	self:SetCursor("sizenwse")
	self:SetMouseInputEnabled(true)
	self:SetPaintBackground(false)
	self.Dragging = false
	self.Held = false
end

function GRIPPER:SetAxis(horizontal, vertical, cursor)
	self.Horizontal = horizontal
	self.Vertical = vertical
	self:SetCursor(cursor)
end

function GRIPPER:OnMousePressed(code)
	if code ~= MOUSE_LEFT then return end

	local frame = self:GetParent()
	if not IsValid(frame) then return end

	local now = SysTime()

	self.Held = true
	self:MouseCapture(true)

	if self.Horizontal and self.Vertical and self.LastClick and now - self.LastClick < DOUBLE_CLICK then
		self.LastClick = nil
		self.Dragging = false
		MutinyWindows.ResetSize(frame)
		return
	end

	self.LastClick = now

	self.Dragging = true
	self.Scaling = self.Horizontal and self.Vertical and not input.IsShiftDown() and frame.MutinyNoZoom ~= true

	self:Baseline(frame)
end

function GRIPPER:Baseline(frame)
	local mx, my = gui.MousePos()
	local w, h = frame:GetSize()
	local x, y = frame:GetPos()
	local s = 1

	if MutinyWindows.IsZoomed(frame) then
		local zoom = frame.MutinyZoom

		x, y, s = zoom.x, zoom.y, zoom.s
	end

	self.StartX, self.StartY = mx, my
	self.StartW, self.StartH = math.max(w, 1), math.max(h, 1)
	self.OriginX, self.OriginY = x, y
	self.OffX = x + w * s - mx
	self.OffY = y + h * s - my
end

function GRIPPER:OnMouseReleased()
	if not self.Held then return end

	self.Held = false
	self:MouseCapture(false)

	if not self.Dragging then return end

	self.Dragging = false
	self.Scaling = false

	local frame = self:GetParent()
	if not IsValid(frame) then return end

	local w, h = frame:GetSize()

	if MutinyWindows.IsZoomed(frame) or w ~= self.StartW or h ~= self.StartH then
		MutinyWindows.Remember(frame)
	end
end

function GRIPPER:Think()
	local frame = self:GetParent()
	if not IsValid(frame) then return end

	local w, h = frame:GetSize()
	local scale = MutinyWindows.IsZoomed(frame) and frame.MutinyZoom.s or 1
	local grip = math.Round(GRIP / scale)
	local edge = math.Round(EDGE / scale)

	if self:GetZPos() ~= TOP_Z then
		self:SetZPos(TOP_Z)
	end

	if self.Horizontal and self.Vertical then
		self:SetSize(grip, grip)
		self:SetPos(w - grip, h - grip)
	elseif self.Horizontal then
		self:SetSize(edge, math.max(h - grip, 0))
		self:SetPos(w - edge, 0)
	else
		self:SetSize(math.max(w - grip, 0), edge)
		self:SetPos(0, h - edge)
	end

	if not self.Held then return end

	if not input.IsMouseDown(MOUSE_LEFT) then
		self:OnMouseReleased()
		return
	end

	if not self.Dragging then return end

	local mx, my = gui.MousePos()

	if self.Scaling then
		local sx = (mx + self.OffX - self.OriginX) / self.StartW
		local sy = (my + self.OffY - self.OriginY) / self.StartH
		local s = math.abs(sx - 1) >= math.abs(sy - 1) and sx or sy

		if MutinyWindows.IsZoomed(frame) then
			MutinyWindows.SetZoomScale(frame, s)

			if not MutinyWindows.IsZoomed(frame) then
				self:Baseline(frame)

				return
			end

			local zoom = frame.MutinyZoom

			if zoom.s ~= s or zoom.x ~= self.OriginX or zoom.y ~= self.OriginY then
				self.OriginX, self.OriginY = zoom.x, zoom.y
				self.OffX = zoom.x + self.StartW * zoom.s - mx
				self.OffY = zoom.y + self.StartH * zoom.s - my
			end

			return
		end

		if s < ZOOM_ENTER then
			if MutinyWindows.EnterZoom(frame, s, self.OriginX, self.OriginY) then return end

			self.Scaling = false
		elseif s < 1 then
			return
		end
	end

	local scale = MutinyWindows.IsZoomed(frame) and frame.MutinyZoom.s or 1
	local minW, minH = MutinyWindows.MinSize(frame)
	local maxW, maxH = MutinyWindows.MaxSize(frame)

	local newW, newH = self.StartW, self.StartH

	if self.Horizontal then
		newW = math.Round(math.Clamp(self.StartW + (mx - self.StartX) / scale, minW,
			math.max(math.min((ScrW() - self.OriginX) / scale, maxW), minW)))
	end

	if self.Vertical then
		newH = math.Round(math.Clamp(self.StartH + (my - self.StartY) / scale, minH,
			math.max(math.min((ScrH() - self.OriginY) / scale, maxH), minH)))
	end

	if newW ~= w or newH ~= h then
		frame:SetSize(newW, newH)
		frame:InvalidateLayout()
	end
end

function GRIPPER:Paint(w, h)
	if not self.Horizontal or not self.Vertical then return end

	local active = self.Dragging or self:IsHovered()
	local col = active and gripHover or gripColor
	local unit = w / GRIP

	surface.SetDrawColor(col)

	for i = 1, 4 do
		local offset = (i - 1) * 4 * unit
		surface.DrawLine(w - 4 * unit - offset, h - 4 * unit, w - 4 * unit, h - 4 * unit - offset)
	end
end

vgui.Register("MutinyWindows.Grip", GRIPPER, "DPanel")

local DRAGBAR = {}

function DRAGBAR:Init()
	self:SetZPos(-TOP_Z)
	self:SetCursor("sizeall")
	self:SetMouseInputEnabled(true)
	self:SetPaintBackground(false)
end

function DRAGBAR:Paint() end

function DRAGBAR:Origin(frame)
	if MutinyWindows.IsZoomed(frame) then
		local zoom = frame.MutinyZoom

		return zoom.x, zoom.y
	end

	return frame:GetPos()
end

function DRAGBAR:OnMousePressed(code)
	if code ~= MOUSE_LEFT then return end

	local frame = self.Frame
	if not IsValid(frame) then return end

	local mx, my = gui.MousePos()
	local x, y = self:Origin(frame)

	self.Held = true
	self.OffX, self.OffY = mx - x, my - y

	self:MouseCapture(true)
	frame:MoveToFront()
end

function DRAGBAR:OnMouseReleased()
	if not self.Held then return end

	self.Held = false
	self:MouseCapture(false)

	local frame = self.Frame

	if IsValid(frame) then
		MutinyWindows.Remember(frame)
	end
end

function DRAGBAR:Think()
	local frame = self.Frame

	if not IsValid(frame) then
		self:Remove()
		return
	end

	local close = frame.closeBtn
	local host = IsValid(close) and close:GetParent() or frame

	if self:GetParent() ~= host then
		self:SetParent(host)
	end

	if host == frame then
		self:SetSize(frame:GetWide(), math.min(math.Round(frame:GetTall() * 0.1), 38))
	else
		self:SetSize(host:GetSize())
	end

	self:SetPos(0, 0)

	if self:GetZPos() ~= -TOP_Z then
		self:SetZPos(-TOP_Z)
	end

	if not self.Held then return end

	if not input.IsMouseDown(MOUSE_LEFT) then
		self:OnMouseReleased()
		return
	end

	local mx, my = gui.MousePos()

	if MutinyWindows.IsZoomed(frame) then
		local zoom = frame.MutinyZoom

		zoom.x = math.Round(mx - self.OffX)
		zoom.y = math.Round(my - self.OffY)

		return
	end

	local fw, fh = frame:GetSize()

	frame:SetPos(
		math.Clamp(math.Round(mx - self.OffX), 0, math.max(ScrW() - fw, 0)),
		math.Clamp(math.Round(my - self.OffY), 0, math.max(ScrH() - fh, 0))
	)
end

vgui.Register("MutinyWindows.DragBar", DRAGBAR, "DPanel")

local BUTTON = {}

function BUTTON:Init()
	self:SetZPos(TOP_Z)
	self:SetText("")
	self:SetCursor("hand")
	self.Alpha = 150
end

function BUTTON:Paint(w, h)
	self.Alpha = Lerp(FrameTime() * 12, self.Alpha, self:IsHovered() and 255 or 150)

	local col = ColorAlpha(color_white, self.Alpha)
	local pad = math.Round(h * 0.28)
	local bw, bh = w - pad * 2, h - pad * 2

	surface.SetDrawColor(col)
	surface.DrawOutlinedRect(pad, pad, bw, bh, 1)
	surface.DrawRect(pad + bw * 0.45, pad + bh * 0.45, bw * 0.5, bh * 0.5)
end

vgui.Register("MutinyWindows.PiPButton", BUTTON, "DButton")

function MutinyWindows.ResetSize(frame)
	if not IsValid(frame) then return end

	if MutinyWindows.IsZoomed(frame) then
		MutinyWindows.DropZoom(frame)
	end

	local w = frame.MutinyBaseW
	local h = frame.MutinyBaseH

	if not isnumber(w) or not isnumber(h) then return end

	frame:SetSize(w, h)

	if isnumber(frame.MutinyBaseX) and isnumber(frame.MutinyBaseY) then
		frame:SetPos(
			math.Clamp(math.Round(frame.MutinyBaseX), 0, math.max(ScrW() - w, 0)),
			math.Clamp(math.Round(frame.MutinyBaseY), 0, math.max(ScrH() - h, 0))
		)
	else
		frame:Center()
	end

	frame:InvalidateLayout(true)

	if isstring(frame.MutinyKey) then
		MutinyWindows.Forget(frame.MutinyKey)
	end

	surface.PlaySound("garrysmod/ui_return.wav")
end

local chromeParts = {"MutinyGrip", "MutinyEdgeRight", "MutinyEdgeBottom", "MutinyPiPButton", "MutinyMuteButton", "MutinyDragBar"}

function MutinyWindows.SetChromeVisible(frame, visible)
	if not IsValid(frame) then return end

	for i = 1, #chromeParts do
		local part = frame[chromeParts[i]]

		if IsValid(part) and part.Held ~= true then
			part:SetVisible(visible)
		end
	end
end

function MutinyWindows.AttachChrome(frame)
	if not IsValid(frame) then return end
	if frame.MutinyChrome then return end

	frame.MutinyChrome = true

	if frame.MutinyNoDrag ~= true then
		frame.MutinyDragBar = vgui.Create("MutinyWindows.DragBar", frame)
		frame.MutinyDragBar.Frame = frame
	end

	if frame.MutinyNoResize ~= true then
		frame.MutinyGrip = vgui.Create("MutinyWindows.Grip", frame)
		frame.MutinyGrip:SetAxis(true, true, "sizenwse")
		MutinyHUD.Tooltip(frame.MutinyGrip, "Drag to resize the whole window.\nHold Shift to crop instead.\nDouble click to reset.")

		frame.MutinyEdgeRight = vgui.Create("MutinyWindows.Grip", frame)
		frame.MutinyEdgeRight:SetAxis(true, false, "sizewe")

		frame.MutinyEdgeBottom = vgui.Create("MutinyWindows.Grip", frame)
		frame.MutinyEdgeBottom:SetAxis(false, true, "sizens")
	end

	if frame.MutinyNoPiP ~= true then
		local button = vgui.Create("MutinyWindows.PiPButton", frame)
		frame.MutinyPiPButton = button

		button.DoClick = function()
			MutinyWindows.EnterPiP(frame)
		end

		button.Think = function(pnl)
			local close = frame.closeBtn

			if pnl:GetZPos() ~= TOP_Z then
				pnl:SetZPos(TOP_Z)
			end

			if IsValid(close) then
				local cw, ch = close:GetSize()
				local cx, cy = close:GetPos()

				if close:GetParent() ~= pnl:GetParent() then
					pnl:SetParent(close:GetParent())
					pnl:SetZPos(TOP_Z)
				end

				pnl:SetSize(cw, ch)
				pnl:SetPos(cx - cw - 4, cy)
				return
			end

			local size = math.Round(math.min(frame:GetTall() * 0.05, 26))
			pnl:SetSize(size, size)
			pnl:SetPos(frame:GetWide() - size * 2 - 14, 8)
		end
	end
end

for _, pnl in ipairs(vgui.GetWorldPanel():GetChildren()) do
	if IsValid(pnl) and IsValid(pnl.MutinyPiPButton) then
		pnl.MutinyPiPButton:SetTooltip(false)
	end
end

