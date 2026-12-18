-- oink.industries
-- lua source: addons/mutiny/lua/russianroulette/ui/games_create.lua
local PANEL = {}

XeninUI:CreateFont("RussianRoulette.Games.Create.Title", 28)
XeninUI:CreateFont("RussianRoulette.Games.Create.Option", 25)
XeninUI:CreateFont("RussianRoulette.Games.Create.Slider", 18)

local matCanAfford = Material("xenin/tick.png", "smooth")
local matCantAfford = Material("xenin/closebutton.png", "smooth")
local cvCasinoMute = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)

local CREATE_COOLDOWN = 10.5
local lastCreateAt = -CREATE_COOLDOWN

local function PlayClick()
    if cvCasinoMute:GetBool() then return end
    UnifiedGambling.Audio.PlaySound("garrysmod/ui_click.wav")
end

local function DenyNotify(msg)
    UnifiedGambling.Notify(msg, "error", 4, XeninUI.Theme.Red)
end

local function ActiveCurrency()
    local Wallet = UnifiedGambling and UnifiedGambling.Wallet
    if (Wallet and Wallet.XeninCurrencyId) then
        return Wallet.XeninCurrencyId()
    end
    return "DarkRP"
end

function PANEL:Init()
    self:SetAlpha(0)
    self:AlphaTo(255, 0.15)

    self.Currency = ActiveCurrency()

    self:SetSize(ScrW(), ScrH())
    self:SetBackgroundWidth(508)
    local height = 342
    if (!RussianRoulette.Config.DisableCreationAnnouncement) then height = height + 44 end
    if (!RussianRoulette.Config.DisableWinAnnouncement) then height = height + 44 end
    self:SetBackgroundHeight(height)
    self:SetTitle(RussianRoulette.i18n:get("ui.games.create.title", nil, "Create Russian Roulette"))
    self:MakePopup()

    local oldPerform = self.background.PerformLayout
    self.background.PerformLayout = function(pnl, w, h)
        oldPerform(pnl, w, h)

        local x = 16
        local y = 56

        self.Avatar:SetPos(x, y)
        self.Avatar:SetSize(80, 80)

        self.Text:SetPos(x + self.Avatar:GetWide() + 10, y + 1)
        self.Text:SizeToContents()

        self.Textentry:SetPos(self.Text.x, self.Text.y + self.Text:GetTall() + 5)
        self.Textentry:SetTall(36)
        self.Textentry:SetWide(w - x - self.Avatar:GetWide() - 10 - x)

        y = y + self.Avatar:GetTall() + 16

        for i, v in pairs(self.options) do
            v:SetPos(x, y)
            v:SetSize(w - (x * 2), 36)

            y = y + v:GetTall() + 8
        end
    end

    self.Avatar = self.background:Add("XeninUI.Avatar")
    self.Avatar:SetVertices(90)
    self.Avatar:SetPlayer(LocalPlayer(), 128)

    self.Text = self.background:Add("DLabel")
    self.Text:SetText(RussianRoulette.i18n:get("ui.games.create.howMuch", nil, "How much would you like to bet?"))
    self.Text:SetFont("RussianRoulette.Games.Create.Title")
    self.Text:SetTextColor(Color(220, 220, 220))

    self.Textentry = self.background:Add("XeninUI.TextEntry")
    self.Textentry:SetPlaceholder(RussianRoulette:GetCurrency(self.Currency):Format(10000))
    self.Textentry.textentry:SetUpdateOnType(true)
    self.Textentry.textentry:SetNumeric(true)
    self.Textentry.textentry.OnValueChange = function(pnl, text)
        local num = (BRICKS_SERVER and BRICKS_SERVER.Func and BRICKS_SERVER.Func.ParseMoney(text)) or tonumber(text)
        if (!num) then self.Textentry.Summary.icon = nil return end
        local curr = RussianRoulette:GetCurrency(self.Currency)
        local canAfford = curr:CanAfford(LocalPlayer(), num)
        if (num < RussianRoulette.Config.MinBet) then canAfford = false end
        if (num > RussianRoulette.Config.MaxBet and RussianRoulette.Config.MaxBet != 0) then canAfford = false end

        self.Textentry.Summary.icon = canAfford and matCanAfford or matCantAfford
        self.Textentry.Summary.color = canAfford and XeninUI.Theme.Green or XeninUI.Theme.Red
    end

    self.Textentry.Summary = self.Textentry:Add("Panel")
    self.Textentry.Summary:Dock(RIGHT)
    self.Textentry.Summary:DockMargin(0, 0, 0, 0)
    self.Textentry.Summary:SetWide(36)
    self.Textentry.Summary.Paint = function(pnl, w, h)
        if (pnl.icon) then
            surface.SetMaterial(pnl.icon)
            surface.SetDrawColor(pnl.color)
            surface.DrawTexturedRect(6, 6, h - 12, h - 12)
        end
    end

    self.options = {}

    self:CreateSlider("lives", RussianRoulette.i18n:get("ui.games.create.lives", nil, "Number of lives"), 1)
    if (!RussianRoulette.Config.DisableCreationAnnouncement) then
        self:CreateCheckbox("announceCreation", RussianRoulette.i18n:get("ui.games.create.announceCreation", nil, "Announce creation"), true)
    end
    if (!RussianRoulette.Config.DisableWinAnnouncement) then
        self:CreateCheckbox("announceWinner", RussianRoulette.i18n:get("ui.games.create.announceWinner", nil, "Announce winner"), true)
    end
    self:CreateSlider("timeLimit", RussianRoulette.i18n:get("ui.games.create.timeLimit.msg", nil, "Time limit"), 5)

    self.Create = self.background:Add("XeninUI.ButtonV2")
    self.Create:Dock(BOTTOM)
    self.Create:DockMargin(16, 16, 16, 16)
    self.Create:SetText(RussianRoulette.i18n:get("ui.games.create.create", nil, "Create"))
    self.Create:SetFont("RussianRoulette.Games.Button")
    self.Create:SizeToContentsY(24)
    self.Create:SetTextColor(Color(222, 222, 222))
    self.Create:SetRoundness(6)
    self.Create:SetSolidColor(XeninUI.Theme.Primary)
    self.Create:SetHoverColor(Color(65, 65, 65))
    self.Create.DoClick = function(pnl)
        if (pnl.creating) then return end

        local money =(BRICKS_SERVER and BRICKS_SERVER.Func and BRICKS_SERVER.Func.ParseMoney(self.Textentry:GetText())) or tonumber(self.Textentry:GetText())
        if (!money) then
            return DenyNotify(RussianRoulette.i18n:get("ui.games.create.invalidBet", nil, "Enter a valid bet amount!"))
        end
        money = math.abs(money)
        local curr = RussianRoulette:GetCurrency(self.Currency)
        if (!curr:CanAfford(LocalPlayer(), money)) then
            return DenyNotify(RussianRoulette.i18n:get("ui.games.create.cantAfford", nil, "You can't afford that bet!"))
        end
        if (money < RussianRoulette.Config.MinBet) then
            return DenyNotify(RussianRoulette.i18n:get("ui.games.create.minBet", {
                number = curr:Format(RussianRoulette.Config.MinBet)
            }, "The minimum bet is :number:!"))
        end
        if (money > RussianRoulette.Config.MaxBet and RussianRoulette.Config.MaxBet != 0) then
            return DenyNotify(RussianRoulette.i18n:get("ui.games.create.maxBet", {
                number = curr:Format(RussianRoulette.Config.MaxBet)
            }, "The maximum bet is :number:!"))
        end
        if (money > 4294967295) then
            return DenyNotify("The maximum bet is " .. curr:Format(4294967295))
        end
        money = math.floor(money)

        local wait = math.ceil(CREATE_COOLDOWN - (SysTime() - lastCreateAt))
        if (wait > 0) then
            return DenyNotify("Wait " .. wait .. (wait == 1 and " second" or " seconds") .. " before creating another game")
        end

        PlayClick()

        lastCreateAt = SysTime()
        pnl.creating = true

        local oldPaint = pnl.Paint
        pnl:SetText("")
        pnl.Paint = function(pnl, w, h)
            oldPaint(pnl, w, h)
            local size = h / 2
            local x = w / 2
            local y = h / 2

            XeninUI:DrawLoadingCircle(x, y, size)
        end

        timer.Simple(5, function()
            if (!IsValid(self) or !IsValid(pnl)) then return end

            pnl.creating = false
            pnl.Paint = oldPaint
            pnl:SetText(RussianRoulette.i18n:get("ui.games.create.create", nil, "Create"))
        end)

        local tbl = {}
        for i, v in pairs(self.options) do
            if (v.slider) then
                tbl[i] = math.floor((v.slider:GetMax() * v.slider.fraction)) + v.slider:GetMin()

                continue
            elseif (v.button) then
                tbl[i] = v.button.Currency

                continue
            end

            tbl[i] = v.checkbox:GetState()
        end

        net.Start("RussianRoulette.Create")
            net.WriteUInt(money, 32)
            net.WriteUInt(tbl.lives, 8)
            net.WriteBool(tobool(tbl.announceCreation))
            net.WriteBool(tobool(tbl.announceWinner))
            net.WriteUInt(tbl.timeLimit, 5)
            net.WriteString(self.Currency)
        net.SendToServer()

        hook.Add("RussianRoulette.Created", "RussianRouletteMenu", function(id)
            if (!IsValid(self)) then return end
            local rrGame = RussianRoulette.Games[id]
            if (!rrGame or rrGame.author != LocalPlayer()) then return end

            hook.Remove("RussianRoulette.Created", "RussianRouletteMenu")

            self:AlphaTo(0, 0.15, nil, function()
                self:Remove()
            end)
        end)
    end

    hook.Add("UnifiedGambling.CurrencyChanged", self, function(pnl)
        pnl:ApplyCurrency()
    end)
