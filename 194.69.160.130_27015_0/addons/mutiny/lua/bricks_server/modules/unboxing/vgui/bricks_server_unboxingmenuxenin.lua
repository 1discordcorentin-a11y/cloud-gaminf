-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenuxenin.lua
local PANEL = {}

local UI_VERSION = 2026120301

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end
local function Font(n) return BRICKS_SERVER.UNBOXING.Func.Font(n) end
local function M(n) return MutinyUI.M(n) end

local descCol = Color(171, 171, 171)

local function StyleSidebarButton(btn)
    local colors = (btn.Tbl or {}).colors or {}
    local startCol = colors[1] or Color(158, 53, 210)
    local endCol = colors[2] or Color(109, 77, 213)
    local name, desc = btn.Name, btn.Desc ~= "" and btn.Desc or nil
    local nameFont = Font(20)

    btn.DescFont = Font(btn.SmallFont and 14 or 16)
    btn.Paint = function(pnl, w, h)
        XeninUI:Mask(function()
            XeninUI:DrawRoundedBox(0, 0, 0, w, h, color_white)
        end, function()
            local aX, aY = pnl:LocalToScreen()
            draw.SimpleLinearGradient(aX, aY, w, h, ColorAlpha(startCol, pnl.GradientAlpha), ColorAlpha(endCol, pnl.GradientAlpha), true)
        end)

        local pad = M(16)
        local x = pnl.Icon and h or M(12)
        local y = h / 2 + (pnl.SmallFont and 1 or 0)
        XeninUI:DrawIcon(pad, pad, h - pad * 2, h - pad * 2, pnl)

        XeninUI:DrawShadowText(name, nameFont, x, y, color_white, TEXT_ALIGN_LEFT, desc and TEXT_ALIGN_BOTTOM or TEXT_ALIGN_CENTER, 1, 125)
        if desc then
            XeninUI:DrawShadowText(desc, pnl.DescFont, x, y, descCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 1, 125)
        end
    end
end

local subModuleTabs = {
    ["trading"] = {
        type = "tab",
        name = "Trading",
        desc = "Trade with other players",
        panel = "bricks_server_unboxingmenu_trading_x",
        icon = "L9godgj"
    },
    ["marketplace"] = {
        type = "tab",
        name = "Marketplace",
        desc = "Auction your items",
        panel = "bricks_server_unboxingmenu_marketplace_x",
        icon = "NpaINQY"
    },
    ["rewards"] = {
        type = "tab",
        name = "Rewards",
        desc = "Rewards for playing",
        panel = "bricks_server_unboxingmenu_rewards_x",
        icon = "KbGD2iY"
    },
    ["case_battles"] = {
        type = "tab",
        name = "Battles",
        desc = "Play case battles",
        panel = "bricks_server_unboxingmenu_battles_x",
        icon = "KbGD2iY"
    },
}

local function HasScrapAuctionActivity()
    if not BRS_SCRAP_AUCTIONS then return false end

    local mySteamID = LocalPlayer():SteamID64()

    for k, auction in pairs(BRS_SCRAP_AUCTIONS) do
        if not auction.ended then
            return true, false
        end

        if auction.ended and not auction.collected and auction.currentBidder == mySteamID then
            return true, true
        end
    end

    return false, false
end

local conditionTabs = {
    ["skins"] = {
        condition = function()
            if not SH_EASYSKINS then return false end
            local purchasedSkins = SH_EASYSKINS.GetPurchasedSkins(LocalPlayer())
            return purchasedSkins and #purchasedSkins > 0
        end,
        tab = {
            type = "tab",
            name = "Skins",
            desc = "Manage weapon skins",
            panel = "bricks_server_unboxingmenu_easyskins_x",
            icon = "zTVw1sZ"
        }
    },
    ["advent"] = {
        condition = function()
            return ADVENTCALENDAR and ADVENTCALENDAR.IsActive and ADVENTCALENDAR.IsActive()
        end,
        tab = {
            type = "tab",
            name = "Advent",
            desc = "Advent Calendar",
            panel = "bricks_server_unboxingmenu_advent_x",
            icon = "KbGD2iY"
        }
    },
    ["scrap_auctions"] = {
        condition = function()
            local hasActivity, hasCollectible = HasScrapAuctionActivity()
            return hasActivity
        end,
        tab = {
            type = "tab",
            name = "Scrap Auctions",
            desc = "Exclusive item auctions",
            panel = "bricks_server_unboxingmenu_auctions",
            icon = "hnalpdT"
        }
    }
}

