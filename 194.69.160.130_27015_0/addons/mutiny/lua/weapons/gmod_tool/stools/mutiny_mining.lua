-- oink.industries
-- lua source: addons/mutiny/lua/weapons/gmod_tool/stools/mutiny_mining.lua
TOOL.Category = "Mutiny"
TOOL.Name = "Setup Minerals"

TOOL.Information = {
	{ name = "left" },
	{ name = "right" }
}

if CLIENT then
	language.Add( "tool.mutiny_mining.name", "Setup Minerals" )
	language.Add( "tool.mutiny_mining.desc", "Configure, spawn & save mining entities" )

	language.Add( "tool.mutiny_mining.selecttype", "Select mineral" )
	language.Add( "tool.mutiny_mining.minerals", "Amount of minerals" )
	language.Add( "tool.mutiny_mining.durability", "Rock durability" )
	language.Add( "tool.mutiny_mining.scale", "Rock scale" )
	language.Add( "tool.mutiny_mining.small_rocks", "Show small rocks" )

	language.Add( "tool.mutiny_mining.left", "Spawn selected mineral at your aim." )
	language.Add( "tool.mutiny_mining.right", "Save all entities." )
end

TOOL.ClientConVar[ "mineral_type" ] = "None selected"
TOOL.ClientConVar[ "minerals" ] = MUTINY_Mining.Config.MinimumMinerals
TOOL.ClientConVar[ "durability" ] = MUTINY_Mining.Config.MinimumDurability
TOOL.ClientConVar[ "scale" ] = 1
TOOL.ClientConVar[ "small_rocks" ] = 1

local map = string.lower( game.GetMap() )

function TOOL:LeftClick( tr )
	local cur_time = CurTime()

	if ( self.LastUsed or 0 ) > cur_time then
		return
	end
	self.LastUsed = cur_time + 1

	local target = tr.Entity
	local hitpos = tr.HitPos + tr.HitNormal
	local ply = self:GetOwner()

	if not SERVER then
		return
	end

	if not ply:IsSuperAdmin() then
		MUTINY_Mining.NotifyPlayer( ply, "Only administrators can perform this action!" )
		return
	end

	local selected_type = self:GetClientInfo( "mineral_type" )

	if selected_type == "None selected" then
		MUTINY_Mining.NotifyPlayer( ply, "You must select a type of mineral from the list!" )
		return
	end

	if selected_type == "Random" then
		local rand_mineral_keys = table.GetKeys( MUTINY_Mining.Rocks )
		local rand_mineral = table.Random( rand_mineral_keys )

		selected_type = rand_mineral
	end

	local rock_scale = self:GetClientInfo( "scale" )
	local show_small_rocks = tonumber( self:GetClientInfo( "small_rocks" ) )
	local minerals_amount = self:GetClientInfo( "minerals" )
	local rock_durability = self:GetClientInfo( "durability" )

	local rock_entity = ents.Create( "mutiny_mining_rock" )
	rock_entity:SetPos( hitpos )
	rock_entity:SetAngles( Angle( 0, ply:GetAngles().y - 180, 0 ) )
	rock_entity:SetCreator( ply )
	rock_entity:Spawn()
	rock_entity:SetModelScale( rock_entity:GetModelScale() * rock_scale, 0 )
	rock_entity:Activate()

	rock_entity:SetMineralType( selected_type )

	if show_small_rocks == 0 then
		rock_entity:SetBodygroup( 1, 1 )
	elseif show_small_rocks == 1 then
		rock_entity:SetBodygroup( 1, 0 )
	end

	rock_entity:SetStartMinerals( minerals_amount )
	rock_entity:SetMineralsLeft( minerals_amount )

	rock_entity:SetStartDurability( rock_durability )
	rock_entity:SetDurabilityLeft( rock_durability )

	local ent_table = {
		EntityVector = rock_entity:GetPos(),
		EntityAngles = rock_entity:GetAngles(),
		MineralType = rock_entity:GetMineralType(),
		Scale = rock_entity:GetModelScale(),
		SmallRocks = rock_entity:GetBodygroup( 1 ),
		MineralsAmount = rock_entity:GetStartMinerals(),
		Durability = rock_entity:GetStartDurability(),
	}

	local auto_increment_id = 0

	for k, v in ipairs( file.Find( "craphead_scripts/mutiny_mining/".. map .."/rock_*.json", "DATA" ) ) do
		auto_increment_id = auto_increment_id + 1
	end
	file.Write( "craphead_scripts/mutiny_mining/".. map .."/rock_".. auto_increment_id + 1 ..".json", util.TableToJSON( ent_table ), "DATA" )

	rock_entity.FileName = "rock_".. auto_increment_id ..".json"

	MUTINY_Mining.NotifyPlayer( ply, "The rock has successfully been spawned." )
	MUTINY_Mining.NotifyPlayer( ply, "Right click to save all rocks to the map." )
