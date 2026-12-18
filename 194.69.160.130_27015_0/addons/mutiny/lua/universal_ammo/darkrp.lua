-- oink.industries
-- lua source: addons/mutiny/lua/universal_ammo/darkrp.lua

if SERVER then
	function UniversalAmmo.loadServerDarkRPStuff()
		util.AddNetworkString("UniversalAmmo_MarkEntAsUniversalAmmo")

		local universalAmmoTypes = UniversalAmmo.UniversalAmmoClasses()

		local function makeEntUniversalAmmo(ent)
			if ent.ammoType == "universal_ammo" then
				UniversalAmmo.Primary.Initialize(ent)
				ent.Use = UniversalAmmo.Primary.Use

			elseif ent.ammoType == "universal_ammo_secondary" then
				UniversalAmmo.Secondary.Initialize(ent)
				ent.Use = UniversalAmmo.Secondary.Use

			elseif ent.ammoType == "universal_ammo_infinite" then
				UniversalAmmo.Infinite.Initialize(ent)
				ent.Use = UniversalAmmo.Infinite.Use
				ent.StartTouch = function() end
			end

			net.Start("UniversalAmmo_MarkEntAsUniversalAmmo")
				net.WriteEntity(ent)
			net.Send(player.GetAll())
		end

		hook.Add("playerBoughtAmmo", "UniversalAmmo", function(ply, found, ammo, cost)
			if IsValid(ammo) and universalAmmoTypes[ammo.ammoType] then
				makeEntUniversalAmmo(ammo)
			end
		end)

		MutinyNet.Receive("UniversalAmmo_SetDarkRPAmmo", {MutinyNet.Field.String(64), MutinyNet.Field.JSON(4096)}, function(ply, ammoClass, tbl)
			if not UniversalAmmo.IsConfigLocked() then
				local uniAmmos = universalAmmoTypes

				local printName = tbl.printName
				local price = tonumber(tbl.price)
				if not isstring(printName) or not price or price ~= price or price == math.huge or price == -math.huge then return end
				price = math.abs(price)
				local enabled = tbl.enabled

				if uniAmmos[ammoClass] then
					UniversalAmmo.UpdateConfigRow(
						'darkrp',
						ammoClass,
						{
							['printName'] = printName,
							['price'] = price,
							['enabled'] = enabled
						}
					)

					ply:ChatPrint(MutinyChat.Format("Ammo", "Updated " .. ammoClass .. " in buy menu with name = "
						.. printName .. " and price = " .. tostring(price)
						.. " and is " .. (enabled and "enabled" or "disabled") .. " for buying"))
				end
			end
		end, {rate = 5, burst = 20, auth = function(ply) return UniversalAmmo.CanEditConfig(ply) end})
	end
end

if CLIENT or SERVER then
	hook.Add("loadCustomDarkRPItems", "UniversalAmmo", function()

		if SERVER then UniversalAmmo.loadServerDarkRPStuff() end

		timer.Create("UniversalAmmo_LoadDarkRP", 1, 30, function()
			local config = UniversalAmmo.Config()

			if config['darkrp'] and table.Count(config['darkrp']) > 0 then
				for className, ammoData in pairs(config['darkrp']) do
					if tobool(ammoData.enabled) then
						DarkRP.createAmmoType(className, {
						    name = ammoData.printName,
						    model = "models/Items/BoxMRounds.mdl",
						    price = tonumber(ammoData.price),
						    amountGiven = 1
						})
						print("Universal Ammo DarkRP: Creating " .. className .. " ammo")
					end
				end
				timer.Remove("UniversalAmmo_LoadDarkRP")
			end
		end)

		hook.Add("PopulateToolMenu", "UniversalAmmo_DarkRP", function()
			spawnmenu.AddToolMenuOption("Utilities", "Universal_Ammo", "DarkRP", "DarkRP", "", "", function(panel)
				panel:ClearControls()
				panel:ControlHelp("These settings require a server restart to take effect!")

				panel:Help("So these settings are also not synced between clients until a restart has taken place.")

				local function updateDarkRPAmmo(className, printName, price, enabled)
					UniversalAmmo.UpdateServerConfig(
						'darkrp',
						className,
						{
							['printName'] = printName,
							['price'] = price,
							['enabled'] = enabled
						}
					)
				end

				for _, className in SortedPairs(UniversalAmmo.UniversalAmmoClasses()) do
					local config = (UniversalAmmo.Config()['darkrp'] or {})[className]

					if not config then continue end

					local checkbox = panel:CheckBox("Add " .. className .. " to the buy menu.")
					checkbox.OnChange = function(self, bVal)
						local config = UniversalAmmo.Config()['darkrp'][className]
						updateDarkRPAmmo(className, config.printName, config.price, bVal)
					end
					checkbox:SetChecked(config.enabled)

					local printName = panel:TextEntry("Print Name: ")
					printName:SetText(config.printName)
					printName.OnEnter = function(self)
						local config = UniversalAmmo.Config()['darkrp'][className]
						updateDarkRPAmmo(className, self:GetValue(), config.price, config.enabled)
					end
					printName.OnLoseFocus = function( self )
						local current = (UniversalAmmo.Config()['darkrp'] or {})[className]

						if current and tostring(self:GetValue()) ~= tostring(current.printName) then
							updateDarkRPAmmo(className, self:GetValue(), current.price, current.enabled)
						end
					end

					local price = panel:TextEntry("Price: ")
					price:SetNumeric(true)
					price:SetText(tonumber(config.price))
					price.OnEnter = function(self)
						local config = UniversalAmmo.Config()['darkrp'][className]
						updateDarkRPAmmo(className, config.printName, self:GetValue(), config.enabled)
					end
					price.OnLoseFocus = function( self )
						local current = (UniversalAmmo.Config()['darkrp'] or {})[className]

						if current and tostring(self:GetValue()) ~= tostring(current.price) then
							updateDarkRPAmmo(className, current.printName, self:GetValue(), current.enabled)
						end
					end
				end
			end)
		end)
	end)
end
