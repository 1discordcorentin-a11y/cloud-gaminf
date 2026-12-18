-- oink.industries
-- lua source: addons/mutiny/lua/weapons/gmod_tool/stools/shadowremover.lua
TOOL.Category = "Render"
TOOL.Author = "SnowredWolf"
TOOL.Name = "#tool.shadowremover.name"
TOOL.Desc = "#tool.shadowremover.desc"
TOOL.ConfigName = ""
TOOL.ClientConVar[ "valueInterval" ] = 10

shadowremovertool = shadowremovertool or {}
shadowremovertool.proplist = shadowremovertool.proplist or {}

local allowedTypes = {
	['prop_physics'] = true,
	['prop_ragdoll'] = true
}

if CLIENT then
	TOOL.Information = {
		{ name = "info", stage = 1 },
		{ name = "left" },
		{ name = "right" },
		{ name = "reload"},
		{ name = "left_use"},
		{ name = "right_use"}
	}

	language.Add("tool.shadowremover.name", "Shadow Remover")
	language.Add("tool.shadowremover.left", "Remove shadows")
	language.Add("tool.shadowremover.right", "Add shadows")
	language.Add("tool.shadowremover.reload", "Reset brightness")
	language.Add("tool.shadowremover.left_use", "Make the prop darker" )
	language.Add("tool.shadowremover.right_use", "Make the prop brighter" )
	language.Add("tool.shadowremover.desc", "Used to disable map shadows from props, making you able to avoid pitch black props!")
end

function TOOL:LeftClick(trace)
	local ent = trace.Entity
	if not IsEntity(ent) or not allowedTypes[ent:GetClass()] then return false end
	if CLIENT then return true end

	if not self:GetOwner():KeyDown(IN_USE) then
		shadowremovertool.removepropshadow(ent)
	else
		shadowremovertool.makedarker(self, ent)
	end
	return true
end

function TOOL:RightClick(trace)
	local ent = trace.Entity
	if not IsEntity(ent) or not allowedTypes[ent:GetClass()] then return false end
	if CLIENT then return true end

	if not self:GetOwner():KeyDown(IN_USE) then
		shadowremovertool.addpropshadows(ent)
	else
		shadowremovertool.makebrighter(self, ent)
	end
	return true
end

function TOOL:Reload(trace)
	local ent = trace.Entity
	if not IsEntity(ent) or not allowedTypes[ent:GetClass()] then return false end
	if CLIENT then return true end

	if shadowremovertool.proplist[ent] then
		local h, s = ColorToHSV(ent.originalcolor)
		ent.v = select(3, ColorToHSV(ent.originalcolor))
		ent:SetColor(ent.originalcolor)

		if ent.EntityMods and ent.EntityMods.ShadowRemoved then
			ent.EntityMods.ShadowRemoved.v = ent.v
		end
	end
	return true
end

if SERVER then
	local colnew
	local h, s, v
	local entcolor

	function shadowremovertool.removepropshadow(ent)
		if shadowremovertool.proplist[ent] then return false end
		shadowremovertool.proplist[ent] = true
		ent.originalcolor = ent:GetColor()
		_, _, ent.v = ColorToHSV(ent.originalcolor)

		if not ent.EntityMods then ent.EntityMods = {} end
		ent.EntityMods.ShadowRemoved = {
			originalcolor = ent.originalcolor,
			v = ent.v
		}

		ent:SetNW2Bool("ShadowRemoved", true)

		return true
	end

	function shadowremovertool.addpropshadows(ent)
		if not shadowremovertool.proplist[ent] then return false end
		shadowremovertool.proplist[ent] = nil
		ent:SetColor(ent.originalcolor)
		ent.originalcolor = nil
		ent.v = nil

		if ent.EntityMods and ent.EntityMods.ShadowRemoved then
			ent.EntityMods.ShadowRemoved = nil
		end

		ent:SetNW2Bool("ShadowRemoved", false)

		return true
	end

	function shadowremovertool.makedarker(self, ent)
		if not shadowremovertool.proplist[ent] then return false end
		h, s, _ = ColorToHSV(ent.originalcolor)
		local newValue = ent.v - self:GetClientNumber('valueInterval', 10) / 100
		ent.v = math.max(0.0, newValue)
		ent:SetColor(HSVToColor(h, s, ent.v))

		if ent.EntityMods and ent.EntityMods.ShadowRemoved then
			ent.EntityMods.ShadowRemoved.v = ent.v
		end
	end

	function shadowremovertool.makebrighter(self, ent)
		if not shadowremovertool.proplist[ent] then return false end
		h, s, _ = ColorToHSV(ent.originalcolor)
		local newValue = ent.v + self:GetClientNumber('valueInterval', 10) / 100
		ent.v = math.min(1.0, newValue)
		ent:SetColor(HSVToColor(h, s, ent.v))

		if ent.EntityMods and ent.EntityMods.ShadowRemoved then
			ent.EntityMods.ShadowRemoved.v = ent.v
		end
	end

	hook.Add("EntityRemoved", "ShadowRemover_CleanupMemory", function(ent)
		if shadowremovertool.proplist[ent] then
			shadowremovertool.proplist[ent] = nil
		end
	end)

	duplicator.RegisterEntityModifier("ShadowRemoved", function(ply, ent, data)
		if not IsValid(ent) or not allowedTypes[ent:GetClass()] then return end

		shadowremovertool.proplist[ent] = true
		ent.originalcolor = data.originalcolor
		ent.v = data.v

		local h, s = ColorToHSV(data.originalcolor)
		ent:SetColor(HSVToColor(h, s, data.v))

		if not ent.EntityMods then ent.EntityMods = {} end
		ent.EntityMods.ShadowRemoved = data

		ent:SetNW2Bool("ShadowRemoved", true)
	end)
end

function TOOL.BuildCPanel(panel)
	panel:Help("Darkness interval in %")
	panel:NumSlider("Percentage: ", "shadowremover_valueInterval", "1", "100")
	panel:Help("")
	panel:Help("Advanced Duplicator 2 Support:")
	panel:Help("Shadow removal settings are automatically saved and restored when duplicating props!")
end

if CLIENT then
	local function drawUnlit(self)
		render.SuppressEngineLighting(true)
		self:DrawModel()
		render.SuppressEngineLighting(false)
	end

	hook.Add("EntityNetworkedVarChanged", "ShadowRemover", function(ent, name, _, new)
		if name ~= "ShadowRemoved" or not IsValid(ent) then return end
		ent.RenderOverride = new and drawUnlit or nil
	end)

	hook.Add("NotifyShouldTransmit", "ShadowRemover", function(ent, should)
		if should and IsValid(ent) and ent:GetNW2Bool("ShadowRemoved") then
			ent.RenderOverride = drawUnlit
		end
	end)
end

