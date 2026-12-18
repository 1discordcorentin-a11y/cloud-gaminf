-- oink.industries
-- lua source: addons/mutiny/lua/entities/elite_gun_shelf/cl_init.lua
include("shared.lua")

surface.CreateFont("EliteShelves3D2DHeader", {font = "Roboto", size = 96})
surface.CreateFont("EliteShelves3D2DTitle", {font = "Roboto", size = 48})
surface.CreateFont("EliteShelves3D2DSubtitle", {font = "Consolas", size = 72})
surface.CreateFont("EliteShelves3D2DPurchase", {font = "Roboto", size = 36})
surface.CreateFont("EliteShelves3D2DRarity", {font = "Roboto", size = 42})

function ENT:Draw()
	self:DrawModel()
end

function ENT:GetDrawPos()
	local pos = self:LocalToWorld(Vector(13.5, -38.4, 47.7))
	local ang = self:GetAngles()
	ang:RotateAroundAxis(ang:Right(), -90)
	ang:RotateAroundAxis(ang:Up(), 90)

	return pos, ang
end

local maxDist = math.pow(EliteShelves.Config.ViewDistance, 2)
function ENT:DrawTranslucent()

	local distance = LocalPlayer():GetPos():DistToSqr(self:GetPos())
	if(distance > maxDist) then return end
	surface.SetAlphaMultiplier(1 - distance / maxDist)

	local pos, ang = self:GetDrawPos()
	local w = 1280
	local h = 1591

	cam.Start3D2D(pos - ang:Up() * 25, ang, 0.06)
		for k, anchor in ipairs(self.Anchors) do
			self:DrawGlow(anchor.ui.x*w, anchor.ui.y*h, anchor.ui.w*w, anchor.ui.h*h, k, anchor)
		end
	cam.End3D2D()

	cam.Start3D2D(pos, ang, 0.06)
		local margin = 40

		local hasHit = false
		for k, anchor in ipairs(self.Anchors) do
			hasHit = self:Draw3D2D(anchor.ui.x*w + margin, anchor.ui.y*h + margin, anchor.ui.w*w - margin*2, anchor.ui.h*h - margin*2, k, anchor, hasHit)
		end
	cam.End3D2D()

	surface.SetAlphaMultiplier(1)
end

local cols = {Color(255, 0, 0, 50), Color(0, 255, 0, 50), Color(0, 0, 255, 50)}

function ENT:Draw3D2D(x, y, w, h, k, anchor, selected)
	local open = self:GetOpen()

	local wep = self:GetWeapons()[k]
	if(!wep) then
		if(self:CanUse(LocalPlayer())) then
			local key = input.LookupBinding("+use"):upper()
			draw.SimpleTextOutlined(EliteShelves.Lang(!open && "open_prompt" || "add_weapon_prompt", key), "EliteShelves3D2DPurchase", x+w/2, y+h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, color_black)
		end

		return
	end

	if(!open) then return end

	local hit = self:IsHovering(LocalPlayer(), anchor) && !selected && !self:CanUse(LocalPlayer())
	anchor.smooth = Lerp(FrameTime()*16, anchor.smooth || 0, hit && 1 || 0)
	local col = TDLibUtil.LerpColor(anchor.smooth, color_white, Color(46, 204, 113, 255))

	local ship = self:FindWeapon(wep.class)

	if wep.rarity then
		local info = EliteShelves.Variants.RarityByName[wep.rarity]
		local rarityCol = info and info.color or col
		draw.SimpleTextOutlined(wep.rarity, "EliteShelves3D2DRarity", x+w/2, y+h/2-60, rarityCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, color_black)
	end

	draw.SimpleTextOutlined(ship.name, "EliteShelves3D2DTitle", x+w/2, y+h/2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 2, color_black)
	draw.SimpleTextOutlined(DarkRP.formatMoney(wep.price), "EliteShelves3D2DSubtitle", x+w/2, y+h/2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 2, color_black)
	draw.SimpleTextOutlined(EliteShelves.Lang("purchase_weapon_prompt", input.LookupBinding("+use"):upper()), "EliteShelves3D2DPurchase", x+w/2, y+h/2+100, ColorAlpha(col, anchor.smooth*255), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 2, ColorAlpha(color_black, anchor.smooth*255))

	return hit
end

local glowMat = Material("particle/Particle_Glow_04_Additive")
local glowAlpha = 80
function ENT:DrawGlow(x, y, w, h, k, anchor)
	if(!EliteShelves.Config.EnableBackglow || !self:GetWeapons()[k]) then return end

	local wep = self:GetWeapons()[k]
	local glowCol
	if wep.rarity then
		local info = EliteShelves.Variants.RarityByName[wep.rarity]
		glowCol = info && info.color || EliteShelves.Config.BackglowColor
	elseif EliteShelves.Config.BackglowRainbow then
		glowCol = HSVToColor((k*10 + CurTime()*40)%360, 1, 1)
	else
		glowCol = EliteShelves.Config.BackglowColor
	end

	surface.SetDrawColor(ColorAlpha(glowCol, glowAlpha))
	surface.SetMaterial(glowMat)

	local size = math.min(w, h)*1.5

	if(EliteShelves.Config.WideBackglow) then
		surface.DrawTexturedRect(x, y, w, h)
	else
		surface.DrawTexturedRectRotated(x+w/2, y+h/2, size, size, CurTime()*100%360)
	end
end

function ENT:OpenUI()
	self.UI = vgui.Create("EliteShelvesUI")
	self.UI:SetShelf(self)
end

