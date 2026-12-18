-- oink.industries
-- lua source: addons/mutiny/lua/g_protect/client/cl_blockedmodels.lua
local EntMeta = FindMetaTable("Entity")
local EntGetClass = EntMeta.GetClass

local deleteNames = {
	["#spawnmenu.menu.delete"] = true,
	["#collision_off"] = true,
	["#spawnmenu.menu.spawn_with_toolgun"] = true
}

local function addOptions(menu, type, tbl, copy, prespacer, postspacer)
	tbl = util.TableToJSON(tbl)
	if prespacer then
		menu:AddSpacer()
	end

	menu:AddOption( gProtect.config.Prefix..slib.getLang("gprotect", gProtect.config.SelectedLanguage, type == "model" and "add-blocked-models" or "add-blacklisted-ents"), function()
		net.Start("gP:Networking")
		net.WriteUInt(2,2)
		net.WriteUInt(type == "model" and 1 or 2, 2)
		net.WriteString(tbl)
		net.WriteBool(true)
		net.SendToServer()
	end ):SetIcon("icon16/add.png")

	menu:AddOption( gProtect.config.Prefix..slib.getLang("gprotect", gProtect.config.SelectedLanguage, type == "model" and "remove-blocked-models" or "remove-blacklisted-ents"), function()
		net.Start("gP:Networking")
		net.WriteUInt(2,2)
		net.WriteUInt(type == "model" and 1 or 2, 2)
		net.WriteString(tbl)
		net.WriteBool(false)
		net.SendToServer()
	end ):SetIcon("icon16/delete.png")

	if copy then
		menu:AddOption( gProtect.config.Prefix..slib.getLang("gprotect", gProtect.config.SelectedLanguage, "copy-clipboard"), function()
			SetClipboardText(copy)
		end ):SetIcon("icon16/page_copy.png")
	end

	if postspacer then
		menu:AddSpacer()
	end
end

local function HandleMenuOptions(state, menu, name)
	local hovered = vgui.GetHoveredPanel()
	local data = IsValid(hovered) and hovered:GetTable() or {}
	local ply = LocalPlayer()
	if IsValid(hovered) and deleteNames[name] then
		if state == "pre" then
			if data.m_strModelName and name ~= "#spawnmenu.menu.spawn_with_toolgun" then
				addOptions(menu, "model", {[data.m_strModelName] = true}, data.m_strModelName, false, true)
			end
		else
			if data.m_Type == "entity" then
				addOptions(menu, "entity", {[data.m_SpawnName] = true}, data.m_SpawnName, true, true)
			end

			if hovered.ClassName == "ContextMenu" then
				local ent = ply:GetEyeTrace().Entity
				if IsValid(ent) then
					if string.find(EntGetClass(ent), "prop_") then
						local mdl = ent:GetModel()
						addOptions(menu, "model", {[mdl] = true}, mdl, true)
					else
						local classname = EntGetClass(ent)
						addOptions(menu, "entity", {[classname] = true}, classname, true, true)
					end
				end
			end
		end
	end
end

hook.Add("gP:PreAddedDMenuOption", "gP:OverrideMenuOptions", HandleMenuOptions)
hook.Add("gP:PostAddedDMenuOption", "gP:OverrideMenuOptions", HandleMenuOptions)