local function BuildTabs()
    local t = {}
    table.insert(t, {type = "tab", name = "Dashboard", desc = "Your unboxing data", panel = "bricks_server_unboxingmenu_home_x", icon = "Tpm965d"})
    table.insert(t, {type = "tab", name = "Loadout", desc = "Manage your loadout", panel = "bricks_server_unboxingmenu_player_x", icon = "vgkAC0F"})
    table.insert(t, {type = "divider"})
    table.insert(t, {type = "tab", name = "Store", desc = "Unboxing store", panel = "bricks_server_unboxingmenu_store_x", icon = "HVnAVBY"})
    table.insert(t, {type = "tab", name = "Inventory", desc = "My items", panel = "bricks_server_unboxingmenu_inventory_x", icon = "iCAiL7W"})
    if BRICKS_SERVER.Func.IsSubModuleEnabled("unboxing", "trading") then
        table.insert(t, subModuleTabs["trading"])
    end
    if BRICKS_SERVER.Func.IsSubModuleEnabled("unboxing", "marketplace") then
        table.insert(t, subModuleTabs["marketplace"])
        table.insert(t, {type = "tab", name = "Exchange", desc = "Buy and sell orders", panel = "bricks_server_unboxingmenu_exchange_x", icon = "mty_exchange"})
    end
    if conditionTabs["scrap_auctions"].condition() then
        table.insert(t, {type = "divider"})
        table.insert(t, conditionTabs["scrap_auctions"].tab)
        table.insert(t, {type = "divider"})
    else
        table.insert(t, {type = "divider"})
    end
    table.insert(t, {type = "tab", name = "Search", desc = "Search players and items", panel = "bricks_server_unboxingmenu_search_x", icon = "KKWIQXO"})
    table.insert(t, {type = "tab", name = "Adjustments", desc = "My accessory adjustments", panel = "bricks_server_unboxingmenu_accadjust_x", icon = "MsBaa8Y"})
    if conditionTabs["skins"].condition() then
        table.insert(t, conditionTabs["skins"].tab)
    end
    if BRICKS_SERVER.Func.IsSubModuleEnabled("unboxing", "case_battles") then
        table.insert(t, subModuleTabs["case_battles"])
    end
    if conditionTabs["advent"].condition() then
        table.insert(t, conditionTabs["advent"].tab)
    end
    return t
end

local defaultTab = "Dashboard"

function PANEL:PreQuit()
    if (CaseBattles.CurrentBattle) then
        XeninUI:SimpleQuerySingle("Case Battles", "You can't exit the Unboxing menu while in a Case Battle!", "OK")
        return true
    end
end

function PANEL:SetSidebarLock(lock)
    self.Sidebar.LockOverlay:SetVisible(lock)
end

