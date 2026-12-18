-- oink.industries
-- lua source: addons/mutiny/lua/shelves/cl_variants.lua
local IsValid = IsValid
local pairs = pairs
local ipairs = ipairs
local matGrad = Material("gui/gradient", "smooth")

surface.CreateFont("EliteShelf.BuyerTitle", {font = "Roboto", size = 22, weight = 700})
surface.CreateFont("EliteShelf.BuyerSub", {font = "Roboto", size = 16, weight = 500})
surface.CreateFont("EliteShelf.BuyerPrice", {font = "Consolas", size = 18, weight = 700})
surface.CreateFont("EliteShelf.BuyerSmall", {font = "Roboto", size = 14, weight = 400})
surface.CreateFont("EliteShelf.BuyerFilter", {font = "Roboto", size = 13, weight = 600})
surface.CreateFont("EliteShelf.StatLabel", {font = "Roboto", size = 13, weight = 600})
surface.CreateFont("EliteShelf.RarityHeader", {font = "Roboto", size = 18, weight = 700})

local filterDefs = {
    {name = "All", color = Color(200, 200, 200)},
    {name = "Standard", color = Color(200, 200, 200)},
    {name = "Common", color = Color(125, 125, 125)},
    {name = "Uncommon", color = Color(46, 204, 113)},
    {name = "Rare", color = Color(41, 128, 185)},
    {name = "Epic", color = Color(142, 68, 173)},
    {name = "Legendary", color = Color(251, 197, 49)},
}

