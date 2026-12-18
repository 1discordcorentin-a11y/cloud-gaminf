-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/windows/cl_zoom.lua
MutinyWindows = MutinyWindows or {}

MutinyWindows.Zoomed = MutinyWindows.Zoomed or {}

local Zoomed = MutinyWindows.Zoomed

local ZOOM_MIN = 0.5
local ZOOM_SNAP = 0.995
local FAIL_LIMIT = 60
local EDGE = 60

MutinyWindows.ZoomMin = ZOOM_MIN

local borderCol = Color(0, 0, 0, 160)

local function Notify(text)
	chat.AddText(Color(88, 209, 187), "MUTINY", color_white, " | " .. text)
end

function MutinyWindows.IsZoomed(frame)
	return IsValid(frame) and istable(frame.MutinyZoom)
end

local function Rect(frame)
	local zoom = frame.MutinyZoom
	local w = math.max(math.Round(frame:GetWide() * zoom.s), 1)
	local h = math.max(math.Round(frame:GetTall() * zoom.s), 1)

	zoom.x = math.Clamp(zoom.x, math.min(EDGE - w, 0), math.max(ScrW() - EDGE, 0))
	zoom.y = math.Clamp(zoom.y, 0, math.max(ScrH() - EDGE, 0))

	return zoom.x, zoom.y, w, h
end

local function Covered()
	local hovered = vgui.GetHoveredPanel()

	if not IsValid(hovered) then return false end

	for i = 1, #Zoomed do
		local frame = Zoomed[i]

		if IsValid(frame) and (hovered == frame or hovered:HasParent(frame)) then return false end
	end

	return true
end