local muzzleNames = {"1", "muzzle", "muzzle_flash", "muzzle_end"}
function ENT:GetMuzzle(ent)
	if(!IsValid(ent)) then return end

	for _, name in ipairs(muzzleNames) do
		local angPos = ent:GetAttachment(ent:LookupAttachment(name))
		if(angPos) then
			return angPos
		end
	end
end

function ENT:CalcModelAngle(mdl, wep)
	local mdlPath = mdl:GetModel()

	EliteShelves.ModelAngleCache = EliteShelves.ModelAngleCache || {}
	if(EliteShelves.ModelAngleCache[mdlPath]) then return EliteShelves.ModelAngleCache[mdlPath] end

	local tbl = weapons.GetStored(wep.entity)
	if(tbl) then
		local obj = self:GetMuzzle(mdl)
		if(obj) then
			local muzzle = mdl:WorldToLocal(obj.Pos)

			local minDist
			local angY = 1

			local ref = self:LocalToWorld(Vector(0, 50, 0))

			for i = 1, 360 do
				local ang = Angle(0, i, 0)

				local w = LocalToWorld(muzzle, Angle(), mdl:GetPos(), ang)
				local dist = ref:DistToSqr(w)

				if(!minDist || dist < minDist) then
					minDist = dist
					angY = i
				end
			end

			local ang = Angle(0, angY, 0)
			EliteShelves.ModelAngleCache[mdlPath] = ang
			return ang
		end
	end
end

local swayDistSqr = 2250000
local swayPos = Vector(0, 0, 0)
function ENT:Think()
	self.WeaponModels = self.WeaponModels || {}

	local now = CurTime()
	local lp = LocalPlayer()
	local animate = IsValid(lp) && lp:GetPos():DistToSqr(self:GetPos()) < swayDistSqr
	if(!animate && (self.NextFarSway || 0) <= now) then
		self.NextFarSway = now + 0.25
		animate = true
	end
	local sway = EliteShelves.Config.SwayAmount

	for k, wep in pairs(self:GetWeapons()) do
		local existing = self.WeaponModels[k]

		if(existing) then
			if(existing.WeaponClass != wep.class) then
				existing:Remove()
			else

				if(animate) then
					local cent = existing.CenterOffset
					if(!cent) then
						local mins, maxs = existing:GetRenderBounds()
						cent = (mins+maxs)/-2
						existing.CenterOffset = cent
					end
					existing:SetRenderOrigin(existing:LocalToWorld(cent))

					local wave = (math.cos(k * 150 + now * 2) + 1) / 2
					local sp = existing.StartPos
					swayPos.x = sp.x
					swayPos.y = sp.y
					swayPos.z = sp.z - sway + wave * sway * 2
					existing:SetLocalPos(swayPos)
				end

				continue
			end
		end

		local ship = self:FindWeapon(wep.class)

		if not ship or not ship.model then continue end

		local offset = EliteShelves.Config.DumbWeaponOffsets[wep.class]

		local mdl = ClientsideModel(ship.model)
		if (not mdl or not mdl:IsValid()) then continue end
		mdl.WeaponClass = wep.class
		mdl:SetPos(self:LocalToWorld(self.Anchors[k].pos) + (offset && offset.pos || Vector()))
		mdl:SetAngles((self:CalcModelAngle(mdl, ship) || self:GetAngles()) + (offset && offset.ang || Angle()))
		mdl:SetParent(self)
		mdl.StartPos = mdl:GetLocalPos()
		mdl:Spawn()

		self.WeaponModels[k] = mdl
	end
end

function ENT:OnRemove()
	for k, mdl in pairs(self.WeaponModels || {}) do
		if(IsValid(mdl)) then mdl:Remove() end
	end
end

EliteShelves.Net.OpenMenu
	:Callback(function(shelf)
		if(IsValid(shelf)) then shelf:OpenUI() end
	end)

EliteShelves.Net.NetworkShelfOwners
	:Callback(function(shelf, owners)
		if(IsValid(shelf)) then
			shelf.Owners = owners
			if(IsValid(shelf.UI) && IsValid(shelf.UI.OwnersTab)) then
				shelf.UI.OwnersTab:DoClick()
				EliteShelves.Notify(EliteShelves.Lang("shelf_owners_updated"))
			end
		end
	end)

EliteShelves.Net.NetworkShelfWeapons
	:Callback(function(shelf, weps)
		if(IsValid(shelf)) then

			local existing = shelf:GetWeapons()
			for k, _ in ipairs(shelf.Anchors) do
				if(existing[k] && !weps[k] && IsValid(shelf.WeaponModels[k])) then
					shelf.WeaponModels[k]:Remove()
				end
			end

			shelf.Weapons = weps

			if(IsValid(shelf.UI) && IsValid(shelf.UI.ItemsTab)) then
				shelf.UI.ItemsTab:DoClick()
				EliteShelves.Notify(EliteShelves.Lang("shelf_weapons_updated"))
			end
		end
	end)

EliteShelves.Net.NetworkShelfTransactions
	:Callback(function(shelf, transactions)
		if(IsValid(shelf)) then
			shelf.Transactions = transactions
		end
	end)

hook.Add("InitPostEntity", "EliteShelves", function()
	EliteShelves.Net.RequestShelfData
		:Send({})
end)

EliteShelves.Net.RequestShelfData
	:Callback(function(data)
		for _, tbl in ipairs(data) do
			if(IsValid(tbl.ent)) then
				tbl.ent.Owners = tbl.owners
				tbl.ent.Weapons = tbl.weps
				tbl.ent.Transactions = tbl.transactions
				tbl.ent.Variants = tbl.variants or {}
			end
		end
	end)
