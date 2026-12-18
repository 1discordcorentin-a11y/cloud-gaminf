-- oink.industries
-- lua source: addons/mutiny/lua/zgoldwash/util/cl_vgui.lua
if SERVER then return end
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zgw = zgw or {}
zgw.vgui = zgw.vgui or {}
zgw.vgui.Elements = zgw.vgui.Elements or {}

function zgw.vgui.CreateButton(_x,_y,_w,_h,parent,data,action)

	local button_pnl = vgui.Create("DButton", parent)
	button_pnl:SetPos(_x * zclib.wM, _y * zclib.hM)
	button_pnl:SetSize(_w * zclib.wM, _h * zclib.hM)
	button_pnl:SetAutoDelete(true)
	button_pnl:SetText("")

	button_pnl.Text01 = data.Text01
	button_pnl.color = data.color
	button_pnl.txt_color = data.txt_color
	button_pnl.locked = data.locked

	button_pnl.Paint = function(s, w, h)
		draw.RoundedBox(0, 0, 0, w, h, s.color)

		if (s.locked == false or s.locked == nil) and s:IsHovered() then
			draw.RoundedBox(0, 0, 0, w, h, zgw.default_colors["white02"])
		end

		if s.Text01 then
			draw.SimpleText(s.Text01, zclib.GetFont("zclib_font_big"), w / 2, h / 2, s.txt_color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	button_pnl.DoClick = function(s)
		if s.locked == true then return end
		surface.PlaySound("UI/buttonclick.wav")
		pcall(action,button_pnl)
	end
	return button_pnl
end

function zgw.vgui.Elements.Upgrade(parent,id,action)

	local dat = zgw.config.GoldWasher.Upgrades[id]

	local img
	if id == 1 then
		img = "upgrade_extension"
	elseif id == 2 then
		img = "upgrade_speed"
	elseif id == 3 then
		img = "upgrade_inv"
	else
		img = "upgrade_armor"
	end

	local main_pnl = vgui.Create("Panel", parent)
	main_pnl:SetSize(260 * zclib.wM, 450 * zclib.hM)
	main_pnl.Paint = function(s, w, h)
	end

	local IsRestricted = false
	if table.Count(dat.ranks) > 0 or table.Count(dat.jobs) > 0 then
		IsRestricted = true
	end

	local img_pnl = vgui.Create("Panel", main_pnl)
	img_pnl:SetPos(0 * zclib.wM, 0 * zclib.hM)
	img_pnl:SetSize(260 * zclib.wM, 365 * zclib.hM)
	img_pnl:Dock(TOP)
	img_pnl:DockMargin(0 * zclib.wM, 0 * zclib.hM,0 * zclib.wM, 0 * zclib.hM)
	img_pnl.Paint = function(s, w, h)
		surface.SetDrawColor(zgw.default_colors["white01"])
		surface.SetMaterial(zgw.default_materials[img])
		surface.DrawTexturedRect(0, 0, w, h)

		if IsRestricted then
			surface.SetDrawColor(zgw.default_colors["white01"])
			surface.SetMaterial(zgw.default_materials["restricted"])
			surface.DrawTexturedRect(w - 48.7 * zclib.wM, 14 * zclib.hM, 50 * zclib.wM, 50 * zclib.hM)
		end
	end

	local title_pnl = vgui.Create("DLabel", img_pnl)
	title_pnl:SetSize(main_pnl:GetWide(), 45 * zclib.hM)
	title_pnl:Dock(TOP)
	title_pnl:DockMargin(15 * zclib.wM, 240 * zclib.hM,0 * zclib.wM, 0 * zclib.hM)
	title_pnl:SetText(dat.name)
	title_pnl:SetTextColor(zgw.default_colors["white01"])
	title_pnl:SetFont(zclib.GetFont("zclib_font_big"))
	title_pnl:SetContentAlignment(5)
	title_pnl.Paint = function(s, w, h)
	end

	local desc_pnl = vgui.Create("DLabel", img_pnl)
	desc_pnl:Dock(FILL)
	desc_pnl:DockMargin(35 * zclib.wM, 0 * zclib.hM,20 * zclib.wM, 15 * zclib.hM)
	desc_pnl:SetText(dat.desc)
	desc_pnl:SetTextColor(zgw.default_colors["white01"])
	desc_pnl:SetFont(zclib.GetFont("zclib_font_mediumsmall_thin"))
	desc_pnl:SetContentAlignment(7)
	desc_pnl:SetWrap(true)
	desc_pnl.Paint = function(s, w, h)
	end

	local txt = zgw.config.Language["BUY"]
	local col = zgw.default_colors["blue01"]
	local txt_color = zgw.default_colors["green01"]
	local owned = false
	if LocalPlayer().zgw_GoldwasherUpgrades and LocalPlayer().zgw_GoldwasherUpgrades[id] then
		txt = zgw.config.Language["OWNED"]
		txt_color = zgw.default_colors["white01"]
		owned = true
	end

	local btn = zgw.vgui.CreateButton(0, 0, main_pnl:GetWide() - 20 * zclib.wM, 60 * zclib.hM, main_pnl, {
		Text01 = txt,
		state = true,
		color = col,
		txt_color = txt_color,
		locked = owned,
	}, function()
		pcall(action)
	end)
	btn:Dock(FILL)
	btn:DockMargin(15 * zclib.wM, 0 * zclib.hM,0 * zclib.wM, 0 * zclib.hM)

	if owned == false then
		btn.Price = zclib.Money.Display(dat.price)
		btn.Paint = function(s, w, h)
			draw.RoundedBox(0, 0, 0, w, h, zgw.default_colors["blue01"])

			if s:IsHovered() then
				draw.SimpleText(zgw.config.Language["BUY"], zclib.GetFont("zclib_font_medium"), w / 2, h / 2, zgw.default_colors["white01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				draw.RoundedBox(0, 0, 0, w, h, zgw.default_colors["white02"])
			else
				draw.SimpleText(s.Price, zclib.GetFont("zclib_font_medium"), w / 2, h / 2, zgw.default_colors["green01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end
	end

	return main_pnl
end

