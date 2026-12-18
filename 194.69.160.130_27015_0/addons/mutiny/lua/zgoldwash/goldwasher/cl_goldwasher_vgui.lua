-- oink.industries
-- lua source: addons/mutiny/lua/zgoldwash/goldwasher/cl_goldwasher_vgui.lua
if SERVER then return end
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zgw = zgw or {}
zgw.vgui = zgw.vgui or {}
zgw.vgui.Goldwasher = zgw.vgui.Goldwasher or {}

local zgw_Goldwasher_Interface = {}
local zgw_Goldwasher_Actions = {}

local GoldwasherEntity

net.Receive("zgw_Goldwasher_Open", function(len)
	GoldwasherEntity = net.ReadEntity()
	LocalPlayer().zgw_GoldwasherUpgrades = {}
	for i = 1, 4 do
		LocalPlayer().zgw_GoldwasherUpgrades[i] = net.ReadBool()
	end
	if IsValid(GoldwasherEntity) then
		zgw_Goldwasher_Actions.OpenUI()
	end
end)

function zgw_Goldwasher_Interface:Init()
	self:SetSize(ScrW(), ScrH())
	self:MakePopup()
	self:Center()
	local main_pnl = vgui.Create("Panel", self)
	main_pnl:SetSize(1135 * zclib.wM, 500 * zclib.hM)
	main_pnl:Center()
	main_pnl.Paint = function(s, w, h) end
	local TitlePanel = vgui.Create("Panel", main_pnl)
	TitlePanel:SetSize(main_pnl:GetWide() - 100 * zclib.wM, 50 * zclib.hM)

	TitlePanel.Paint = function(s, w, h)
		draw.RoundedBox(0, 0, 0, w, h, zgw.default_colors["blue01"])
		draw.SimpleText(zgw.config.Language["Upgrades"], zclib.GetFont("zclib_font_big"), 20 * zclib.wM, h / 2, zgw.default_colors["white01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	zgw.vgui.Goldwasher.Title = TitlePanel
	main_pnl:DockPadding(0 * zclib.wM, 45 * zclib.hM, 0 * zclib.wM, 0 * zclib.hM)

	zgw.vgui.Goldwasher.CloseButton = zgw.vgui.CreateButton(1085, 0, 50, 50, main_pnl, {
		Text01 = "X",
		state = true,
		color = zgw.default_colors["blue01"],
		txt_color = zgw.default_colors["white01"]
	}, function()
		zgw_Goldwasher_Actions.CloseUI()
	end)

	zgw_Goldwasher_Actions.CreateMainUI(main_pnl)
end

function zgw_Goldwasher_Interface:Paint(w, h)
	zclib.util.DrawBlur(self, 3, 6)
	draw.RoundedBox(0, 0, 0, w, h, zgw.default_colors["black02"])
end

function zgw_Goldwasher_Actions.OpenUI()
	if IsValid(zgw_Interface_panel) then
		zgw_Interface_panel:Remove()
	end

	zgw_Interface_panel = vgui.Create("zgw_vgui_GoldwasherInterface")
end

function zgw_Goldwasher_Actions.CloseUI()
	if IsValid(zgw_Interface_panel) then
		zgw_Interface_panel:Remove()
	end
end

function zgw_Goldwasher_Actions.CreateMainUI(parent)
	for k, v in ipairs(zgw.config.GoldWasher.Upgrades) do
		local pnl = zgw.vgui.Elements.Upgrade(parent, k, function()
			zgw_Goldwasher_Actions.BuyUpgrade(k)
			zgw_Goldwasher_Actions.CloseUI()
		end)

		pnl:Dock(LEFT)
		pnl:DockMargin(0 * zclib.wM, 20 * zclib.hM, 33 * zclib.wM, 20 * zclib.hM)
	end
end

function zgw_Goldwasher_Actions.BuyUpgrade(id)
	if not IsValid(GoldwasherEntity) then return end
	net.Start("zgw_Goldwasher_BuyUpgrade")
	net.WriteEntity(GoldwasherEntity)
	net.WriteInt(id, 8)
	net.SendToServer()
end

vgui.Register("zgw_vgui_GoldwasherInterface", zgw_Goldwasher_Interface, "DPanel")

