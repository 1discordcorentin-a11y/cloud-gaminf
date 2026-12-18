-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/weedblock/cl_weedblock.lua
zgo2 = zgo2 or {}
zgo2.Weedblock = zgo2.Weedblock or {}
zgo2.Weedblock.List = zgo2.Weedblock.List or {}

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local PlyKeyDown = PlyMeta.KeyDown
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function zgo2.Weedblock.Initialize(Weedblock)
	Weedblock:DestroyShadow()

	timer.Simple(0.5, function()
		if IsValid(Weedblock) then
			Weedblock.m_Initialized = true
		end
	end)
end

function zgo2.Weedblock.Think(Weedblock)
	if zgo2.Plant.UpdateMaterials[ Weedblock ] == nil then
		zgo2.Plant.UpdateMaterials[ Weedblock ] = true
	end
end

function zgo2.Weedblock.Draw(Weedblock)
	if not LocalPlayer().zgo2_Initialized then return end
	if not zclib.Convar.GetBool("zclib_cl_drawui") then return end
	if zclib.util.InDistance(EntGetPos(Weedblock), EntGetPos(LocalPlayer()), zgo2.util.RenderDistance_UI) == false then return end

	if zclib.Entity.GetLookTarget() ~= Weedblock then return end

	local id = Weedblock:GetWeedID()
	if id and id > 0 then
		zgo2.HUD.Draw(Weedblock,function()
			local name = zgo2.Plant.GetName(id)
			local amount = Weedblock:GetWeedAmount() or zgo2.config.Packer.Capacity
			local displayText = math.Round(amount) .. zgo2.config.UoM

			local nameBoxSize = zclib.util.GetTextSize(name, zclib.GetFont("zclib_world_font_medium")) * 1.2
			local amountBoxSize = zclib.util.GetTextSize(displayText, zclib.GetFont("zclib_world_font_medium")) * 1.2
			local boxSize = math.max(nameBoxSize, amountBoxSize)

			draw.RoundedBox(20, -boxSize/2, -210, boxSize, 150, zclib.colors["black_a200"])
			draw.SimpleText(name, zclib.GetFont("zclib_world_font_medium"), 0, -170, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText(displayText, zclib.GetFont("zclib_world_font_medium"), 0, -130, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			if PlyKeyDown(LocalPlayer(), IN_SPEED) and amount >= 2000 then
				draw.SimpleText("Hold SHIFT + USE to split in half", zclib.GetFont("zclib_world_font_small"), 0, -90, Color(100, 255, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			elseif amount < 2000 then
				draw.SimpleText("Too small to split (min 2000kg)", zclib.GetFont("zclib_world_font_small"), 0, -90, Color(255, 100, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			else
				draw.SimpleText("Hold USE to convert to jars", zclib.GetFont("zclib_world_font_small"), 0, -90, Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end

			draw.SimpleText("▼", zclib.GetFont("zclib_world_font_large"), 0, -20, zclib.colors["black_a200"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end,0.08)
	end

	if Weedblock:GetProgress() <= 0 then return end

	if Weedblock.NextSound == nil or CurTime() > Weedblock.NextSound then
		zclib.Sound.EmitFromEntity("zgo2_plant_cut", Weedblock)
		Weedblock.NextSound = CurTime() + math.Rand(0.5,0.7)
	end

	cam.Start2D()
		local pos = Weedblock:GetPos():ToScreen()
		zgo2.util.DrawBar(300, 40, zclib.Materials.Get("zgo2_icon_scissor"), zclib.colors[ "green01" ], pos.x, pos.y, math.Clamp((1 / 100) * Weedblock:GetProgress(), 0, 1))
	cam.End2D()
end
