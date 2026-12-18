-- oink.industries
-- lua source: addons/mutiny/lua/zclib/util/cl_3d2dvgui.lua
if SERVER then return end
/*

3D2D VGUI Wrapper
Copyright (c) 2015-2017 Alexander Overvoorde, Matt Stevens

Permission is hereby granted, free of charge, to any person obtaining a copy of
this software and associated documentation files (the "Software"), to deal in
the Software without restriction, including without limitation the rights to
use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of
the Software, and to permit persons to whom the Software is furnished to do so,
subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS
FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR
COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER
IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN
CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

*/

zclib = zclib or {}
zclib.vgui3d = zclib.vgui3d or {}

local origin = Vector(0, 0, 0)
local angle = Angle(0, 0, 0)
local normal = Vector(0, 0, 0)
local scale = 0
local maxrange = 0

local s_angle = Angle(0,0,0)

local function getCursorPos()
	local ply = LocalPlayer()
	local p = util.IntersectRayWithPlane(ply:EyePos(), ply:GetAimVector(), origin, normal)

	if not p then return end
	if WorldToLocal(ply:GetShootPos(), s_angle, origin, angle).z < 0 then return end

	if maxrange > 0 and p:Distance(ply:EyePos()) > maxrange then return end

	local pos = WorldToLocal(p, s_angle, origin, angle)

	return pos.x, -pos.y
end

function zclib.vgui3d.GetCursorPosition(pnl)
	if not IsValid(pnl) then return end
	local cx, cy = getCursorPos()

	local _x = (cx or 0) / (pnl.Scale or 1)
	local _y = (cy or 0) / (pnl.Scale or 1)

	return _x, _y
end

local function getParents(pnl)
	local parents = {}
	local parent = pnl:GetParent()
	while parent do
		table.insert(parents, parent)
		parent = parent:GetParent()
	end
	return parents
end

local function absolutePanelPos(pnl)
	local x, y = pnl:GetPos()
	local parents = getParents(pnl)

	for _, parent in ipairs(parents) do
		local px, py = parent:GetPos()
		x = x + px
		y = y + py
	end

	return x, y
end

local function pointInsidePanel(pnl, x, y)
	local px, py = absolutePanelPos(pnl)
	local sx, sy = pnl:GetSize()

	if not x or not y then return end

	x = x / scale
	y = y / scale

	return pnl:IsVisible() and x >= px and y >= py and x <= px + sx and y <= py + sy
end

local inputWindows = {}
local usedpanel = {}

local function postPanelEvent(pnl, event, ...)
	if not IsValid(pnl) or not pnl:IsVisible() or not pointInsidePanel(pnl, getCursorPos()) then return false end

	local handled = false

	for i, child in pairs(table.Reverse(pnl:GetChildren())) do
		if postPanelEvent(child, event, ...) then
			handled = true
			break
		end
	end

	if not handled and pnl[event] then
		pnl[event](pnl, ...)
		usedpanel[pnl] = {...}
		return true
	else
		return false
	end
end

local function checkHover(pnl, x, y, found)
	if not (x and y) then
		x, y = getCursorPos()
	end

	local validchild = false
	for c, child in pairs(table.Reverse(pnl:GetChildren())) do
		if not child:IsMouseInputEnabled() then continue end

		local check = checkHover(child, x, y, found or validchild)

		if check then
			validchild = true
		end
	end

	if found then
		if pnl.Hovered then
			pnl.Hovered = false
			if pnl.OnCursorExited then pnl:OnCursorExited() end
		end
	else
		if not validchild and pointInsidePanel(pnl, x, y) then
			pnl.Hovered = true
			if pnl.OnCursorEntered then pnl:OnCursorEntered() end

			return true
		else
			pnl.Hovered = false
			if pnl.OnCursorExited then pnl:OnCursorExited() end
		end
	end

	return false
end

hook.Add("KeyPress", "zclib.vgui3d.VGUI3D2DMousePress", function(_, _key)
	if _key == IN_USE then
		for pnl in pairs(inputWindows) do
			if IsValid(pnl) then
				origin = pnl.Origin
				scale = pnl.Scale
				angle = pnl.Angle
				normal = pnl.Normal

				local key = input.IsKeyDown(KEY_LSHIFT) and MOUSE_RIGHT or MOUSE_LEFT

				postPanelEvent(pnl, "OnMousePressed", key)
			end
		end
	end
end)

hook.Add("KeyRelease", "zclib.vgui3d.VGUI3D2DMouseRelease", function(_, _key)
	if _key == IN_USE then
		for pnl, key in pairs(usedpanel) do
			if IsValid(pnl) then
				origin = pnl.Origin
				scale = pnl.Scale
				angle = pnl.Angle
				normal = pnl.Normal

				if pnl["OnMouseReleased"] then
					pnl["OnMouseReleased"](pnl, key[1])
				end

				usedpanel[pnl] = nil
			end
		end
	end
end)

hook.Add("CalcAbsolutePosition", "zclib.vgui3d.VGUI3D2DEntPosChange", function(pos,ang)
	zclib.vgui3d.Start3D2D(pos,ang,origin)
end)

function zclib.vgui3d.Start3D2D(pos, ang, res)
	origin = pos
	scale = res
	angle = ang
	normal = ang:Up()
	maxrange = 0

	cam.Start3D2D(pos, ang, res)
end

function zclib.vgui3d.MaxRange3D2D(range)
	maxrange = isnumber(range) and range or 0
end

function zclib.vgui3d.IsPointingPanel(pnl)
	origin = pnl.Origin
	scale = pnl.Scale
	angle = pnl.Angle
	normal = pnl.Normal

	return pointInsidePanel(pnl, getCursorPos())
end

local meta_Panel = FindMetaTable("Panel")
function meta_Panel:ZCLIBPaint3D2D()
	if not self:IsValid() then return end

	inputWindows[self] = true

	if self.Think and not self.OThink then
		self.OThink = self.Think

		self.Think = function()
			origin = self.Origin
			scale = self.Scale
			angle = self.Angle
			normal = self.Normal
			self:OThink()
		end
	end

	checkHover(self)

	self.Origin = origin
	self.Scale = scale
	self.Angle = angle
	self.Normal = normal

	self:SetPaintedManually(false)
		self:PaintManual()
	self:SetPaintedManually(true)
end

function zclib.vgui3d.End3D2D()
	cam.End3D2D()
end

