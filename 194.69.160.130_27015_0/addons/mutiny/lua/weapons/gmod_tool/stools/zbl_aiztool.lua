-- oink.industries
-- lua source: addons/mutiny/lua/weapons/gmod_tool/stools/zbl_aiztool.lua

AddCSLuaFile()

TOOL.Category = "Zeros GenLab"
TOOL.Name = "#Anti Infection Zone"
TOOL.Command = nil
TOOL.ClientConVar["ZoneRadius"] = 500

if (CLIENT) then
	language.Add("tool.zbl_aiztool.name", "Zeros GenLab - Anti Infection Zone")
	language.Add("tool.zbl_aiztool.desc", "LeftClick: Creates a Anti Infection Zone. \nRightClick: Removes a Anti Infection Zone.")
	language.Add("tool.zbl_aiztool.0", "LeftClick: Creates a Anti Infection Zone.")
end

function TOOL:LeftClick(trace)
	local trEnt = trace.Entity

	if trEnt:IsPlayer() then return false end

	if (CLIENT) then return end

	if (trEnt:GetClass() == "worldspawn") then

		if trace.Hit and trace.HitPos and zclib.util.InDistance(trace.HitPos, self:GetOwner():GetPos(), 3000) and zclib.Player.IsAdmin(self:GetOwner()) then

			local _radius = self:GetClientNumber("ZoneRadius", 3)

			zbl.AIZ.Add(trace.HitPos,_radius,self:GetOwner())
		end

		return true
	else
		return false
	end
end

function TOOL:RightClick(trace)
	if (trace.Entity:IsPlayer()) then return false end
	if (CLIENT) then return end

	if trace.Hit and trace.HitPos then
		if zclib.util.InDistance(trace.HitPos, self:GetOwner():GetPos(), 1000) and zclib.Player.IsAdmin(self:GetOwner()) then
			zbl.AIZ.Remove(trace.HitPos, self:GetOwner(),self:GetClientNumber("ZoneRadius", 3))
		end

		return true
	else
		return false
	end
end

function TOOL:Deploy()
	if SERVER then
		local ply = self:GetOwner()
		timer.Simple(0.25,function()
			if IsValid(ply) and zclib.Player.IsAdmin(ply) and zbl and zbl.AIZ then
				zbl.AIZ.Show(ply)
			end
		end)
	end
end

function TOOL:Holster()
	if SERVER and zbl and zbl.AIZ then
		zbl.AIZ.Hide(self:GetOwner())
	end
end

function TOOL.BuildCPanel(CPanel)
	CPanel:AddControl("Header", {
		Text = "#tool.zbl_aiztool.name",
		Description = "#tool.zbl_aiztool.desc"
	})

	CPanel:NumSlider("Zone Radius", "zbl_aiztool_ZoneRadius", 100, 2000, 0)

	CPanel:AddControl("label", {
		Text = "Saves all the Anti Infection Zones that are currently on the Map"
	})

	CPanel:Button("Save Anti Infection Zone", "zbl_aiz_save")

	CPanel:AddControl("label", {
		Text = " "
	})
	CPanel:AddControl("label", {
		Text = "Removes all the Anti Infection Zones that are currently on the Map"
	})

	CPanel:Button("Remove Anti Infection Zones", "zbl_aiz_remove")
end

