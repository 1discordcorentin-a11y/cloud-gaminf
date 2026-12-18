-- oink.industries
-- lua source: addons/mutiny/lua/entities/lean_cup/cl_init.lua
include("shared.lua")
local CurTime = CurTime
local math_sin = math.sin
local draw_RoundedBox = draw.RoundedBox

function ENT:Draw()
	self:DrawModel()
end

local box = (box or nil)
net.Receive("lean_sendeffects", function()
	local onlean = net.ReadBool()
	if onlean then
		if IsValid(box) then box:Remove() end
		box = vgui.Create("DPanel")
		box:SetSize(ScrW(),ScrH())
		box:SetMouseInputEnabled(false)
		box:SetKeyboardInputEnabled(false)
		box.Paint = function(self,w,h)
			draw_RoundedBox(0,0,0,w,h,Color( 0, 0, 0, math.abs(math_sin(CurTime()*2)*225) ))
		end
	elseif IsValid(box) then
		box:Remove()
		box = nil
	end
end)
