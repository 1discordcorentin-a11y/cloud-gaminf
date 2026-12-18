-- oink.industries
-- lua source: addons/mutiny/lua/rdv_spawns/core/cl_main.lua
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

surface.CreateFont( "RDV_SPAWNS_LABEL", {
	font = "Bebas Neue",
	extended = false,
	size = ScrW() * 0.0135,
} )

local SPAWNS = {}
local R_SPAWNS = false

local color_black = Color(0, 0, 0)

local CACHED = {}

local playerModel = ClientsideModel("models/Humans/Group03m/male_09.mdl")
playerModel:SetNoDraw(true)
playerModel:SetMaterial("models/wireframe")

net.Receive("RDV.SPAWNS.MENU", function()
    if not LocalPlayer():IsAdmin() then return end

    SPAWNS = net.ReadTable() or {}

    local FRAME = vgui.Create("RDV_LIBRARY_FRAME")
    FRAME:SetTitle(RDV.SPAWNS.GetLanguage("spawnsLabel"))
    FRAME:SetSize(ScrW() * 0.4, ScrH() * 0.5)
    FRAME:Center()
    FRAME:MakePopup()

    local w, h = FRAME:GetSize()

    local SIDE = vgui.Create("RDV_LIBRARY_SIDEBAR", FRAME)

    local PANEL = vgui.Create("DPanel", FRAME)
    PANEL:Dock(FILL)
    PANEL.Paint = function() end

    PANEL.Think = function(self)
        SIDE:SelectPage(RDV.SPAWNS.GetLanguage("spawnsLabel"))
        self.Think = function() end
    end

    SIDE:AddPage(RDV.SPAWNS.GetLanguage("homeLabel"), RDV.SPAWNS.CFG.Icons.Home, function()
        if IsValid(PANEL) then
            PANEL:Clear()
        end

        local w, h = FRAME:GetSize()

        local LABEL = vgui.Create("RDV_LIBRARY_TextButton", PANEL)
        LABEL:DockMargin(0, h * 0.02, w * 0.02, 0)
        LABEL:SetSize(0, h * 0.1)
        LABEL:Dock(TOP)
        LABEL:SetText("")
        LABEL.DoClick = function() end
        LABEL.OnCursorEntered = function() end

        LABEL.PaintOver = function(self, w, h)
            draw.SimpleText(RDV.SPAWNS.GetLanguage("highlightSpawns"), "RDV_SPAWNS_LABEL", w * 0.05, h * 0.5, WHITE_C, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        local CHECK = vgui.Create("DCheckBox", LABEL)
        CHECK:DockMargin(w * 0.005, h * 0.03, w * 0.025, h * 0.03)
        CHECK:Dock(RIGHT)
        CHECK:SetChecked(R_SPAWNS)

        CHECK.OnChange = function(self, tog)
            R_SPAWNS = tog
        end
    end)

    SIDE:AddPage(RDV.SPAWNS.GetLanguage("spawnsLabel"), RDV.SPAWNS.CFG.Icons.Spawns, function()
        if IsValid(PANEL) then
            PANEL:Clear()
        end

        local LANG = RDV.SPAWNS.GetLanguage("noSpawns")

        local COUNT = 0

        local SCROLL = vgui.Create("RDV_LIBRARY_SCROLL", PANEL)
        SCROLL:Dock(FILL)
        SCROLL:DockMargin(0, 0, 0, h * 0.02)
        SCROLL.PaintOver = function(self, w, h)
            if COUNT <= 0 then
                draw.SimpleText(LANG, "RDV_SPAWNS_LABEL", w * 0.5, h * 0.4, COL_1, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end

        SCROLL.Think = function(self)
            local function Reset()
                SCROLL:Clear()

                COUNT = 0

                local w, h = FRAME:GetSize()
                local CATS = {}

                for a, b in pairs(SPAWNS) do
                    for k, v in ipairs(b) do

                        COUNT = COUNT + 1

                        if not CATS[a] then
                            local CATEGORY_F = SCROLL:Add("RDV_LIBRARY_CollapsibleCategory")
                            CATEGORY_F:Dock(TOP)

                            if CACHED[a] then
                                CATEGORY_F:SetLabel(a.." ("..RDV.SPAWNS.GetLanguage("teamLabel")..")")
                            else
                                CATEGORY_F:SetLabel(a.." ("..RDV.SPAWNS.GetLanguage("categoryLabel")..")")
                            end

                            CATEGORY_F:DockMargin(0, h * 0.02, w * 0.02, h * 0.02)
                            CATS[a] = CATEGORY_F
                        end

                        local CAT = CATS[a]

                        local LABEL = CAT:Add("RDV_LIBRARY_TextButton")
                        LABEL:SetText("")
                        LABEL:SetHeight(h * 0.1)
                        LABEL:Dock(TOP)
                        LABEL:DockMargin(0, 0, w * 0.02, h * 0.02)
                        LABEL:SetMouseInputEnabled(true)
                        LABEL:SetDisabled(true)

                        LABEL.PaintOver = function(self, w, h)
                            local COL = (CACHED[a] and CACHED[a].Color or color_white)

                            draw.SimpleText(a .. " - " .. k, "RDV_SPAWNS_LABEL", w * 0.05, h * 0.5, COL, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                        end

                        local OPTIONS = vgui.Create("RDV_LIBRARY_TextButton", LABEL)
                        OPTIONS:SetText(RDV.LIBRARY.GetLang(nil, "TRANSPORT_editLabel"))
                        OPTIONS:SetSize(w * 0.1, h)
                        OPTIONS:Dock(RIGHT)
                        OPTIONS:DockMargin( 0, h * 0.02, w * 0.02, h * 0.02)

                        OPTIONS.DoClick = function(self)
                            local MenuButtonOptions = DermaMenu()

                            MenuButtonOptions:AddOption(RDV.SPAWNS.GetLanguage("deleteLabel"), function()
                                net.Start("RDV.SPAWNS.ACTION")
                                    net.WriteString(a)
                                    net.WriteUInt(k, 16)
                                    net.WriteUInt(1, 5)
                                net.SendToServer()

                                table.remove(SPAWNS[a], k)

                                Reset()
                            end)

                            MenuButtonOptions:AddOption(RDV.SPAWNS.GetLanguage("gotoLabel"), function()
                                net.Start("RDV.SPAWNS.ACTION")
                                    net.WriteString(a)
                                    net.WriteUInt(k, 16)
                                    net.WriteUInt(2, 5)
                                net.SendToServer()
                            end)

                            MenuButtonOptions:Open()
                        end
                    end
                end
            end

            Reset()

            self.Think = nil
        end
    end)
end)

hook.Add("PreDrawTranslucentRenderables", "RDV.SPAWNS.PreDrawTranslucentRenderables", function()
    if !R_SPAWNS then return end

    CAMI.PlayerHasAccess(LocalPlayer(), "[RDV Spawns] - Admin", function(ACCESS)
        if !ACCESS then return end

        local DIST = RDV.SPAWNS.CFG.Distance * RDV.SPAWNS.CFG.Distance

        for a, b in pairs(SPAWNS) do
            for k, v in ipairs(b) do
                if VecDistToSqr(EntGetPos(LocalPlayer()), v) > DIST then
                    continue
                end

                local ang = EyeAngles() - Angle(0,90,0)
                ang.p = 0
                ang.r = 90

                local PPOS = EntGetPos(LocalPlayer())

                playerModel:SetPos(v)
                playerModel:SetupBones()
                playerModel:DrawModel()

                cam.Start3D2D(v + Vector(0, 0, 80), ang, 0.1)
                    draw.SimpleTextOutlined(a .. " | " .. k, "RD_FONTS_CORE_OVERHEAD", 0, 0, Color(255, 255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)
                cam.End3D2D()
            end
        end
    end )
end)

hook.Add("InitPostEntity", "RDV.SPAWNS.InitPostEntity", function()
    for k, v in ipairs(team.GetAllTeams()) do
        CACHED[v.Name] = v
    end
end)
