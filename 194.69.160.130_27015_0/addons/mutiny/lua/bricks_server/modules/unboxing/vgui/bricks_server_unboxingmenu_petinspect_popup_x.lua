-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_petinspect_popup_x.lua
local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

local buffColors = {
    run   = Color(6, 204, 46),
    jump  = Color(0, 200, 255),
    regen = Color(255, 120, 200),
    fall  = Color(255, 225, 60),
    swim  = Color(40, 170, 235),
    sneak = Color(150, 110, 220),
}

local backCol = Color(90, 90, 90)
local panelCol = Color(49, 49, 49, 240)

local function GetProgress(key)
    return (playerPetGrowthData or {})[key] or 0
end

local function GetPerk(key)
    local info = PetGrowth.GetInfoFromKey(key)
    local perks = MUTINY_HALLOWEEN_PET_PERKS and MUTINY_HALLOWEEN_PET_PERKS.Definitions
    return info and perks and perks[info.species]
end

local function WrapText(text, font, width)
    surface.SetFont(font)
    local lines, line = {}, ""
    for word in string.gmatch(text, "%S+") do
        local test = line == "" and word or line .. " " .. word
        if line ~= "" and surface.GetTextSize(test) > width then
            lines[#lines + 1] = line
            line = word
        else
            line = test
        end
    end
    if line ~= "" then lines[#lines + 1] = line end
    return lines
end

function PANEL:Init()
    self.name = "NIL"
    self.rarity = "NIL"
    self.config = {}
end

function PANEL:CreatePopout()
    self.panelWide, self.panelTall = self:GetWide(), self:GetTall()
    self.popoutWide, self.popoutTall = self.panelWide * 0.4, self.panelTall * 0.9

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel(self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall)
    self.popoutPanel.Paint = function(self2, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end
    self.popoutPanel.OnRemove = function()
        self:Remove()
    end

    self.mainPanel = TDLib("XeninUI.Panel", self.popoutPanel)
    self.mainPanel:Stick(FILL)

    self.closeButton = vgui.Create("DButton", self.mainPanel)
    self.closeButton:Dock(BOTTOM)
    self.closeButton:SetTall(Scale(40))
    self.closeButton:SetText("")
    self.closeButton:DockMargin(Scale(25), 0, Scale(25), Scale(25))
    self.closeButton.changeAlpha = 0
    self.closeButton.Paint = BRICKS_SERVER.UNBOXING.Func.PaintCloseButton
    self.closeButton.DoClick = self.popoutPanel.ClosePopout

    self.rarityBack = TDLib("bricks_server_raritybox", self.mainPanel)
    self.rarityBack:Stick(FILL)
    self.rarityBack:DockMargin(Scale(25), Scale(25), Scale(25), Scale(25))
    self.rarityBack:SetRarityName(self.rarity or "")
    self.rarityBack:SetCornerRadius(4)

    self.panelInfo = TDLib("XeninUI.Panel", self.rarityBack)
    self.panelInfo:Stick(FILL)
    self.panelInfo:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.panelInfo.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, panelCol)
    end

    self.itemDisplay = TDLib("bricks_server_unboxing_itemdisplay_x", self.panelInfo)
    self.itemDisplay:SetPos(-Scale(20), Scale(10))
    self.itemDisplay:SetSize(self.popoutWide, self.popoutTall / 2)
    self.itemDisplay:SetIconSizeAdjust(4)

    local cType = "ITEM"
    if BRICKS_SERVER.UNBOXING and BRICKS_SERVER.UNBOXING.Func and BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey then
        local _, _, ct = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(self.key)
        cType = ct or "ITEM"
    end
    self.itemDisplay:SetItemData(cType, self.config)
    self.itemDisplay:SetAmbientLight(color_black)

    local info = PetGrowth.GetInfoFromKey(self.key)
    local model = self.itemDisplay.itemModel
    if info and IsValid(model) then
        local post = model.PostDrawModel
        function model.PostDrawModel(s, ent)
            if post then post(s, ent) end
            if PetFXHauntedV2 and PetFXHauntedV2.DrawPreview then
                PetFXHauntedV2.DrawPreview(ent, info.species, info.rarity, s.vCamPos, s.aLookAngle or (s.vLookatPos - s.vCamPos):Angle())
            end
        end
    end

    local topInfo = TDLib("DPanel", self.panelInfo)
    topInfo:Stick(TOP)
    topInfo:SetTall(Scale(90))
    topInfo:DockMargin(Scale(4), Scale(4), Scale(4), Scale(4))
    topInfo.Paint = function(s, w, h)
        local progress = GetProgress(self.key)
        local stage = PetGrowth.GetStage(progress)
        local displayName = (stage ~= "" and (stage .. " ") or "") .. self.name
        draw.SimpleText(displayName, "BRS_X_Unboxing_20", w / 2, h / 3, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(self.rarity, "BRS_X_Unboxing_18", w / 2, h / 3 * 2, PetGrowth.GetRarityColor(self.rarity), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.stats = TDLib("DPanel", self.panelInfo)
    self.stats:Stick(BOTTOM)
    self.stats:SetTall(Scale(215))
    self.stats.font = "BRS_X_Unboxing_14"
    self.stats.perk = GetPerk(self.key)
    self.stats.PerformLayout = function(s, w, h)
        if not s.perk then return end
        local info = PetGrowth.GetInfoFromKey(self.key)
        local perks = MUTINY_HALLOWEEN_PET_PERKS
        local text = info and perks.Describe and perks.Describe(info.species, info.rarity) or s.perk.description or ""
        s.perkLines = WrapText(text, s.font, w - Scale(40))
        local tall = Scale(232) + #s.perkLines * Scale(18)
        if h ~= tall then s:SetTall(tall) end
    end

    self.stats.Paint = function(s, w, h)
        draw.RoundedBox(4, 4, 4, w - 8, h - 8, ColorAlpha(color_black, 80))

        local info = PetGrowth.GetInfoFromKey(self.key)
        if not info then return end

        local progress = GetProgress(self.key)
        local rarityCol = PetGrowth.GetRarityColor(info.rarity)
        local sd = PetGrowth.SpeciesData[info.species]
        local buffs = sd and sd.buffs or {}
        local barW = w - Scale(20)

        local y = Scale(40)
        for i = 1, #buffs do
            local bt = buffs[i]
            local def = PetGrowth.BuffTypes[bt]
            local val = PetGrowth.ComputeBuff(bt, info.rarity, progress)
            local frac = (def and def.baseFull > 0) and (val / def.baseFull) or 0
            local col = buffColors[bt] or color_white

            draw.SimpleText((def and def.label or bt) .. ": " .. PetGrowth.FormatBuff(bt, val), s.font, w / 2, y - Scale(12), BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.RoundedBox(4, Scale(10), y, barW, Scale(12), backCol)
            draw.RoundedBox(4, Scale(10), y, math.max(0, barW * math.Clamp(frac, 0, 1)), Scale(12), col)
            y = y + Scale(50)
        end

        local metric = PetGrowth.Metrics[PetGrowth.GetMetricForSpecies(info.species)]
        local stage = PetGrowth.GetStage(progress)
        local stageLabel = stage == "" and "Fully Grown" or stage
        draw.SimpleText((metric and metric.label or "Growth") .. " - " .. stageLabel .. " (" .. string.format("%.2f", progress * 100) .. "%)", s.font, w / 2, y - Scale(12), rarityCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.RoundedBox(4, Scale(10), y, barW, Scale(12), backCol)
        draw.RoundedBox(4, Scale(10), y, math.max(0, barW * math.Clamp(progress, 0, 1)), Scale(12), rarityCol)

        local perk = s.perk
        if not perk then return end
        y = y + Scale(46)
        draw.SimpleText("Unique Ability: " .. perk.name, "BRS_X_Unboxing_18", w / 2, y, perk.color or color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        y = y + Scale(24)
        for _, line in ipairs(s.perkLines or {}) do
            draw.SimpleText(line, s.font, w / 2, y, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            y = y + Scale(18)
        end
    end
end

function PANEL:FillPanel(itemTable, buttonFunc, inventoryView, globalKey)
    self.key = globalKey
    self.name = itemTable.Name
    self.rarity = itemTable.Rarity
    self.config = itemTable
    self.rarityinfo = BRICKS_SERVER.Func.GetRarityInfo(self.rarity)
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_petinspect_popup_x", PANEL, "DPanel")