end

function TOOL:RightClick( tr )
	local cur_time = CurTime()

	if ( self.LastUsed or 0 ) > cur_time then
		return
	end
	self.LastUsed = cur_time + 1

	if not SERVER then
		return
	end

	local ply = self:GetOwner()
	ply:ConCommand( "mutiny_mining_saveents" )
end

function TOOL.BuildCPanel( panel )
	panel:SetName( "#tool.mutiny_mining.name" )

	panel:AddControl( "Header", { Description = "#tool.mutiny_mining.desc" } )

	local combo = panel:AddControl( "ListBox", { Label = "#tool.mutiny_mining.selecttype" } )
	for k, type in pairs( MUTINY_Mining.Rocks ) do
		combo:AddOption( type.Name, { mutiny_mining_mineral_type = type.Name } )
	end
	combo:AddOption( "Random", { mutiny_mining_mineral_type = "Random" } )

	panel:AddControl( "Slider", { Label = "#tool.mutiny_mining.minerals", Command = "mutiny_mining_minerals", Type = "Int", Min = MUTINY_Mining.Config.MinimumMinerals, Max = MUTINY_Mining.Config.MaximumMinerals } )
	panel:AddControl( "Slider", { Label = "#tool.mutiny_mining.durability", Command = "mutiny_mining_durability", Type = "Float", Min = MUTINY_Mining.Config.MinimumDurability, Max = MUTINY_Mining.Config.MaximumDurability } )
	panel:AddControl( "Slider", { Label = "#tool.mutiny_mining.scale", Command = "mutiny_mining_scale", Type = "Float", Min = 0.4, Max = 2 } )
	panel:AddControl( "Checkbox", { Label = "#tool.mutiny_mining.small_rocks", Command = "mutiny_mining_small_rocks" } )
end

local tool_col_bg = Color( 62, 173, 229, 255 )

function TOOL:DrawToolScreen( w, h )
	surface.SetDrawColor( tool_col_bg )
	surface.DrawRect( 0, 0, w, h )

	local selected_type = self:GetClientInfo( "mineral_type" )
	local minerals_amount = self:GetClientInfo( "minerals" )
	local rock_durability = self:GetClientInfo( "durability" )

	draw.SimpleText( "#tool.mutiny_mining.name", "Mutiny_Mining_Font_Toolgun", w / 2, h * 0.15, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )

	draw.SimpleText( "Selected: ".. selected_type, "Mutiny_Mining_Font_Toolgun", w * 0.05, h * 0.3, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_LEFT )

	draw.SimpleText( "Minerals: ".. minerals_amount, "Mutiny_Mining_Font_Toolgun", w * 0.05, h * 0.45, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_LEFT )

	draw.SimpleText( "Durability: ".. rock_durability, "Mutiny_Mining_Font_Toolgun", w * 0.05, h * 0.60, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_LEFT )
end

function TOOL:UpdateGhostEntity( ent, ply )
	if not IsValid( ent ) then
		return
	end

	local trace = ply:GetEyeTrace()
	local target = trace.Entity

	if ( not trace.Hit or IsValid( target ) and ( target:GetClass() == "mutiny_mining_rock" or target:IsPlayer() ) ) then
		ent:SetNoDraw( true )
		return
	end

	local ang = Angle( 0, ply:GetAngles().y - 180, 0 )

	local min = ent:OBBMins()
	ent:SetPos( trace.HitPos - trace.HitNormal * min.z )
	ent:SetAngles( ang )

	ent:SetNoDraw( false )
end

function TOOL:Think()
	local mdl = "models/craphead_scripts/mining/craphead_miningrock.mdl"

	if not IsValid( self.GhostEntity ) or self.GhostEntity:GetModel() != mdl then
		self:MakeGhostEntity( mdl, Vector( 0, 0, 0 ), Angle( 0, 0, 0 ) )
	end

	self:UpdateGhostEntity( self.GhostEntity, self:GetOwner() )
end
