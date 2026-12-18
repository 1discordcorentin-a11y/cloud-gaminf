-- oink.industries
-- lua source: addons/mutiny/lua/universal_ammo/config_menu.lua

UniversalAmmo.Menu = {}
local config = {}
UniversalAmmo.Config = function() return config end

local function updateServerConfig(configName, className, value)
	local networkMapping = {
		['ammo'] = "UniversalAmmo_SetAmmoCount",
		['darkrp'] = "UniversalAmmo_SetDarkRPAmmo"

	}

	if istable(value) then
		value = util.TableToJSON(value)
	end

	net.Start(networkMapping[configName])
		net.WriteString(className)
		net.WriteString(tostring(value))
	net.SendToServer()
end
UniversalAmmo.UpdateServerConfig = updateServerConfig

UniversalAmmo.Menu.IsOpen = function()
	return UniversalAmmo.Menu.Frame ~= nil
end

local MAX_DOWNLOAD_ATTEMPTS = 5
local downloadAttempts = 0

net.Receive("UniversalAmmo_DownloadConfig", function()
	local downloaded = net.ReadTable()

	if table.Count(config) == 0 and istable(downloaded) and table.Count(downloaded) > 0 then
		config = downloaded
		hook.Run("UniversalAmmo_DownloadedConfig", config)
	end

	if table.Count(config) > 0 then
		timer.Remove("UniversalAmmo_DownloadConfig")
	end
end)
timer.Create("UniversalAmmo_DownloadConfig", 10, 0, function()
	if table.Count(config) > 0 or downloadAttempts >= MAX_DOWNLOAD_ATTEMPTS then
		timer.Remove("UniversalAmmo_DownloadConfig")
		return
	end

	local ply = LocalPlayer()

	if IsValid(ply) then
		downloadAttempts = downloadAttempts + 1
		net.Start("UniversalAmmo_DownloadConfig")
		net.SendToServer()
	end
end)

UniversalAmmo.UpdateLocalConfig = function(configName, className, value)

	if configName == 'darkrp' then
		value = util.JSONToTable(value)
	end

	if configName == 'ammo' then
		value = tonumber(value)
	end

	config[configName] = config[configName] or {}
	config[configName][className] = value

	hook.Run('UniversalAmmo_OnConfigChanged',
		configName,
		className,
		value
	)
end

UniversalAmmo.Menu.UpdateConfig = function(configName, className, value)
	UniversalAmmo.UpdateLocalConfig(configName, className, value)

	if UniversalAmmo.Menu.IsOpen() then
		if UniversalAmmo.Menu.Panel and UniversalAmmo.Menu.Panel[configName] then
			UniversalAmmo.Menu.Panel[configName].UpdateRow(className, value)
		end
	end
end
net.Receive("UniversalAmmo_OnConfigChanged", function()
	UniversalAmmo.Menu.UpdateConfig(
		net.ReadString(),
		net.ReadString(),
		net.ReadString()
	)
end)

hook.Add("AddToolMenuCategories", "CustomCategory222", function()
	spawnmenu.AddToolCategory("Utilities", "Universal_Ammo", "Universal Ammo")
end)

local function createRow(className, value, possibleValues)
	local row = {}

	local classLabel = vgui.Create("DLabel")
	classLabel:Dock(LEFT)
	classLabel:SetTextColor(Color(0,0,0,255))
	classLabel:SetText(className)
	classLabel:SetTooltip(className)
	row.classLabel = classLabel

	local valueEntry = vgui.Create("DTextEntry")
	valueEntry:Dock(RIGHT)
	valueEntry:SetText(value)
	valueEntry:SetNumeric(true)
	valueEntry.OnEnter = function(self)
		updateServerConfig('ammo', className, self:GetValue())
	end
	valueEntry.OnLoseFocus = function( self )
		local ammo = config['ammo'] or {}

		if tostring(self:GetValue()) ~= tostring(ammo[className]) then
			updateServerConfig('ammo', className, self:GetValue())
		end
	end
	row.valueEntry = valueEntry

	return row
end

