-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/case_battles/vgui/bricks_server_unboxingmenu_battles_costpopup_x.lua
BRICKS_SERVER.UNBOXING.CASE_BATTLES = BRICKS_SERVER.UNBOXING.CASE_BATTLES or {}
CaseBattles = BRICKS_SERVER.UNBOXING.CASE_BATTLES
local CaseBattles = CaseBattles
local LocalPlayer = LocalPlayer
local IsValid = IsValid
local pairs = pairs
local ipairs = ipairs

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

local grey = Color(150, 150, 150)
local cardBack = Color(49, 49, 49)

function PANEL:Init()
    self.battleID = nil
    self.cases = {}
end

function PANEL:CreatePopout(battleID)
    self.battleID = battleID
    self.panelWide, self.panelTall = self:GetSize()
    self.popoutWide, self.popoutTall = math.min(self.panelWide * 0.5, 700), math.min(self.panelTall * 0.55, 460)

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel(self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall)
    self.popoutPanel.Paint = function(_, w, h)
        draw.RoundedBox(8, 0, 0, w, h, XeninUI.Theme.Background)
    end
    self.popoutPanel.OnRemove = function() self:Remove() end

    self.header = vgui.Create("DPanel", self.popoutPanel)
    self.header:Dock(TOP)
    self.header:SetTall(Scale(40))
    self.header:DockMargin(Scale(12), Scale(12), Scale(12), 0)
    self.header.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)
        draw.SimpleText("Join battle", "BRS_X_Unboxing_18", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.casesPanel = vgui.Create("DPanel", self.popoutPanel)
    self.casesPanel:Dock(TOP)
    self.casesPanel:SetTall(Scale(140))
    self.casesPanel:DockMargin(Scale(12), Scale(8), Scale(12), 0)
    self.casesPanel:DockPadding(Scale(8), Scale(8), Scale(8), Scale(8))
    self.casesPanel.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    self.casesGrid = vgui.Create("DIconLayout", self.casesPanel)
    self.casesGrid:Dock(FILL)
    self.casesGrid:SetSpaceX(Scale(4))
    self.casesGrid:SetSpaceY(Scale(4))

    self.summary = vgui.Create("DPanel", self.popoutPanel)
    self.summary:Dock(FILL)
    self.summary:DockMargin(Scale(12), Scale(8), Scale(12), Scale(8))
    self.summary:DockPadding(Scale(12), Scale(12), Scale(12), Scale(12))
    self.summary.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)

        draw.SimpleText("You will be charged", "BRS_X_Unboxing_14", Scale(12), Scale(12), grey, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local cost = self:GetMoneyCost()
        local col = LocalPlayer():canAfford(cost) and color_white or XeninUI.Theme.Red
        draw.SimpleText(BRICKS_SERVER.UNBOXING.Func.FormatCurrency(cost), "BRS_X_Unboxing_20", Scale(12), Scale(32), col, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        draw.SimpleText("Items used", "BRS_X_Unboxing_14", w - Scale(12), Scale(12), grey, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

        local items = self:GetOwnedUsedCount()
        draw.SimpleText(items .. " case" .. (items == 1 and "" or "s"), "BRS_X_Unboxing_20", w - Scale(12), Scale(32), color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

        draw.SimpleText("Refundable until the battle starts.", "BRS_X_Unboxing_14", w/2, h - Scale(12), grey, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
    end

    self.bar = vgui.Create("DPanel", self.popoutPanel)
    self.bar:Dock(BOTTOM)
    self.bar:SetTall(Scale(44))
    self.bar:DockMargin(Scale(12), 0, Scale(12), Scale(12))
    self.bar.Paint = function() end

    self.cancel = vgui.Create("DButton", self.bar)
    self.cancel:Dock(LEFT)
    self.cancel:SetWide(Scale(140))
    self.cancel:DockMargin(0, 0, Scale(8), 0)
    self.cancel:SetText("")
    self.cancel.Paint = function(_, w, h)
        draw.RoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)
        draw.SimpleText("Cancel", "BRS_X_Unboxing_18", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.cancel.DoClick = self.popoutPanel.ClosePopout

    self.confirm = vgui.Create("DButton", self.bar)
    self.confirm:Dock(FILL)
    self.confirm:SetText("")
    self.confirm.Paint = function(_, w, h)
        local ok = LocalPlayer():canAfford(self:GetMoneyCost())
        draw.RoundedBox(4, 0, 0, w, h, ok and XeninUI.Theme.Green or XeninUI.Theme.Navbar)
        draw.SimpleText(ok and "Confirm" or "Insufficient funds", "BRS_X_Unboxing_18", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.confirm.DoClick = function()
        if not LocalPlayer():canAfford(self:GetMoneyCost()) then return end
        net.Start("CaseBattles:JoinBattle")
            net.WriteUInt(self.battleID or 0, 16)
        net.SendToServer()
        self.popoutPanel:ClosePopout()
    end
end

function PANEL:GetMoneyCost()
    local total = 0
    for cid, q in pairs(self.cases) do
        local _, mon = CaseBattles.CalculateCaseCost(cid, q, LocalPlayer())
        total = total + mon
    end
    return total
end

function PANEL:GetOwnedUsedCount()
    local total = 0
    for cid, q in pairs(self.cases) do
        local owned, _, toPurchase = CaseBattles.CalculateCaseCost(cid, q, LocalPlayer())
        total = total + math.min(owned, q - toPurchase)
    end
    return total
end

function PANEL:FillPanel(cases)
    self.cases = cases or {}
    if not IsValid(self.casesGrid) then return end
    self.casesGrid:Clear()

    for caseKey, quantity in pairs(self.cases) do
        local cfg = BRICKS_SERVER.CONFIG.UNBOXING.Cases[caseKey]
        if not cfg then continue end

        local size = Scale(60)
        local back = vgui.Create("DPanel", self.casesGrid)
        back:SetSize(size, size)
        back.Paint = function() end

        local rarity = vgui.Create("bricks_server_raritybox", back)
        rarity:Dock(FILL)
        rarity:DockMargin(Scale(1), Scale(1), Scale(1), Scale(1))
        rarity:SetRarityName(cfg.Rarity or "")
        rarity:SetCornerRadius(4)

        local inner = vgui.Create("DPanel", rarity)
        inner:Dock(FILL)
        inner:DockMargin(Scale(2), Scale(2), Scale(2), Scale(2))
        inner.Paint = function(_, w, h)
            XeninUI:DrawRoundedBox(4, 0, 0, w, h, cardBack, false, false, true, false)
            if quantity > 1 then
                draw.SimpleText("× " .. quantity, "BRS_X_Unboxing_12", w - Scale(3), h - Scale(3), color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
            end
        end

        local disp = vgui.Create("bricks_server_unboxing_itemdisplay_x", inner)
        disp:SetSize(size - Scale(8), size - Scale(8))
        disp:SetItemData("CASE", cfg)
        disp:SetIconSizeAdjust(0.75)
        disp:SetCooltip((quantity > 1 and (quantity .. "× ") or "") .. (cfg.Name or ""), 0)
    end
end

function PANEL:Paint() end

vgui.Register("bricks_server_unboxingmenu_battles_costpopup_x", PANEL, "DPanel")