end

function PANEL:ApplyCurrency()
    self.Currency = ActiveCurrency()
    if (!IsValid(self.Textentry)) then return end

    self.Textentry:SetPlaceholder(RussianRoulette:GetCurrency(self.Currency):Format(10000))

    local text = self.Textentry:GetText()
    if (text and text != "") then
        self.Textentry.textentry.OnValueChange(self.Textentry.textentry, text)
    else
        self.Textentry.Summary.icon = nil
    end
end

function PANEL:OnRemove()
    hook.Remove("UnifiedGambling.CurrencyChanged", self)
end

function PANEL:CreateDropdown(id, text, defaultState)
    self.options[id] = self.background:Add("Panel")
    local panel = self.options[id]
    panel.text = panel:Add("DLabel")
    panel.text:Dock(LEFT)
    panel.text:SetText(text)
    panel.text:SetFont("RussianRoulette.Games.Create.Option")
    panel.text:SetTextColor(Color(200, 200, 200))
    panel.text:SizeToContents()

    local currency = RussianRoulette:GetCurrencies()[1]
    local realCurrency = currency
    for i, v in pairs(RussianRoulette.Currencies) do
        if (i != currency) then continue end

        realCurrency = i
        currency = v.Name or i
    end
    panel.button = panel:Add("XeninUI.ButtonV2")
    panel.button:Dock(RIGHT)
    panel.button:SetWide(110)
    panel.button:SetText(currency)
    panel.button.Currency = realCurrency
    panel.button:SetSolidColor(XeninUI.Theme.Primary)
    panel.button:SetRoundness(6)
    panel.button:SizeToContentsX(32)
    panel.button.SortChanged = function(pnl, text, currency)
        pnl:SetText(text)
        pnl:SizeToContentsX(32)
        pnl.Currency = currency
        self.Currency = currency

        self.Textentry:SetPlaceholder(RussianRoulette:GetCurrency(currency):Format(10000))

        self:InvalidateLayout()
    end
    panel.button.DoClick = function(pnl)
        local func = function(btn)
            local currency = btn:GetText()
            for i, v in pairs(RussianRoulette.Currencies) do
                if (v.Name != currency) then continue end

                currency = i
            end
            pnl:SortChanged(btn:GetText(), currency)
        end
        local hoverColor = Color(75, 75, 75)

        local panel = XeninUI:DropdownPopup(pnl:LocalToScreen(-12, -12 + pnl:GetTall()))
        panel:SetBackgroundColor(XeninUI.Theme.Navbar)
        panel:SetTextColor(Color(185, 185, 185))
        for i, v in ipairs(RussianRoulette:GetCurrencies()) do
            local currency = RussianRoulette.Currencies[v]
            if (!currency) then continue end

            panel:AddChoice(currency.Name or v, func, nil, hoverColor)
        end
    end