timer.Simple(1, function()
	local dmenu = baseclass.Get("DMenu")
	slib.wrapFunction(dmenu, "AddOption", function(menu, str) hook.Run("gP:PreAddedDMenuOption", "pre", menu, str) end, function(menu, str) hook.Run("gP:PostAddedDMenuOption", "post", menu, str) end)

	hook.Add( "SpawnlistOpenGenericMenu", "DragAndDropSelectionMenu", function( canvas )

		local selected = canvas:GetSelectedChildren()
		local allow = {}

		for k, v in pairs(selected) do
			if !IsValid(v) then continue end
			local data = v:GetTable()
			if data.m_Type == "entity" then allow["entity"] = true end
			if data.m_strModelName then allow["prop"] = true break end
		end

		local menu = DermaMenu()

		local spawnicons = 0
		local icon = nil
		for id, pnl in pairs( selected ) do
			if ( pnl.InternalAddResizeMenu ) then
				spawnicons = spawnicons + 1
				icon = pnl
			end
		end

		if ( spawnicons > 0 ) then
			icon:InternalAddResizeMenu( menu, function( w, h )

				for id, pnl in pairs( selected ) do
					if ( !pnl.InternalAddResizeMenu ) then continue end
					pnl:SetSize( w, h )
					pnl:InvalidateLayout( true )
					pnl:GetParent():OnModified()
					pnl:GetParent():Layout()
					pnl:SetModel( pnl:GetModelName(), pnl:GetSkinID(), pnl:GetBodyGroup() )
				end

			end, language.GetPhrase( "spawnmenu.menu.resizex" ):format( spawnicons ) )

			menu:AddOption( language.GetPhrase( "spawnmenu.menu.rerenderx" ):format( spawnicons ), function()
				for id, pnl in pairs( selected ) do
					if ( !pnl.RebuildSpawnIcon ) then continue end
					pnl:RebuildSpawnIcon()
				end
			end ):SetIcon( "icon16/picture.png" )
		end

		if allow["prop"] and gProtect.HasPermission(LocalPlayer(), "gProtect_Settings") then
			local models = {}
			for k, v in pairs( selected ) do
				if !IsValid(v) then continue end
				local data = v:GetTable()
				if !data.m_strModelName then continue end
				models[data.m_strModelName] = true
			end

			addOptions(menu, "model", models, false, true, true)
		end

		if allow["entity"] and gProtect.HasPermission(LocalPlayer(), "gProtect_Settings") then
			local entities = {}
			for k, v in pairs( selected ) do
				if !IsValid(v) then continue end
				local data = v:GetTable()
				if !data.m_SpawnName then continue end
				entities[data.m_SpawnName] = true
			end

			addOptions(menu, "entity", entities, false, true, true)
		end

		menu:AddOption( language.GetPhrase( "spawnmenu.menu.deletex" ):format( #selected ), function()

			for k, v in pairs( selected ) do
				v:Remove()
			end

			hook.Run( "SpawnlistContentChanged" )

		end ):SetIcon( "icon16/bin_closed.png" )

		menu:Open()

	end )
end)

gProtect.PublicBlocked = gProtect.PublicBlocked or {}
gProtect.PublicBlockedMeta = gProtect.PublicBlockedMeta or {enabled = false, isBlacklist = true, bypass = {}}

local blockedMode = GetConVar("mty_propblacklist") or CreateClientConVar("mty_propblacklist", "1", true, false, "0 = show blacklisted props normally, 1 = cross them out, 2 = hide them")

local blockedFill = Color(150, 22, 22, 80)
local blockedStroke = Color(228, 58, 58, 235)

local function drawBlockedStroke(x1, y1, x2, y2, thickness)
	local half = math.floor(thickness * .5)

	for i = 0, thickness - 1 do
		local offset = i - half

		surface.DrawLine(x1 + offset, y1, x2 + offset, y2)
		surface.DrawLine(x1, y1 + offset, x2, y2 + offset)
	end
end

local function paintBlockedIcon(w, h)
	surface.SetDrawColor(blockedFill)
	surface.DrawRect(0, 0, w, h)

	local pad = math.max(math.floor(math.min(w, h) * .18), 4)
	local thickness = math.max(math.floor(math.min(w, h) * .05), 2)

	surface.SetDrawColor(blockedStroke)
	drawBlockedStroke(pad, pad, w - pad, h - pad, thickness)
	drawBlockedStroke(w - pad, pad, pad, h - pad, thickness)
end

local function isBlockedModel(mdl)
	local meta = gProtect.PublicBlockedMeta

	if !meta or !meta.enabled then return false end

	local ply = LocalPlayer()

	if IsValid(ply) and istable(meta.bypass) and meta.bypass[ply:GetUserGroup()] then return false end

	local listed = gProtect.PublicBlocked[string.lower(mdl)] and true or false

	return listed == (meta.isBlacklist and true or false)
end

local function applyIconState(pnl)
	local mdl = pnl.m_strModelName

	if !isstring(mdl) or mdl == "" then return false end

	local mode = blockedMode:GetInt()
	local blocked = mode > 0 and isBlockedModel(mdl)
	local relayout = false

	if blocked and mode == 2 then
		if pnl:IsVisible() then
			pnl:SetVisible(false)
			pnl.gPBlockedHidden = true
			relayout = true
		end
	elseif pnl.gPBlockedHidden then
		pnl:SetVisible(true)
		pnl.gPBlockedHidden = nil
		relayout = true
	end

	pnl.gPBlockedMark = blocked and mode == 1 or false

	if !pnl.gPBlockedHooked then
		pnl.gPBlockedHooked = true

		local oldPaintOver = pnl.PaintOver

		pnl.PaintOver = function(s, w, h)
			if oldPaintOver then oldPaintOver(s, w, h) end
			if s.gPBlockedMark then paintBlockedIcon(w, h) end
		end
	end

	return relayout
end

local function walkSpawnMenuPanel(pnl, dirty)
	local children = pnl:GetChildren()

	if !children then return end

	for i = 1, #children do
		local child = children[i]

		if !IsValid(child) then continue end

		if isstring(child.m_strModelName) then
			if applyIconState(child) then
				dirty[pnl] = true
			end
		else
			walkSpawnMenuPanel(child, dirty)
		end
	end
end

local function refreshBlockedIcons()
	local menu = g_SpawnMenu

	if !IsValid(menu) then return end

	local dirty = {}

	walkSpawnMenuPanel(menu, dirty)

	for pnl in pairs(dirty) do
		if IsValid(pnl) then
			pnl:InvalidateLayout(true)
		end
	end
end

timer.Remove("gP:BlockedPropMarks")

hook.Add("OnSpawnMenuOpen", "gP:BlockedPropMarks", function()
	timer.Simple(0, refreshBlockedIcons)

	if timer.Exists("gP:BlockedPropMarks") then return end

	timer.Create("gP:BlockedPropMarks", .25, 0, function()
		local menu = g_SpawnMenu

		if !IsValid(menu) or !menu:IsVisible() then
			timer.Remove("gP:BlockedPropMarks")
			return
		end

		refreshBlockedIcons()
	end)
end)

cvars.AddChangeCallback("mty_propblacklist", function()
	refreshBlockedIcons()
end, "gP:BlockedPropMarks")

concommand.Add("mty_propblacklist_cycle", function()
	RunConsoleCommand("mty_propblacklist", tostring((blockedMode:GetInt() + 1) % 3))
end)

hook.Add("PopulateToolMenu", "gP:BlockedPropMarks", function()
	spawnmenu.AddToolMenuOption("Utilities", "MUTINY", "mty_propblacklist", "Blacklisted Props", "", "", function(panel)
		if !IsValid(panel) then return end

		panel:ClearControls()

		panel:Help("Props on the server blacklist cannot be spawned. Pick how they show up in the spawn menu.")
		panel:Button("Show them normally", "mty_propblacklist", "0")
		panel:Button("Cross them out", "mty_propblacklist", "1")
		panel:Button("Hide them completely", "mty_propblacklist", "2")
	end)
end)

net.Receive("gP:PublicBlockedModels", function()
	local reset = net.ReadBool()
	local final = net.ReadBool()
	local enabled = net.ReadBool()
	local isBlacklist = net.ReadBool()
	local bypass = net.ReadString()
	local len = net.ReadUInt(32)
	local data = len > 0 and net.ReadData(len) or nil

	if reset then
		gProtect.PublicBlocked = {}
	end

	gProtect.PublicBlockedMeta = {
		enabled = enabled,
		isBlacklist = isBlacklist,
		bypass = util.JSONToTable(bypass) or {}
	}

	if data then
		local raw = util.Decompress(data)
		local list = raw and util.JSONToTable(raw)

		if istable(list) then
			for i = 1, #list do
				local mdl = list[i]

				if isstring(mdl) and mdl ~= "" then
					gProtect.PublicBlocked[string.lower(mdl)] = true
				end
			end
		end
	end

	if final then
		refreshBlockedIcons()
	end
end)
