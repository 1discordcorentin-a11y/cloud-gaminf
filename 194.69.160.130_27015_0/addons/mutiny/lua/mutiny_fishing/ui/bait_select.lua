-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/ui/bait_select.lua
local PlyMeta = FindMetaTable("Player")
local PlyGetActiveWeapon = PlyMeta.GetActiveWeapon

local C = FISHING.Colors
local S = FISHING.Scale
local jf = FISHING.Font

local baitMenuOpen = false

concommand.Add("fishing_bait_menu", function()
	if baitMenuOpen then return end

	if FISHING.FightOpen then
		notification.AddLegacy("You can't change bait while fishing!", NOTIFY_ERROR, 4)
		return
	end

	local wep = PlyGetActiveWeapon(LocalPlayer())
	if IsValid(wep) and wep:GetClass() == "weapon_fishing_rod" and wep.GetFishing and wep:GetFishing() then
		notification.AddLegacy("You can't change bait while fishing!", NOTIFY_ERROR, 4)
		return
	end

	local stats = FISHING.GetPlayerStats()
	if not stats.bait then return end

	local ownedBaits = {}
	for id, bait in pairs(FISHING.Baits) do
		if stats.bait[id] and stats.bait[id] > 0 then
			table.insert(ownedBaits, {id = id, bait = bait})
		end
	end

	if #ownedBaits == 0 then
		notification.AddLegacy("You don't have any bait! Visit the fishing shop.", NOTIFY_ERROR, 4)
		return
	end

	table.sort(ownedBaits, function(a, b) return a.bait.levelRequired > b.bait.levelRequired end)

	baitMenuOpen = true

	local rowH = S(60)
	local rowGap = S(6)

	local frame = vgui.Create("XeninUI.Frame")
	frame:SetSize(S(500), math.Clamp(S(84) + #ownedBaits * (rowH + rowGap), S(220), S(620)))
	frame:Center()
	frame:SetTitle("Select Active Bait")
	frame:MakePopup()
	frame:SetAlpha(0)
	frame:AlphaTo(255, 0.15, 0)
	frame.OnRemove = function() baitMenuOpen = false end

	local body = frame:Add("Panel")
	body:Dock(FILL)
	body:DockPadding(S(14), S(12), S(14), S(14))

	local scroll = body:Add("XeninUI.ScrollPanel")
	scroll:Dock(FILL)

	for _, data in ipairs(ownedBaits) do
		local id = data.id
		local bait = data.bait
		local selected = stats.selectedBait == id
		local owned = stats.bait[id]
		local col = FISHING.BaitTierColor(bait.levelRequired)

		local row = FISHING.Row(scroll, rowH, {
			gap = rowGap,
			selectedFn = function() return selected end,
			onClick = function()
				if not selected then
					stats.selectedBait = id
					net.Start("Fishing:SelectBait")
						net.WriteString(id)
					net.SendToServer()
				end
				frame:AlphaTo(0, 0.1, 0, function() if IsValid(frame) then frame:Remove() end end)
			end
		})

		local modelSize = S(44)
		local model = row:Add("DModelPanel")
		model:SetSize(modelSize, modelSize)
		model:SetPos(S(14), (rowH - modelSize) / 2)
		FISHING.SetupModelPanel(model, FISHING.BaitModels and FISHING.BaitModels[id] or "models/props_junk/PopCan01a.mdl", {fov = 30, rotSpeed = 30})

		local textX = S(14) + modelSize + S(14)

		row.PaintContent = function(s, w, h, P)
			local statX = w - S(150)
			local pillW = selected and S(74) or 0
			local nameMax = statX - textX - pillW - S(16)

			draw.SimpleText(FISHING.FitText(bait.name, jf(20), nameMax), jf(20), textX, P + h / 2 - S(2), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
			FISHING.Num(string.Comma(owned) .. " left", jf(14), textX, P + h / 2 + S(2), owned <= 5 and C.Red or C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

			FISHING.Kicker(statX, P + S(12), "Rare")
			FISHING.Num("+" .. math.floor(bait.rarityBonus * 100) .. "%", jf(16), statX, P + S(30), bait.rarityBonus > 0 and col or C.Faint)

			FISHING.Kicker(statX + S(74), P + S(12), "Speed")
			FISHING.Num("+" .. math.floor(bait.speedBonus * 100) .. "%", jf(16), statX + S(74), P + S(30), bait.speedBonus > 0 and col or C.Faint)

			if selected then
				FISHING.PillRight(statX - S(16), P + h / 2 - S(10), "ACTIVE", C.Green, true, S(20))
			end
		end
	end
end)