end

function PANEL:CreateCheckbox(id, text, defaultState)
    self.options[id] = self.background:Add("Panel")
    local panel = self.options[id]
    panel.text = panel:Add("DLabel")
    panel.text:Dock(LEFT)
    panel.text:SetText(text)
    panel.text:SetFont("RussianRoulette.Games.Create.Option")
    panel.text:SetTextColor(Color(200, 200, 200))
    panel.text:SizeToContents()

    panel.checkbox = panel:Add("XeninUI.Checkbox")
    panel.checkbox:Dock(RIGHT)
    panel.checkbox:SetWide(110)
    panel.checkbox:SetStateText(
        RussianRoulette.i18n:get("ui.games.create.no", nil, "NO"),
        RussianRoulette.i18n:get("ui.games.create.yes", nil, "YES")
    )
    panel.checkbox:SetState(defaultState, true)
end

function PANEL:CreateSlider(id, text, defaultVal)
    self.options[id] = self.background:Add("Panel")
    local panel = self.options[id]
    panel.text = panel:Add("DLabel")
    panel.text:Dock(LEFT)
    panel.text:SetText(text)
    panel.text:SetFont("RussianRoulette.Games.Create.Option")
    panel.text:SetTextColor(Color(200, 200, 200))
    panel.text:SizeToContentsY()
    panel.text:SizeToContentsX(16)

    if id == "lives" then
        panel.sliderText = panel:Add("DLabel")
        panel.sliderText:Dock(RIGHT)
        panel.sliderText:SetText(tostring(defaultVal))
        panel.sliderText:SetFont("RussianRoulette.Games.Create.Slider")
        panel.sliderText:SetTextColor(Color(200, 200, 200))
        panel.sliderText:SizeToContentsY()
        panel.sliderText:SetContentAlignment(6)
        panel.sliderText:SetWide(58)

        panel.slider = panel:Add("XeninUI.Slider")
        panel.slider:Dock(RIGHT)
        panel.slider:DockMargin(0, 0, 16, 0)
        panel.slider:SetWide(110)
        panel.slider:SetMax(RussianRoulette.Config.MaxLives - 1)
        panel.slider:SetMin(1)
        panel.slider.OnValueChanged = function(pnl, frac)
            local lives = pnl:GetMin() + math.floor(frac * pnl:GetMax())
            panel.sliderText:SetText(tostring(lives))
        end
    else
        panel.sliderText = panel:Add("DLabel")
        panel.sliderText:Dock(RIGHT)
        panel.sliderText:SetText(RussianRoulette.i18n:get("ui.games.create.timeLimit.time", { number = defaultVal }, ":number: min"))
        panel.sliderText:SetFont("RussianRoulette.Games.Create.Slider")
        panel.sliderText:SetTextColor(Color(200, 200, 200))
        panel.sliderText:SizeToContentsY()
        panel.sliderText:SetContentAlignment(6)
        panel.sliderText:SetWide(58)

        panel.slider = panel:Add("XeninUI.Slider")
        panel.slider:Dock(RIGHT)
        panel.slider:DockMargin(0, 0, 16, 0)
        panel.slider:SetWide(110)
        panel.slider:SetMax(25)
        panel.slider:SetMin(5)
        panel.slider.OnValueChanged = function(pnl, frac)
            local time = pnl:GetMin() + math.floor(frac * pnl:GetMax())
            panel.sliderText:SetText(RussianRoulette.i18n:get("ui.games.create.timeLimit.time", { number = time }, ":number: min"))
        end
    end
end

vgui.Register("RussianRoulette.Games.Create", PANEL, "XeninUI.Popup")
