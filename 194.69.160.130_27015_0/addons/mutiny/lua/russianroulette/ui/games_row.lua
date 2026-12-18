-- oink.industries
-- lua source: addons/mutiny/lua/russianroulette/ui/games_row.lua
local PANEL = {}

AccessorFunc(PANEL, "m_id", "ID")

XeninUI:CreateFont("RussianRoulette.Games.Row.Name", 24)
XeninUI:CreateFont("RussianRoulette.Games.Row.Bet", 18)
XeninUI:CreateFont("RussianRoulette.Games.Row.Lives", 16)

local cvCasinoMute = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)

local function PlayClick()
    if cvCasinoMute:GetBool() then return end
    UnifiedGambling.Audio.PlaySound("garrysmod/ui_click.wav")
end

function PANEL:Init()
    self.background = XeninUI.Theme.Navbar

    self.Avatar = self:Add("XeninUI.Avatar")
    self.Avatar:SetVertices(90)

    self.Join = self:Add("DButton")
    self.Join:SetText(RussianRoulette.i18n:get("ui.games.row.join", nil, "Join"))
    self.Join:SetFont("RussianRoulette.Games.Button")
    self.Join:SizeToContentsY(18)
    self.Join:SizeToContentsX(48)
    self.Join.background = XeninUI.Theme.Background
    self.Join.textcolor = Color(220, 220, 220)
    self.Join.Paint = function(pnl, w, h)
        pnl:SetTextColor(pnl.textcolor)

        draw.RoundedBox(h / 2, 0, 0, w, h, pnl.background)

        if (pnl.drawLoading) then
            local x = w / 2
            local y = h / 2
            local size = h / 2

            XeninUI:DrawLoadingCircle(x, y, size, color_white)
        end
    end
    self.Join.OnCursorEntered = function(pnl)
        local tbl = RussianRoulette.Games[self:GetID()]
        if (!tbl) then return end
        local curr = RussianRoulette:GetCurrency(tbl.currency)
        local col = curr:CanAfford(LocalPlayer(), tbl.bet) and XeninUI.Theme.Green or XeninUI.Theme.Red

        pnl:LerpColor("background", col)
        pnl:LerpColor("textcolor", XeninUI.Theme.Background)
    end
    self.Join.OnCursorExited = function(pnl)
        pnl:LerpColor("background", XeninUI.Theme.Background)
        pnl:LerpColor("textcolor", Color(220, 220, 220))
    end
    self.Join.DoClick = function(pnl)
        if (pnl.drawLoading) then return end

        local tbl = RussianRoulette.Games[self:GetID()]
        if (!tbl) then return end
        local curr = RussianRoulette:GetCurrency(tbl.currency)
        local canAfford = curr:CanAfford(LocalPlayer(), tbl.bet)
        if (!canAfford) then
            UnifiedGambling.Notify(RussianRoulette.i18n:get("ui.games.row.cantAfford", {
                number = RussianRoulette:GetCurrency(tbl.currency):Format(tbl.bet)
            }, "You can't afford to enter this game! You need :number:"),
            "error", 5, XeninUI.Theme.Red)

            return
        end

        PlayClick()

        net.Start("RussianRoulette.Join")
            net.WriteUInt(self:GetID(), 24)
        net.SendToServer()

        pnl:SetText("")
        pnl.drawLoading = true
    end

    self.Name = self:Add("DLabel")
    self.Name:SetFont("RussianRoulette.Games.Row.Name")
    self.Name:SetTextColor(Color(220, 220, 220))

    self.Bet = self:Add("DLabel")
    self.Bet:SetFont("RussianRoulette.Games.Row.Bet")
    self.Bet:SetTextColor(Color(175, 175, 175))

    self.Lives = self:Add("DLabel")
    self.Lives:SetFont("RussianRoulette.Games.Row.Lives")
    self.Lives:SetTextColor(Color(220, 20, 60))
end

function PANEL:SetInfo(tbl)
    self.Avatar:SetPlayer(tbl.author, 128)
    self.Name:SetText(tbl.author:Nick())
    self.Name:SizeToContents()
    local curr = RussianRoulette:GetCurrency(tbl.currency)
    self.Bet:SetText(curr:Format(tbl.bet))
    self.Bet:SizeToContents()
    self.Lives:SetText(RussianRoulette.i18n:get("ui.games.row.lives", {lives = tbl.lives}, "Lives: :lives:"))
    self.Lives:SizeToContents()
    self.Lives:SetVisible(true)

    if (tbl.author == LocalPlayer()) then
        self.Join:SetText(RussianRoulette.i18n:get("ui.games.row.delete", nil, "Delete"))
        self.Join:SizeToContentsX(48)
        self.Join.OnCursorEntered = function(pnl)
            pnl:LerpColor("background", XeninUI.Theme.Red)
            pnl:LerpColor("textcolor", XeninUI.Theme.Background)
        end
        self.Join.OnCursorExited = function(pnl)
            pnl:LerpColor("background", XeninUI.Theme.Background)
            pnl:LerpColor("textcolor", Color(220, 220, 220))
        end
        self.Join.DoClick = function(pnl)
            PlayClick()

            net.Start("RussianRoulette.Delete")
                net.WriteUInt(self:GetID(), 24)
            net.SendToServer()

            RussianRoulette.Games[self:GetID()] = nil
            hook.Run("RussianRoulette.Removed", self:GetID())
        end
    end
end

function PANEL:Paint(w, h)
    draw.RoundedBox(6, 0, 0, w, h, self.background)
end

function PANEL:PerformLayout(w, h)
    self.Join.y = h / 2 - self.Join:GetTall() / 2
    self.Join:AlignRight(self.Join.y)

    self.Avatar:SetPos(8, 8)
    self.Avatar:SetSize(h - 16, h - 16)

    self.Name:SetPos(self.Avatar.x + self.Avatar:GetWide() + 12,
        self.Avatar.y + 2)
    self.Bet:SetPos(self.Name.x,
        self.Name.y + self.Name:GetTall() - 1)
    self.Lives:SetPos(self.Bet.x + self.Bet:GetWide() + 20,
        self.Bet.y)
    self.Lives:SetTall(self.Bet:GetTall())
end

vgui.Register("RussianRoulette.Games.Row", PANEL)

