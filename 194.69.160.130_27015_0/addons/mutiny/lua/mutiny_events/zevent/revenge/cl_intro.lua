-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/revenge/cl_intro.lua
if SERVER then return end

zpn = zpn or {}
zpn.RevengeIntro = zpn.RevengeIntro or {}

local I = zpn.RevengeIntro

if I.Stop then I.Stop() end

I.Version = 20261011
I.LastSerial = I.LastSerial or 0
I.Active = false

local LENGTH = 5
local FACE = 300
local GAP = 60
local SLAM = 0.22
local OUT = 0.45

local state
local fonts = {}
local white = Color(255, 255, 255)
local red = Color(214, 58, 48)
local muted = Color(196, 188, 184)

local faces = {
	{ name = "Frank", mat = Material("backrooms/frank", "smooth"), at = 0.15, x = 960 - (FACE + GAP) / 2 },
	{ name = "Treatment", mat = Material("backrooms/treatment", "smooth"), at = 0.55, x = 960 + (FACE + GAP) / 2 },
}

local cues = {
	{ 0.15, "ambient/machines/thumper_hit.wav", 100 },
	{ 0.55, "ambient/machines/thumper_hit.wav", 86 },
}

local function finite(n)
	return type(n) == "number" and n == n and n > -math.huge and n < math.huge
end

local function clamp(n)
	return math.Clamp(n, 0, 1)
end

local function settle(n)
	n = clamp(n)
	return 1 - (1 - n) ^ 3
end

local function suppressed()
	if gui.IsGameUIVisible() then return true end
	if MutinyComp and MutinyComp.MatchActive then return true end
	if GANGTURF and GANGTURF.IsLocalPlayerInInstance and GANGTURF:IsLocalPlayerInInstance() then return true end
	if MutinyBackrooms and MutinyBackrooms.Client and MutinyBackrooms.Client.inside == true then return true end
	if MutinyHUD and MutinyHUD.Hidden and MutinyHUD.Hidden("events.banner") then return true end
	return false
end

local function font(face, size, s)
	local px = math.Clamp(math.Round(size * s), 8, 200)
	local id = "Mutiny.Revenge." .. face .. "." .. px
	if not fonts[id] then
		surface.CreateFont(id, { font = face, size = px, weight = 500, antialias = true, extended = true })
		fonts[id] = true
	end
	return id
end

local function text(value, f, x, y, color, a, s)
	local off = math.max(1, math.Round(2 * s))
	draw.SimpleText(value, f, x + off, y + off, Color(0, 0, 0, 150 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(value, f, x, y, Color(color.r, color.g, color.b, 255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function I.DrawAt(t, w, h)
	if not finite(t) or t < 0 or t >= LENGTH or not finite(w) or not finite(h) or w <= 0 or h <= 0 then return end

	local s = math.min(w / 1920, h / 1080)
	local ox, oy = (w - 1920 * s) * 0.5, (h - 1080 * s) * 0.5
	local fade = clamp(t / 0.25) * clamp((LENGTH - t) / OUT)

	surface.SetDrawColor(0, 0, 0, 222 * fade)
	surface.DrawRect(0, 0, w, h)

	local nameFont = font("Montserrat Bold", 36, s)

	for _, f in ipairs(faces) do
		local k = clamp((t - f.at) / SLAM)
		if k > 0 then
			local a = fade * clamp(k * 3)
			local size = FACE * (1 + 0.3 * (1 - settle(k))) * s
			local cx, cy = ox + f.x * s, oy + 410 * s

			if not f.mat:IsError() then
				surface.SetMaterial(f.mat)
				surface.SetDrawColor(255, 255, 255, 255 * a)
				surface.DrawTexturedRect(cx - size / 2, cy - size / 2, size, size)
			end

			surface.SetDrawColor(red.r, red.g, red.b, 255 * a)
			surface.DrawRect(cx - FACE / 2 * s, oy + 578 * s, FACE * s, math.max(2, math.Round(4 * s)))

			text(f.name, nameFont, cx, oy + 618 * s, white, a, s)
		end
	end

	local title = clamp((t - 0.95) / 0.35)
	if title > 0 then
		local a = fade * title
		local rise = (1 - settle(title)) * 14 * s
		text("Directors Revenge", font("Montserrat Bold", 84, s), ox + 960 * s, oy + 736 * s + rise, white, a, s)
	end

	local tag = clamp((t - 1.2) / 0.35)
	if tag > 0 then
		text("Kill them for candy", font("Montserrat Medium", 26, s), ox + 960 * s, oy + 806 * s, muted, fade * tag, s)
	end
end

function I.Stop(serial)
	if serial ~= nil then
		if not finite(serial) or serial < I.LastSerial then return false end
		I.LastSerial = serial
	end
	state = nil
	I.Active = false
	return true
end

function I.Begin(start, duration, serial)
	if not finite(start) or not finite(duration) or not finite(serial) or duration <= 0 or duration > 120 or serial < 0 or serial > 4294967295 or serial % 1 ~= 0 then return false end
	if serial <= I.LastSerial then return false end
	I.Stop()
	I.LastSerial = serial
	if CurTime() >= start + duration then return false end
	state = { start = start, duration = duration, serial = serial, nextCue = 1 }
	I.Active = true
	return true
end

net.Receive("zpn_RevengeIntro", function()
	local active, start, duration, serial = net.ReadBool(), net.ReadFloat(), net.ReadFloat(), net.ReadUInt(32)
	if active then I.Begin(start, duration, serial) else I.Stop(serial) end
end)

hook.Add("Think", "zpn.RevengeIntro", function()
	if not state then return end
	local elapsed = CurTime() - state.start
	if elapsed >= state.duration then I.Stop() return end
	if elapsed < 0 then return end
	local t = elapsed / state.duration * LENGTH
	local quiet = suppressed() or not IsValid(LocalPlayer())
	while cues[state.nextCue] and t >= cues[state.nextCue][1] do
		local cue = cues[state.nextCue]
		state.nextCue = state.nextCue + 1
		if not quiet and t - cue[1] < 0.4 then
			LocalPlayer():EmitSound(cue[2], 75, cue[3], 0.4, CHAN_STATIC)
		end
	end
end)

hook.Add("HUDPaint", "zpn.RevengeIntro", function()
	if not state or suppressed() then return end
	local t = (CurTime() - state.start) / state.duration * LENGTH
	local ok, err = pcall(I.DrawAt, t, ScrW(), ScrH())
	if not ok then
		I.Stop()
		ErrorNoHalt("[Directors Revenge intro] " .. tostring(err) .. "\n")
	end
end)

hook.Add("ShutDown", "zpn.RevengeIntro", function() I.Stop() end)