function MutinyWindows.EnterZoom(frame, s, x, y)
	if not IsValid(frame) then return false end
	if MutinyWindows.IsZoomed(frame) then return false end
	if frame.MutinyNoZoom == true then return false end

	local scale = math.Clamp(tonumber(s) or 0.7, ZOOM_MIN, 1)

	if scale >= ZOOM_SNAP then return false end

	if frame.MutinyPiP then
		MutinyWindows.ExitPiP(frame)
	end

	if not MutinyWindows.Surface.Claim(frame) then
		Notify("You can only shrink three menus at once.")
		return false
	end

	local fx, fy = frame:GetPos()

	frame.MutinyZoom = {
		s = scale,
		x = math.Round(tonumber(x) or fx),
		y = math.Round(tonumber(y) or fy),
	}

	frame.MutinyZoomLast = scale

	frame:SetPaintedManually(true)

	Rect(frame)

	Zoomed[#Zoomed + 1] = frame

	hook.Run("MutinyWindows.ZoomEntered", frame)

	return true
end

function MutinyWindows.SetZoomScale(frame, s)
	if not MutinyWindows.IsZoomed(frame) then return end

	s = math.Clamp(tonumber(s) or 1, ZOOM_MIN, 1)

	if s >= ZOOM_SNAP then
		MutinyWindows.ExitZoom(frame)
		return
	end

	frame.MutinyZoom.s = s
	frame.MutinyZoomLast = s

	Rect(frame)
end

function MutinyWindows.DropZoom(frame)
	for i = #Zoomed, 1, -1 do
		if Zoomed[i] == frame then
			table.remove(Zoomed, i)
			break
		end
	end

	if not IsValid(frame) or not istable(frame.MutinyZoom) then return end

	local zoom = frame.MutinyZoom

	frame.MutinyZoom = nil

	frame:SetPaintedManually(false)

	local w, h = frame:GetSize()

	frame:SetPos(
		math.Clamp(zoom.x, 0, math.max(ScrW() - w, 0)),
		math.Clamp(zoom.y, 0, math.max(ScrH() - h, 0))
	)

	MutinyWindows.Surface.Release(frame)

	hook.Run("MutinyWindows.ZoomExited", frame)
end

function MutinyWindows.ExitZoom(frame)
	if not MutinyWindows.IsZoomed(frame) then return end

	MutinyWindows.DropZoom(frame)

	frame:MoveToFront()
	frame:InvalidateLayout(true)
end

function MutinyWindows.ApplyPendingZoom(frame)
	if not IsValid(frame) then return end

	local pending = frame.MutinyPendingZoom

	frame.MutinyPendingZoom = nil

	if not istable(pending) then return end

	MutinyWindows.EnterZoom(frame, pending.s, pending.x, pending.y)
end

function MutinyWindows.ToggleZoom(scale)
	for i = #Zoomed, 1, -1 do
		local frame = Zoomed[i]

		if MutinyWindows.IsZoomed(frame) and frame:IsVisible() then
			if tonumber(scale) then
				MutinyWindows.SetZoomScale(frame, tonumber(scale))
			else
				MutinyWindows.ExitZoom(frame)
			end

			MutinyWindows.Remember(frame)

			return
		end
	end

	local top = MutinyWindows.LastFrame

	if not IsValid(top) or not top:IsVisible() or top.MutinyNoZoom == true or top.MutinyZoom or top.MutinyPiP then
		top = nil

		for _, panel in ipairs(vgui.GetWorldPanel():GetChildren()) do
			if IsValid(panel) and panel.MutinyChrome and panel:IsVisible() and not panel.MutinyZoom and not panel.MutinyPiP and panel.MutinyNoZoom ~= true then
				top = panel
			end
		end
	end

	if not IsValid(top) then return end

	local x, y = top:GetPos()

	MutinyWindows.EnterZoom(top, tonumber(scale) or top.MutinyZoomLast or 0.7, x, y)
end

function MutinyWindows.PresentZoom()
	if #Zoomed == 0 then return end

	cam.Start2D()

	for i = 1, #Zoomed do
		local frame = Zoomed[i]

		if MutinyWindows.IsZoomed(frame) and frame:IsVisible() then
			local x, y, w, h = Rect(frame)

			if MutinyWindows.Surface.Draw(frame, x, y, w, h) then
				surface.SetDrawColor(borderCol)
				surface.DrawOutlinedRect(x, y, w, h, 1)
			end
		end
	end

	cam.End2D()
end

hook.Add("Think", "MutinyWindows.Zoom", function()
	if #Zoomed == 0 then return end

	for i = #Zoomed, 1, -1 do
		local frame = Zoomed[i]

		if not MutinyWindows.IsZoomed(frame) then
			table.remove(Zoomed, i)
			MutinyWindows.Surface.Release(frame)

			if IsValid(frame) then
				frame:SetPaintedManually(false)
			end
		elseif frame.MutinyCaptureFails >= FAIL_LIMIT then
			MutinyWindows.ExitZoom(frame)
			Notify("This menu could not be shrunk, it has been restored.")
		end
	end

	if #Zoomed == 0 then return end

	local cursor = vgui.CursorVisible()
	local down = input.IsMouseDown(MOUSE_LEFT)
	local mx, my = gui.MousePos()
	local taken = false

	for i = #Zoomed, 1, -1 do
		local frame = Zoomed[i]
		local zoom = frame.MutinyZoom
		local wasDown = zoom.down

		zoom.down = down

		if not frame:IsVisible() then
			zoom.held = false
			zoom.live = false
		else
			local x, y, w, h = Rect(frame)
			local over = cursor and not taken and mx >= x and my >= y and mx < x + w and my < y + h

			if not down then
				zoom.held = false
			elseif not wasDown then
				zoom.held = over and not Covered()

				if zoom.held then
					frame:MoveToFront()
				end
			end

			zoom.live = over or zoom.held

			if zoom.live then
				taken = true

				frame:SetPos(
					math.Round(mx - (mx - x) / zoom.s),
					math.Round(my - (my - y) / zoom.s)
				)
			elseif frame:GetX() ~= 0 or frame:GetY() ~= 0 then
				frame:SetPos(0, 0)
			end
		end
	end
end)

