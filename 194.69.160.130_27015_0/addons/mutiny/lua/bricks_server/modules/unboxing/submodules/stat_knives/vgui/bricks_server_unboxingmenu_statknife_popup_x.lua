-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/stat_knives/vgui/bricks_server_unboxingmenu_statknife_popup_x.lua
BRICKS_SERVER.UNBOXING = BRICKS_SERVER.UNBOXING or {}
BRICKS_SERVER.UNBOXING.StatKnives = BRICKS_SERVER.UNBOXING.StatKnives or {}
local StatKnives = BRICKS_SERVER.UNBOXING.StatKnives

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

local PANEL = {}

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

    self.buttons = TDLib("XeninUI.Panel", self.mainPanel)
    self.buttons:Stick(BOTTOM)
    self.buttons:SetTall(Scale(40))
    self.buttons:DockMargin(Scale(25), 0, Scale(25), Scale(25))
    self.buttons.PerformLayout = function(s, w, h)
        self.closeButton:SetPos(0, 0)
        self.closeButton:SetSize(w - Scale(45), h)

        self.infoButton:SetPos(w - Scale(40), 0)
        self.infoButton:SetSize(Scale(40), h)
    end

    self.closeButton = vgui.Create("DButton", self.buttons)
    self.closeButton:SetText("")
    self.closeButton:DockMargin(Scale(25), 0, Scale(25), Scale(25))
    self.closeButton.changeAlpha = 0
    self.closeButton.Paint = BRICKS_SERVER.UNBOXING.Func.PaintCloseButton
    self.closeButton.DoClick = self.popoutPanel.ClosePopout

    self.infoButton = vgui.Create("DButton", self.buttons)
    self.infoButton:SetText("")
    self.infoButton.changeAlpha = 0
    self.infoButton.Icon = "DKtsh2V"
    XeninUI:DownloadIcon(self.infoButton, self.infoButton.Icon)

    local activeCol, inactiveCol = Color(255, 255, 0), color_white
    self.infoButton.Paint = function(s, w, h)
        if (not s:IsDown() and s:IsHovered()) then
            s.changeAlpha = math.Clamp(s.changeAlpha + 10, 180, 255)
        else
            s.changeAlpha = math.Clamp(s.changeAlpha - 10, 180, 255)
        end

        local col = ColorAlpha(self.stats.DrawingStats and inactiveCol or activeCol, s.changeAlpha)

        local size = h
        XeninUI:DrawIcon(0, h / 2 - size / 2, size, size, s, col)
    end

    local switching = false
    self.infoButton.DoClick = function()
        if (switching) then return end
        switching = true
        self.stats:SizeTo(self.stats:GetWide(), 0, 0.2, 0, 1.5, function()
            self.stats.DrawingStats = not self.stats.DrawingStats
            self.stats.extraInfo:SetVisible(not self.stats.DrawingStats)

            self.stats:SizeTo(self.stats:GetWide(), Scale(200), 0.2, 0, 0.5, function()
                switching = false
            end)
        end)
    end

    self.rarityBack = TDLib("bricks_server_raritybox", self.mainPanel)
    self.rarityBack:Stick(FILL)
    self.rarityBack:DockMargin(Scale(25), Scale(25), Scale(25), Scale(25))
    self.rarityBack:SetRarityName(self.rarity or "")
    self.rarityBack:SetCornerRadius(4)

    local panelCol = Color(49, 49, 49, 240)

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

    self.itemDisplay:SetItemData("SK", self.config)
    if self.itemDisplay.itemModel and IsValid(self.itemDisplay.itemModel) then
        self.itemDisplay.itemModel:SetAmbientLight(Color(140, 140, 150))
        self.itemDisplay.itemModel:SetDirectionalLight(BOX_TOP,    Color(255, 255, 255))
        self.itemDisplay.itemModel:SetDirectionalLight(BOX_FRONT,  Color(200, 200, 210))
        self.itemDisplay.itemModel:SetDirectionalLight(BOX_RIGHT,  Color(160, 160, 170))
        self.itemDisplay.itemModel:SetDirectionalLight(BOX_LEFT,   Color(160, 160, 170))
        self.itemDisplay.itemModel:SetDirectionalLight(BOX_BOTTOM, Color(80, 80, 90))
    end

    local topInfo = TDLib("DPanel", self.panelInfo)
    topInfo:Stick(TOP)
    topInfo:SetTall(Scale(90))
    topInfo:DockMargin(Scale(4), Scale(4), Scale(4), Scale(4))

    local displayName = self.name
    topInfo.Paint = function(s, w, h)
        draw.SimpleText(displayName, "BRS_X_Unboxing_20", w / 2, h / 4, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(self.rarity, "BRS_X_Unboxing_18", w / 2, h / 2, BRICKS_SERVER.Func.GetRarityColor(self.rarityinfo), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.stats = TDLib("DPanel", self.panelInfo)
    self.stats:Stick(BOTTOM)
    self.stats:SetTall(Scale(200))
    self.stats.DrawingStats = true
    self.stats.font = "BRS_X_Unboxing_14"

    local backCol = Color(90, 90, 90)
    local statsTbl = {
        speed    = {"MOVEMENT", Color(6, 204, 46)},
        absorb   = {"ABSORB",   Color(0, 255, 251)},
        recharge = {"RECHARGE", Color(255, 165, 0)},
    }

    local statsOrder = {"speed", "absorb", "recharge"}

    self.stats.Paint = function(s, w, h)
        draw.RoundedBox(4, Scale(4), Scale(4), w - Scale(8), h - Scale(8), ColorAlpha(color_black, 80))

        if not s.DrawingStats then return end

        local decoded = self.decoded
        local rolled = decoded and decoded.stats or {}
        local limits = StatKnives.RarityStatLimits or {}
        local commonL, mythL = limits["Common"], limits["Mythical"]

        local y = Scale(34)
        for _, key in ipairs(statsOrder) do
            local data = statsTbl[key]
            local val = rolled[key]
            local name, col = data[1], data[2]

            local cmin = commonL and commonL[key] and commonL[key].min or 0
            local mmax = mythL and mythL[key] and mythL[key].max or 1
            local denom = mmax - cmin
            local yuzde = denom > 0 and ((val or cmin) - cmin) * 100 / denom or 0
            if yuzde > 100 then yuzde = 100 end
            if yuzde < 0   then yuzde = 0   end
            local boyama = yuzde > 0 and (100 * 1.08) / yuzde or math.huge

            local valStr
            if key == "speed" then
                local pct = val and math.floor((val - 1) * 100) or 0
                local sign = pct >= 0 and "+" or ""
                valStr = name .. ": " .. sign .. pct .. "%"
            elseif key == "absorb" then
                valStr = name .. ": " .. (val and tostring(math.floor(val)) or "-") .. " (" .. (val and tostring(math.floor(val * (StatKnives.AbsorbDamageRatio or 5))) or "-") .. " HP)"
            else
                valStr = name .. ": " .. (val and string.format("%.1f", val) or "-") .. "/s"
            end

            draw.SimpleText(valStr, s.font, w / 2, y - Scale(12), BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.RoundedBox(4, Scale(10), y, w - Scale(20), Scale(12), backCol)
            if yuzde > 0 then
                draw.RoundedBox(4, Scale(10), y, (w - Scale(20)) / boyama, Scale(12), col)
            end
            y = y + Scale(36)
        end
    end

    self.stats.extraInfo = TDLib("RichText", self.stats)
    self.stats.extraInfo:Stick(FILL)
    self.stats.extraInfo:DockMargin(Scale(4), Scale(4), Scale(4), Scale(4))
    self.stats.extraInfo:SetVerticalScrollbarEnabled(false)
    self.stats.extraInfo:SetVisible(false)
    self.stats.extraInfo.PerformLayout = function(s)
        s:SetFontInternal("BRS_X_Unboxing_12")
    end

    self.stats.extraInfo.InitText = function(s)
        local globalKey = self.key or ""
        local decoded = self.decoded
        local uuid = decoded and decoded.randomID or "—"
        local time = decoded and decoded.time or 0
        local unboxerSteamID64 = decoded and decoded.steamID64

        local col = BRICKS_SERVER.Func.GetRarityColor(self.rarityinfo)

        s:InsertColorChange(255, 255, 255, 255)
        s:AppendText("Knife ID: ")

        s:InsertColorChange(col.r, col.g, col.b, 255)
        s:AppendText(globalKey .. "\n")

        s:InsertColorChange(255, 255, 255, 255)
        s:AppendText("UUID: ")

        s:InsertColorChange(col.r, col.g, col.b, 255)
        s:AppendText(uuid .. "\n")

        if unboxerSteamID64 and unboxerSteamID64 ~= "" then
            s:InsertColorChange(255, 255, 255, 255)
            s:AppendText("Unboxed by: ")

            steamworks.RequestPlayerInfo(unboxerSteamID64, function(steamName)
                if IsValid(s) then
                    s:InsertColorChange(col.r, col.g, col.b, 255)
                    s:AppendText((steamName or "Unknown") .. "\n")

                    s:InsertColorChange(255, 255, 255, 255)
                    s:AppendText("Unboxer SteamID64: ")

                    s:InsertColorChange(col.r, col.g, col.b, 255)
                    s:AppendText(unboxerSteamID64 .. "\n")

                    if (time and time > 0) then
                        local strTime = os.date("%d/%m/%Y %H:%M:%S", time)

                        s:InsertColorChange(255, 255, 255, 255)
                        s:AppendText("Unboxed at: ")

                        s:InsertColorChange(col.r, col.g, col.b, 255)
                        s:AppendText(strTime)

                        s:InsertColorChange(255, 255, 255, 255)
                        s:AppendText("\n\nThis knife's stats have been randomised at the time of unboxing. Time is in the server's timezone.")
                    end
                end
            end)
        elseif (time and time > 0) then
            local strTime = os.date("%d/%m/%Y %H:%M:%S", time)

            s:InsertColorChange(255, 255, 255, 255)
            s:AppendText("Unboxed at: ")

            s:InsertColorChange(col.r, col.g, col.b, 255)
            s:AppendText(strTime)

            s:InsertColorChange(255, 255, 255, 255)
            s:AppendText("\n\nThis knife's stats have been randomised at the time of unboxing. Time is in the server's timezone.")
        else
            s:InsertColorChange(255, 255, 255, 255)
            s:AppendText("\nThis is a ")

            s:InsertColorChange(col.r, col.g, col.b, 255)
            s:AppendText("LEGACY ")

            s:InsertColorChange(255, 255, 255, 255)
            s:AppendText("knife. Its stats have been rolled fresh.")
        end
    end

    self.stats.extraInfo:InitText()
end

function PANEL:FillPanel(itemTable, buttonFunc, inventoryView, globalKey)
    self.key = globalKey
    self.name = itemTable.Name
    self.rarity = itemTable.Rarity
    self.config = itemTable
    self.rarityinfo = BRICKS_SERVER.Func.GetRarityInfo(self.rarity)
    self.decoded = StatKnives:DecodeID(globalKey or "")
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_statknife_popup_x", PANEL, "DPanel")

