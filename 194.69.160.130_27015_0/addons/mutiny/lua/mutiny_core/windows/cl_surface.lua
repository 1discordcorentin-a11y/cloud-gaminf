-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/windows/cl_surface.lua
MutinyWindows = MutinyWindows or {}
MutinyWindows.Surface = MutinyWindows.Surface or {}
MutinyWindows.Active = MutinyWindows.Active or {}

local Surface = MutinyWindows.Surface
local Active = MutinyWindows.Active

local MAX_SLOTS = 3
local ERROR_INTERVAL = 5
local CAPTURE_INTERVAL = 1 / 30

local slots = {}
local slotW, slotH = 0, 0
local lastError = 0

local function EnsureSlots()
	local w, h = ScrW(), ScrH()

	if slotW == w and slotH == h then return end

	slotW, slotH = w, h
	slots = {}
end

local function Slot(index)
	local slot = slots[index]

	if slot then return slot end

	local name = "MutinyWindow_" .. index .. "_" .. slotW .. "x" .. slotH
	local rt = GetRenderTarget(name, slotW, slotH)
	local mat = CreateMaterial(name, "UnlitGeneric", {
		["$basetexture"] = rt:GetName(),
		["$vertexcolor"] = 1,
	})

	mat:SetTexture("$basetexture", rt)

	slot = {rt = rt, mat = mat}
	slots[index] = slot

	return slot
end

local function Prune()
	for i = #Active, 1, -1 do
		if not IsValid(Active[i]) then
			table.remove(Active, i)
		end
	end
end

function Surface.Count()
	Prune()

	return #Active
end

function Surface.Full()
	return Surface.Count() >= MAX_SLOTS
end

function Surface.Claim(frame)
	if not IsValid(frame) then return end

	Prune()

	local present = false

	for i = 1, #Active do
		if Active[i] == frame then
			if isnumber(frame.MutinySlot) then return frame.MutinySlot end

			present = true
			break
		end
	end

	if not present and #Active >= MAX_SLOTS then return end

	local used = {}

	for i = 1, #Active do
		local index = Active[i].MutinySlot

		if isnumber(index) then
			used[index] = true
		end
	end

	local free

	for i = 1, MAX_SLOTS do
		if not used[i] then
			free = i
			break
		end
	end

	if not free then return end

	frame.MutinySlot = free
	frame.MutinyPainted = false
	frame.MutinyCaptureFails = 0
	frame.MutinyCapX = 0
	frame.MutinyCapY = 0

	if not present then
		Active[#Active + 1] = frame
	end

	return free
end

function Surface.Release(frame)
	for i = #Active, 1, -1 do
		if Active[i] == frame or not IsValid(Active[i]) then
			table.remove(Active, i)
		end
	end

	if not IsValid(frame) then return end

	frame.MutinySlot = nil
	frame.MutinyPainted = nil
	frame.MutinyCaptureFails = nil
	frame.MutinyCapX = nil
	frame.MutinyCapY = nil
	frame.MutinyCapTime = nil
end

function Surface.ClampOnScreen(frame)
	if not IsValid(frame) then return end

	local fw, fh = frame:GetSize()
	local fx, fy = frame:GetPos()

	local cx = math.Clamp(fx, 0, math.max(ScrW() - fw, 0))
	local cy = math.Clamp(fy, 0, math.max(ScrH() - fh, 0))

	if cx ~= fx or cy ~= fy then
		frame:SetPos(cx, cy)
	end
end

local cursorFrame, cursorState = -1, false

function Surface.ExternalCursor()
	local now = FrameNumber()

	if cursorFrame == now then return cursorState end

	cursorFrame = now
	cursorState = false

	if vgui.CursorVisible() then
		for _, panel in ipairs(vgui.GetWorldPanel():GetChildren()) do
			if IsValid(panel) and panel.MutinyPiPChrome ~= true and panel:IsVisible() and panel:IsMouseInputEnabled() then
				cursorState = true
				break
			end
		end
	end

	return cursorState
end

function Surface.Draw(frame, x, y, w, h)
	if not IsValid(frame) then return false end
	if not frame.MutinyPainted then return false end
	if not frame:IsVisible() then return false end

	local slot = slots[frame.MutinySlot]
	if not slot then return false end

	local fx, fy = frame.MutinyCapX, frame.MutinyCapY
	local fw, fh = frame:GetSize()

	surface.SetDrawColor(255, 255, 255, 255)
	surface.SetMaterial(slot.mat)
	surface.DrawTexturedRectUV(x, y, w, h,
		fx / slotW, fy / slotH, (fx + fw) / slotW, (fy + fh) / slotH)

	return true
end

local function CaptureDue(frame, clock)
	if not frame.MutinyPainted or not slots[frame.MutinySlot] then return true end

	local zoom = frame.MutinyZoom

	if istable(zoom) and zoom.live then return true end

	return clock - (frame.MutinyCapTime or 0) + FrameTime() * 0.5 >= CAPTURE_INTERVAL
end

local due = {}

hook.Add("PostRender", "MutinyWindows.Capture", function()
	if #Active == 0 then return end

	EnsureSlots()

	local clock = RealTime()
	local count = 0

	for i = 1, #Active do
		local frame = Active[i]

		if IsValid(frame) and isnumber(frame.MutinySlot) and frame:IsVisible() and CaptureDue(frame, clock) then
			count = count + 1
			due[count] = frame
		end
	end

	if count == 0 then
		MutinyWindows.PresentZoom()
		return
	end

	render.UpdateScreenEffectTexture()

	local screen = render.GetScreenEffectTexture()
	local err

	for i = 1, count do
		local frame = due[i]

		due[i] = nil

		if IsValid(frame) and isnumber(frame.MutinySlot) then
			local slot = Slot(frame.MutinySlot)
			local fw, fh = frame:GetSize()
			local zoomed = istable(frame.MutinyZoom)
			local cx, cy = 0, 0

			if not zoomed then
				cx, cy = frame:GetPos()
			end

			frame.MutinyCapX, frame.MutinyCapY = cx, cy

			render.PushRenderTarget(slot.rt)
			render.ClearDepth()
			cam.Start2D()

			render.SetScissorRect(cx, cy, cx + fw, cy + fh, true)

			local ok, fail = pcall(render.DrawTextureToScreenRect, screen, 0, 0, slotW, slotH)

			render.SetScissorRect(0, 0, 0, 0, false)

			if ok then
				if zoomed then
					ok, fail = pcall(frame.PaintAt, frame, 0, 0)
				else
					ok, fail = pcall(frame.PaintManual, frame)
				end
			end

			frame.MutinyPainted = ok

			if ok then
				frame.MutinyCaptureFails = 0
				frame.MutinyCapTime = clock
			else
				render.SetScissorRect(0, 0, 0, 0, false)
				render.SetStencilEnable(false)

				for _ = 1, 4 do
					if not pcall(cam.PopModelMatrix) then break end
				end

				frame.MutinyCaptureFails = frame.MutinyCaptureFails + 1
				err = fail
			end

			if not pcall(cam.End2D) then
				pcall(cam.End3D)
				pcall(cam.End2D)
			end

			render.PopRenderTarget()
		end
	end

	MutinyWindows.PresentZoom()

	if not err then return end

	local now = SysTime()

	if now - lastError < ERROR_INTERVAL then return end

	lastError = now

	ErrorNoHalt("[MutinyWindows] window capture failed: " .. tostring(err) .. "\n")
end)