UniversalAmmo.Menu.Generate = function(panel)
	UniversalAmmo.Menu.Frame = panel
	UniversalAmmo.Menu.Panel = {}
	UniversalAmmo.Menu.Panel['ammo'] = panel
	panel:DockPadding(0, 0, 0, 5)
	panel:ClearControls()

	local rows = {}
	local possibleValues = UniversalAmmo.GetAmmoClasses()

	if not IsValid(UniversalAmmo.Menu.HiddenPanel) then
		UniversalAmmo.Menu.HiddenPanel = vgui.Create("DPanel")
		UniversalAmmo.Menu.HiddenPanel:Hide()
	end

	panel.AddRow = function(className, value)
		local row = createRow(
			className,
			value,
			possibleValues
		)
		panel:AddItem(row.classLabel, row.valueEntry)
		table.insert(rows, row)
	end

	panel.PopulateRows = function(classAndValue)
		if classAndValue then
			for class, value in pairs(classAndValue) do
				panel.AddRow(class, value)
			end
		end
	end

	panel.ClearRows = function()
		for k, v in pairs(rows) do
			v.classLabel:Remove()
			v.valueEntry:Remove()
		end
		rows = {}
	end

	panel.UpdateRow = function(className, value)
		for i, row in ipairs(rows) do
			if row.classLabel:GetText() == className then
				row.valueEntry:SetText(value)
				break
			end
		end
	end

	panel.RowsToTable = function()
		local tbl = {}

		for k, row in pairs(rows) do
			table.insert(tbl, {
				Key = row.classLabel:GetText(),
				Value = row.valueEntry:GetValue()
			})
		end

		return tbl
	end

	panel.SortRows = function(text)
		local prevRows = panel.RowsToTable()
		panel.ClearRows()
		table.sort(
			prevRows,
			function(a, b)
				return UniversalAmmo.StringLikeness(a.Key, text)
					> UniversalAmmo.StringLikeness(b.Key, text)
			end
		)
		for k, row in ipairs(prevRows) do
			panel.AddRow(row.Key, row.Value)
		end
	end

	local sortEntry = panel:TextEntry('Sort')
	sortEntry:SetPlaceholderText("sort by class name")
	sortEntry.OnChange = function(self)
		local searchText = self:GetValue()
		panel.SortRows(searchText)
	end
	panel.sortEntry = sortEntry

	local primaryAmmoBtn = vgui.Create("DButton", heldAmmoPanel)
	primaryAmmoBtn:SetText("Primary: ")
	primaryAmmoBtn:Dock(FILL)
	primaryAmmoBtn.DoClick = function()
		local wep = LocalPlayer():GetActiveWeapon()

		if not IsValid(wep) then return end

		local primary = wep:GetPrimaryAmmoType()
		if primary ~= -1 then
			panel.sortEntry:SetText(game.GetAmmoName(primary))
			panel.sortEntry:OnChange()
		end
	end
	primaryAmmoBtn.Think = function(self)
		local wep = LocalPlayer():GetActiveWeapon()
		local primary = IsValid(wep) and wep:GetPrimaryAmmoType() or -1
		self:SetDisabled(primary==-1)
		if primary ~= -1 then
			primaryAmmoBtn:SetText("Primary: " .. game.GetAmmoName(primary))
		else
			primaryAmmoBtn:SetText("Primary: None")
		end
	end

	local secondaryAmmoBtn = vgui.Create("DButton", heldAmmoPanel)
	secondaryAmmoBtn:SetText("Secondary: ")
	secondaryAmmoBtn:Dock(FILL)
	secondaryAmmoBtn.DoClick = function()
		local wep = LocalPlayer():GetActiveWeapon()

		if not IsValid(wep) then return end

		local secondary = wep:GetSecondaryAmmoType()
		if secondary ~= -1 then
			panel.sortEntry:SetText(game.GetAmmoName(secondary))
			panel.sortEntry:OnChange()
		end
	end
	secondaryAmmoBtn.Think = function(self)
		local wep = LocalPlayer():GetActiveWeapon()
		local secondary = IsValid(wep) and wep:GetSecondaryAmmoType() or -1
		self:SetDisabled(secondary==-1)
		if secondary ~= -1 then
			secondaryAmmoBtn:SetText("Secondary: " .. game.GetAmmoName(secondary))
		else
			secondaryAmmoBtn:SetText("Secondary: None")
		end
	end

	panel:AddItem(primaryAmmoBtn)
	panel:AddItem(secondaryAmmoBtn)

	panel.PopulateRows(config['ammo'])
end

hook.Add("PopulateToolMenu", "UniversalAmmo_Ammo", function()
	spawnmenu.AddToolMenuOption("Utilities", "Universal_Ammo", "Ammo", "Ammo", "", "", function(panel)
		UniversalAmmo.Menu.Generate(panel)
	end)
end)

hook.Add("PopulateToolMenu", "UniversalAmmo_Admin", function()
	spawnmenu.AddToolMenuOption("Utilities", "Universal_Ammo", "Admin", "Admin", "", "", function(panel)
		panel:ClearControls()

		panel:ControlHelp("Make a file lock file in: garrysmod/data/universal_ammo/lock.txt to stop admins from editing settings!")
		panel:Help("The below button resets all the config for Universal ammo! (may require restart)")

		local clearDB = vgui.Create("DButton")
		clearDB:SetText("Reset to defaults")
		clearDB:Dock(FILL)
		clearDB.DoClick = function()
			net.Start("UniversalAmmo_ResetToDefaults")
			net.SendToServer()
		end

		panel:AddItem(clearDB)
	end)
end)
