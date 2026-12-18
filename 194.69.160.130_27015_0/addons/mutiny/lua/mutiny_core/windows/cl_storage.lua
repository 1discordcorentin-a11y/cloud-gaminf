-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/windows/cl_storage.lua
MutinyWindows = MutinyWindows or {}

local DIR = "mutiny"
local FILE = DIR .. "/xenin_windows.json"

MutinyWindows.Saved = MutinyWindows.Saved or {}

function MutinyWindows.LoadSizes()
	local raw = file.Read(FILE, "DATA")
	if not raw then return end

	local payload = util.JSONToTable(raw)
	if not istable(payload) then return end

	MutinyWindows.Saved = payload
end

function MutinyWindows.SaveSizes()
	if not file.IsDir(DIR, "DATA") then
		file.CreateDir(DIR)
	end

	file.Write(FILE, util.TableToJSON(MutinyWindows.Saved))
end

function MutinyWindows.TitleOf(frame)
	if isstring(frame.MutinyPiPTitle) then return frame.MutinyPiPTitle end
	if isstring(frame.title) then return frame.title end
	if isstring(frame.Title) then return frame.Title end

	if isfunction(frame.GetTitle) then
		local ok, value = pcall(frame.GetTitle, frame)
		if ok and isstring(value) then return value end
	end

	return ""
end

function MutinyWindows.KeyFor(frame)
	if not IsValid(frame) then return end
	if isstring(frame.MutinyKey) then return frame.MutinyKey end

	local class = frame.ClassName
	if not isstring(class) or class == "" then return end
	if class ~= "XeninUI.Frame" then return class end

	local w = math.Round(frame.MutinyBaseW or frame:GetWide())
	local h = math.Round(frame.MutinyBaseH or frame:GetTall())

	return class .. ":" .. MutinyWindows.TitleOf(frame) .. ":" .. w .. "x" .. h
end

function MutinyWindows.Remember(frame)
	if not IsValid(frame) then return end

	local key = MutinyWindows.KeyFor(frame)
	if not key then return end

	local w, h = frame:GetSize()
	local x, y = frame:GetPos()

	local pip = frame.MutinyPiP
	local zoom = frame.MutinyZoom

	if istable(pip) then
		x, y, w, h = pip.x, pip.y, pip.w, pip.h
	elseif istable(zoom) then
		x, y = zoom.x, zoom.y
	end

	MutinyWindows.Saved[key] = {
		w = w / ScrW(),
		h = h / ScrH(),
		x = x / ScrW(),
		y = y / ScrH(),
		s = istable(zoom) and zoom.s or nil,
	}

	MutinyWindows.SaveSizes()
end

function MutinyWindows.Forget(key)
	MutinyWindows.Saved[key] = nil
	MutinyWindows.SaveSizes()
end

function MutinyWindows.TrackRemove(frame)
	if frame.MutinyRemembering then return end
	frame.MutinyRemembering = true

	local original = frame.OnRemove

	frame.OnRemove = function(pnl, ...)
		if IsValid(pnl) and isstring(pnl.MutinyKey) and MutinyWindows.Saved[pnl.MutinyKey] then
			MutinyWindows.Remember(pnl)
		end

		if original then return original(pnl, ...) end
	end
end

function MutinyWindows.Restore(frame)
	if not IsValid(frame) then return end

	local key = MutinyWindows.KeyFor(frame)
	if not key then return end

	local entry = MutinyWindows.Saved[key]
	if not istable(entry) then return end
	if not isnumber(entry.w) or not isnumber(entry.h) then return end
	if not isnumber(entry.x) or not isnumber(entry.y) then return end

	local maxW, maxH = MutinyWindows.MaxSize(frame)
	local minW, minH = 240, 160
	if istable(frame.MutinyMinSize) then
		minW, minH = MutinyWindows.MinSize(frame)
	end
	local w = math.Clamp(math.Round(entry.w * ScrW()), math.min(minW, maxW), maxW)
	local h = math.Clamp(math.Round(entry.h * ScrH()), math.min(minH, maxH), maxH)

	frame:SetSize(w, h)

	local s = frame.MutinyNoZoom ~= true and isnumber(entry.s) and math.Clamp(entry.s, MutinyWindows.ZoomMin, 1) or 1

	local x = math.Clamp(math.Round(entry.x * ScrW()), 0, math.max(ScrW() - math.Round(w * s), 0))
	local y = math.Clamp(math.Round(entry.y * ScrH()), 0, math.max(ScrH() - math.Round(h * s), 0))

	frame:SetPos(x, y)
	frame:InvalidateLayout(true)

	if s >= 1 then return end

	frame.MutinyPendingZoom = {s = s, x = x, y = y}
end

MutinyWindows.LoadSizes()