function PANEL:Init()
    local wideLimit = math.min(ScrW(), math.ceil(ScrH() * 21 / 9))
    local frameW = math.min(ScrW(), math.max(math.floor(wideLimit * 0.75), 1120))
    local frameH = math.min(ScrH(), math.max(math.floor(ScrH() * 0.8), 720))
    self:SetSize(frameW, frameH)
    self.MutinyNoZoom = true
    self.MutinyMinSize = {
        math.min(frameW, math.max(M(1120), math.ceil(Scale(1120)))),
        math.min(frameH, M(720))
    }
    self.MutinyMaxSize = { wideLimit, ScrH() }
    self:Center()
    self:MakePopup()
    self.title:SetFont(Font(28))
    self.title:DockMargin(IsValid(self.branding) and 0 or M(10), 0, 0, 0)
    self:SetTitle("MUTINY Unbox")

    self.Xenin = true
    self.UnboxUIVersion = UI_VERSION

    net.Start("BRS.ScrapAuctions.Request")
    net.SendToServer()

    self.closeBtn.DoClick = function(pnl)
        local noQuit = self:PreQuit()
        if noQuit then return end

        self:Remove()
    end
    self.closeBtn.Paint = function(pnl, w, h)
        draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Red, pnl.Alpha))

        local inset = M(12)
        surface.SetDrawColor(pnl.CloseButton)
        surface.SetMaterial(XeninUI.Materials.CloseButton)
        surface.DrawTexturedRect(inset, inset, w - inset * 2, h - inset * 2)
    end

    if (not BRICKS_SERVER.UNBOXING or not BRICKS_SERVER.CONFIG.UNBOXING) then
        self:Remove()

        notification.AddLegacy("We're still loading unboxing information, please wait a few seconds and try again!", NOTIFY_GENERIC, 5)
        return
    end

    self.Sidebar = TDLib("XeninUI.SidebarV2an", self)
    self.Sidebar:Stick(LEFT)

    self.Sidebar.LockOverlay = TDLib("DPanel", self.Sidebar)
    self.Sidebar.LockOverlay:Stick(FILL)
    self.Sidebar.LockOverlay:ClearPaint()
    self.Sidebar.LockOverlay.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(0, 0, 0, w, h, Color(0, 0, 0, 200))
    end
    self.Sidebar.LockOverlay:SetVisible(false)

    self.Background = TDLib("XeninUI.Panel", self)
    self.Background:Stick(FILL)
    self.Background.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, F4Menu.Config.Colors.Background, false, false, false, true)
    end

    self.Sidebar:SetBody(self.Background)

    local displayedTabs = BuildTabs()
    local tabs = {}
    local dividers = 0

    for i, v in ipairs(displayedTabs) do
        if (v.type == "divider") then
            self.Sidebar:CreateDivider(v.startColor, v.endColor)
            dividers = dividers + 1

            continue
        end

        if (v.type == "tab") then
            local tab = self.Sidebar:CreatePanel(v.name, v.desc, v.panel, v.icon, v)
            StyleSidebarButton(self.Sidebar.Sidebar[#self.Sidebar.Sidebar])
            table.insert(tabs, { tab, v.name })
        elseif (v.type == "url") then
            self.Sidebar:CreatePanel(v.name, v.desc, "F4Menu.URL", v.icon, v)
        elseif (v.type == "website") then
            self.Sidebar:CreatePanel(v.name, v.desc, "F4Menu.Website", v.icon, v)
        end
    end

    self.SidebarDividers = dividers

    F4Menu:AddNavigator(self)
    local sidebarChildren = self.Sidebar:GetChildren()
    self.SidebarNav = sidebarChildren[#sidebarChildren]

    self:InvalidateLayout(true)

    for _, entry in ipairs(tabs) do
        local tab, name = entry[1], entry[2]
        tab.panelWide = self.pageWide

        if name == "Dashboard" or name == "Trading" then
            tab:FillPanel(true)
            tab.IsFilled = true
        end
    end

    self.Sidebar.SetActiveByName = function(sidebar, name)
        for _, btn in ipairs(sidebar.Sidebar) do
            if btn.Name == name then
                btn:DoClick()
                return
            end
        end
    end

    hook.Add( "BRS.Hooks.OpenUnboxingTradePageXenin", self, function()
        self.Sidebar:SetActiveByName("Trading")
    end )

    self.Sidebar:SetActiveByName(defaultTab)
end

function PANEL:SidebarWide()
    local sw = 0
    for i, v in ipairs(self.Sidebar.Sidebar) do
        surface.SetFont(Font(20))
        local nameTw = surface.GetTextSize(v.Name or "")
        surface.SetFont(v.DescFont)
        local descTw = surface.GetTextSize(v.Desc or "")

        local tw = math.max(nameTw, descTw) + Scale(8)
        if v.Icon then
            tw = tw + math.max(Scale(68), v:GetTall() + Scale(4))
        end

        sw = math.max(sw, tw)
    end

    return math.max(Scale(220), sw)
end

function PANEL:FitSidebarRows(h)
    local rows = self.Sidebar.Sidebar
    if #rows == 0 then return end

    local navTall = IsValid(self.SidebarNav) and self.SidebarNav:GetTall() or 0
    local avail = h - self.top:GetTall() - navTall - (self.SidebarDividers or 0) * 10
    local rowTall = math.Clamp(math.floor(avail / #rows), M(48), M(64))

    for _, btn in ipairs(rows) do
        if btn:GetTall() ~= rowTall then
            btn:SetTall(rowTall)
        end
    end
end

function PANEL:PerformLayout(w, h)
    local topTall = M(40)
    self.top:SetTall(topTall)
    if IsValid(self.branding) then self.branding:SetWide(topTall) end
    self.closeBtn:SetWide(topTall)

    if (self.Sidebar.LockOverlay and self.Sidebar.LockOverlay:IsVisible()) then return end

    self:FitSidebarRows(h)

    local wide = self:SidebarWide()
    self.Sidebar.LastWide = wide
    self.Sidebar:SetWide(wide)
    self.pageWide = w - wide
end

vgui.Register( "bricks_server_unboxingmenuxenin", PANEL, "XeninUI.Frame" )

timer.Create("BRS.UnboxMenu.Stale", 1, 600, function()
    local menu = BRICKS_SERVER_UNBOXINGMENU
    if not IsValid(menu) or not menu.Xenin or menu.UnboxUIVersion == UI_VERSION then
        timer.Remove("BRS.UnboxMenu.Stale")
        return
    end

    if menu:IsVisible() or (CaseBattles and CaseBattles.CurrentBattle) then return end

    menu:Remove()
    timer.Remove("BRS.UnboxMenu.Stale")
end)

hook.Add("InitPostEntity", "BRS.UnboxingMenu.WarmIcons", function()
    timer.Simple(12, function()
        if not XeninUI or not XeninUI.WarmIcons then return end
        if not BRICKS_SERVER or not BRICKS_SERVER.UNBOXING or not BRICKS_SERVER.CONFIG.UNBOXING then return end
        if not IsValid(LocalPlayer()) then return end

        local ids = {}
        for _, v in ipairs(BuildTabs()) do
            if v.icon then
                ids[#ids + 1] = v.icon
            end
        end

        XeninUI:WarmIcons(ids)
    end)
end)

