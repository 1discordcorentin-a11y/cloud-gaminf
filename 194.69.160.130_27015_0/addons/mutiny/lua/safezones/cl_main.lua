-- oink.industries
-- lua source: addons/mutiny/lua/safezones/cl_main.lua
local PlyMeta = FindMetaTable("Player")

local CurTime = CurTime
local LocalPlayer = LocalPlayer
local ScrW, ScrH = ScrW, ScrH
local draw_SimpleText = draw.SimpleText

local function L(s, ...)
	return string.format(SH_SZ.Language[s] or s, ...)
end

local aligns = {
	topleft = {TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 1, -1},
	top = {TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 0.5, -1},
	topright = {TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP, -1, -1},
	left = {TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1, 0},
	center = {TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 0, 0},
	right = {TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, -1, 0},
	bottomleft = {TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM, 1, 1},
	bottom = {TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 0.5, 1},
	bottomright = {TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM, -1, 1},
}

local hudHidden = false
local baseOffsetX, baseOffsetY

local function OutlinedText(text, font, x, y, col, xa, ya, outline)
	text = tostring(text)
	surface.SetFont(font)
	local w, h = surface.GetTextSize(text)
	local dx = xa == TEXT_ALIGN_CENTER and w / 2 or xa == TEXT_ALIGN_RIGHT and w or 0
	local dy = ya == TEXT_ALIGN_CENTER and h / 2 or ya == TEXT_ALIGN_BOTTOM and h or 0
	surface.SetTextColor(outline.r, outline.g, outline.b, outline.a)
	for ox = -1, 1 do
		for oy = -1, 1 do
			surface.SetTextPos(math.ceil(x + ox - dx), math.ceil(y + oy - dy))
			surface.DrawText(text)
		end
	end
	surface.SetTextPos(math.ceil(x - dx), math.ceil(y - dy))
	if col then
		surface.SetTextColor(col.r, col.g, col.b, col.a)
	else
		surface.SetTextColor(255, 255, 255, 255)
	end
	surface.DrawText(text)
	return w, h
end

function SH_SZ:HUDPaint()
	if (hudHidden) then
		return end

	local sz = self.m_Safe
	if (!sz or !sz.opts.hud) then
		return end

	local styl = self.Style
	local th = self:GetPadding()
	local x, y = ScrW() * 0.5, ScrH() * 0.5

	local xa, ya = TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP
	local align = aligns[self.HUDAlign]
	if (align) then
		xa, ya = align[1], align[2]

		local xx = align[3]
		if (xx == 1) then
			x = th
		elseif (xx == -1) then
			x = ScrW() - th
		end

		local yy = align[4]
		if (yy == 1) then
			y = ScrH() - th - draw.GetFontHeight("SH_SZ.Larger")
		elseif (yy == -1) then
			y = th
		end
	end

	local o = self.HUDOffset
	local ss = o.scale and self:GetScreenScale() or 1
	x = x + o.x * ss
	y = y + o.y * ss

	local _w, _h = OutlinedText(sz.opts.name, "SH_SZ.Largest", x, y, sz.opts.namecol or styl.header, xa, ya, styl.inbg)
	OutlinedText(L(self:GetSafeStatus(LocalPlayer(), sz)), "SH_SZ.Larger", x, y + _h, styl.text, xa, ya, styl.inbg)
end

hook.Add("HUDPaint", "SH_SZ.HUDPaint", function()
	if not MutinyHUD.BeginOpacity("safezones.label") then return end
	SH_SZ:HUDPaint()
	MutinyHUD.End()
end)

MutinyHUD.Bind("safezones.label", function(x, y, w, h, scale, hidden)
	hudHidden = hidden

	local o = SH_SZ.HUDOffset
	if (!o) then return end

	if (baseOffsetX == nil) then
		baseOffsetX = tonumber(o.x) or 0
		baseOffsetY = tonumber(o.y) or 0
	end

	local state = MutinyHUD.Get("safezones.label")
	if (!state) then return end

	local ss = o.scale and SH_SZ:GetScreenScale() or 1
	if (ss == 0) then ss = 1 end

	o.x = baseOffsetX + (x - state.dx) / ss
	o.y = baseOffsetY + (y - state.dy) / ss
end)

net.Receive("SH_SZ.Traverse", function()
	local enter = net.ReadBool()
	if (enter) then
		SH_SZ.m_Safe = {
			enter = net.ReadFloat(),
			opts = {
				name = net.ReadString(),
				namecol = net.ReadColor(),
				noatk = net.ReadBool(),
				ptime = net.ReadFloat(),
				hud = net.ReadBool(),
			}
		}
	else
		SH_SZ.m_Safe = nil
	end
end)

net.Receive("SH_SZ.Notify", function()
	SH_SZ:Notify(net.ReadString(), nil, SH_SZ.Style[net.ReadBool() and "success" or "failure"])
end)

concommand.Add("sh_safezones", function()
	net.Start("SH_SZ.Menu")
	net.SendToServer()
end)

net.Receive("SH_SZ.Menu", function()
	local sz = {}
	for i = 1, net.ReadUInt(16) do
		local t = {}
		sz[net.ReadUInt(16)] = t

		local shapeid = net.ReadUInt(16)
		t.shape = shapeid

		local shape = SH_SZ.ShapesIndex[shapeid]
		if (shape) then
			local points = {}
			for j = 1, shape.points do
				points[j] = net.ReadVector()
			end
			t.points = points
			t.size = net.ReadFloat()
		end

		local opts = {}
		for j = 1, net.ReadUInt(16) do
			opts[net.ReadString()] = net.ReadType()
		end
		t.opts = opts
	end

	MutinyDelivery.Require("safezones.editor", function()
		SH_SZ.SafeZones = sz
		SH_SZ:ShowEditor()
	end)
end)

