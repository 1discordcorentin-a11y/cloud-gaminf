-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/plant/cl_plant_model.lua
zgo2 = zgo2 or {}
zgo2.Plant = zgo2.Plant or {}

function zgo2.Plant.UpdateModel(Plant)
	if not Plant.GetPlantID then return end

	local plant_id = Plant:GetPlantID()
	local plant_data = zgo2.Plant.GetData(plant_id)

	local grow_scale = (1 / zgo2.Plant.GetGrowTime(plant_id,Plant)) * (Plant.LastProgress or 0)

	zgo2.Plant.Update(Plant,plant_data,grow_scale)
end

local GrowColor = Color(106,181,109,255)
function zgo2.Plant.Update(Plant,PlantData,grow_scale)
	if not IsValid(Plant) then return end

	Plant:SetModel(zgo2.Plant.GetMesh(PlantData))

	if not PlantData then return end

	local width, height =  zgo2.Plant.GetFinalSize(Plant,PlantData)

	local vmat = Matrix()
	local scale = Vector(width,width,height) * grow_scale
	vmat:Scale(scale)
	Plant:EnableMatrix( "RenderMultiply", vmat )

	local PotScale = 1
	if not zgo2.Plant.InsideTent(Plant) and IsValid(Plant:GetParent()) then
		PotScale = Plant:GetParent():GetModelScale()
	end

	Plant:SetModelScale(PlantData.style.scale * PotScale)
	Plant:SetupBones()

	Plant:SetColor(zclib.util.LerpColor(grow_scale, GrowColor, color_white))
end