local function CreateBuyerMenu(shelf, weapons, variants)
    if IsValid(EliteShelves._buyerMenu) then EliteShelves._buyerMenu:Remove() end

    local frame = vgui.Create("DFrame")
    frame:SetSize(520, 580)
    frame:Center()
    frame:SetTitle("")
    frame:SetDraggable(true)
    frame:MakePopup()
    frame:ShowCloseButton(false)
    EliteShelves._buyerMenu = frame

    frame.Paint = function(self, w, h)
        draw.RoundedBox(8, 0, 0, w, h, Color(20, 20, 25, 245))
        draw.RoundedBoxEx(8, 0, 0, w, 40, Color(30, 30, 38, 255), true, true, false, false)
        draw.SimpleText("Gun Shelf", "EliteShelf.BuyerTitle", 16, 20, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local closeW, closeH = 24, 24
        local closeX, closeY = w - closeW - 10, 8
        if self._hoverClose then
            draw.RoundedBox(4, closeX, closeY, closeW, closeH, Color(231, 76, 60, 200))
        end
        draw.SimpleText("X", "EliteShelf.BuyerSub", closeX + closeW / 2, closeY + closeH / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    frame.OnMousePressed = function(self, code)
        if code ~= MOUSE_LEFT then return end
        local x, y = self:CursorPos()
        local w = self:GetWide()
        if x >= w - 34 and x <= w - 10 and y >= 8 and y <= 32 then
            self:Remove()
        end
    end

    frame.Think = function(self)
        local x, y = self:CursorPos()
        local w = self:GetWide()
        self._hoverClose = x >= w - 34 and x <= w - 10 and y >= 8 and y <= 32
    end

    local allItems = {}

    for k, wep in pairs(weapons) do
        local isVariant = wep.rarity ~= nil
        local info = isVariant and EliteShelves.Variants.RarityByName[wep.rarity]
        table.insert(allItems, {
            type = isVariant and "variant" or "standard",
            name = wep.name,
            price = wep.price,
            rarity = isVariant and wep.rarity or "Standard",
            rarityColor = isVariant and (info and info.color or Color(255, 255, 255)) or Color(200, 200, 200),
            anchor = k,
        })
    end

    local activeFilter = "All"
    local scrollPanel

    local filterBar = vgui.Create("DPanel", frame)
    filterBar:Dock(TOP)
    filterBar:DockMargin(8, 8, 8, 0)
    filterBar:SetTall(26)
    filterBar.Paint = function() end

    local function PopulateItems()
        scrollPanel:Clear()

        local hasItems = false
        for _, item in ipairs(allItems) do
            local show = activeFilter == "All"
                or (activeFilter == "Standard" and item.type == "standard")
                or (activeFilter == item.rarity)
            if not show then continue end
            hasItems = true

            local btn = vgui.Create("DButton", scrollPanel)
            btn:Dock(TOP)
            btn:DockMargin(6, 4, 6, 0)
            btn:SetTall(56)
            btn:SetText("")
            btn.hoverAlpha = 0

            local col = item.rarityColor

            btn.Paint = function(self, w, h)
                self.hoverAlpha = Lerp(FrameTime() * 10, self.hoverAlpha, self:IsHovered() and 1 or 0)
                draw.RoundedBox(4, 0, 0, w, h, Color(30 + 15 * self.hoverAlpha, 30 + 15 * self.hoverAlpha, 40 + 15 * self.hoverAlpha, 255))

                draw.RoundedBox(2, 0, 0, 3, h, col)

                draw.SimpleText(item.name, "EliteShelf.BuyerSub", 14, 14, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

                if item.type == "variant" then
                    draw.SimpleText(item.rarity .. " Variant", "EliteShelf.BuyerSmall", 14, 34, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                else
                    draw.SimpleText("Standard", "EliteShelf.BuyerSmall", 14, 34, Color(150, 150, 160), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                end

                draw.SimpleText(DarkRP.formatMoney(item.price), "EliteShelf.BuyerPrice", w - 80, h / 2, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

                draw.RoundedBox(4, w - 70, h / 2 - 12, 60, 24, ColorAlpha(col, 180 + 55 * self.hoverAlpha))
                draw.SimpleText("BUY", "EliteShelf.BuyerSmall", w - 40, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            btn.DoClick = function()
                EliteShelves.Net.RequestWeaponPurchase:Send(shelf, item.anchor)
            end
        end

        if not hasItems then
            local lbl = vgui.Create("DLabel", scrollPanel)
            lbl:Dock(TOP)
            lbl:DockMargin(12, 20, 12, 0)
            lbl:SetTall(30)
            lbl:SetText("No items match this filter.")
            lbl:SetFont("EliteShelf.BuyerSub")
            lbl:SetTextColor(Color(120, 120, 140))
        end
    end

    local filterBtns = {}
    for _, def in ipairs(filterDefs) do
        local fbtn = vgui.Create("DButton", filterBar)
        fbtn:Dock(LEFT)
        fbtn:DockMargin(0, 0, 3, 0)

        surface.SetFont("EliteShelf.BuyerFilter")
        local tw = surface.GetTextSize(def.name)
        fbtn:SetWide(tw + 16)
        fbtn:SetText("")
        fbtn.hoverAlpha = 0
        fbtn.filterName = def.name

        fbtn.Paint = function(self, w, h)
            self.hoverAlpha = Lerp(FrameTime() * 10, self.hoverAlpha, (self:IsHovered() or activeFilter == def.name) and 1 or 0)
            local active = activeFilter == def.name
            draw.RoundedBox(4, 0, 0, w, h, active and ColorAlpha(def.color, 200) or Color(40 + 20 * self.hoverAlpha, 40 + 20 * self.hoverAlpha, 50 + 20 * self.hoverAlpha, 200))
            draw.SimpleText(def.name, "EliteShelf.BuyerFilter", w / 2, h / 2, active and color_white or ColorAlpha(def.color, 150 + 105 * self.hoverAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        fbtn.DoClick = function()
            activeFilter = def.name
            PopulateItems()
        end

        table.insert(filterBtns, fbtn)
    end

    scrollPanel = vgui.Create("DScrollPanel", frame)
    scrollPanel:Dock(FILL)
    scrollPanel:DockMargin(8, 6, 8, 8)
    scrollPanel.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(25, 25, 32, 200))
    end
    local sbar = scrollPanel:GetVBar()
    sbar:SetWide(4)
    sbar.Paint = function() end
    sbar.btnUp.Paint = function() end
    sbar.btnDown.Paint = function() end
    sbar.btnGrip.Paint = function(self, w, h)
        draw.RoundedBox(2, 0, 0, w, h, Color(80, 80, 100, 200))
    end

    PopulateItems()
end

EliteShelves.Net.OpenBuyerMenu
    :Callback(function(shelf, weapons, variants)
        if not IsValid(shelf) then return end
        CreateBuyerMenu(shelf, weapons, variants)
    end)

EliteShelves.Net.NetworkShelfVariants
    :Callback(function(shelf, variants)
        if IsValid(shelf) then
            shelf.Variants = variants
        end
    end)

net.Receive("EliteShelves_VariantHUD", function()
    local class = net.ReadString()
    local rarity = net.ReadString()
    local r = net.ReadUInt(8)
    local g = net.ReadUInt(8)
    local b = net.ReadUInt(8)

    playerHUDRarity = playerHUDRarity or {}
    playerHUDRarity[class] = {
        rarity = rarity,
        color = Color(r, g, b)
    }
end)

hook.Add("PostPlayerDeath", "EliteShelves_ClearVariantHUD", function(ply)
    if ply == LocalPlayer() then
        playerHUDRarity = {}
    end
end)

net.Receive("EliteShelves_ClearVariantHUD", function()
    local class = net.ReadString()
    if playerHUDRarity then
        playerHUDRarity[class] = nil
    end
end)

