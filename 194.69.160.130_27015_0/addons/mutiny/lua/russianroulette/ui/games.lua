-- oink.industries
-- lua source: addons/mutiny/lua/russianroulette/ui/games.lua

local pairs = pairs
local ipairs = ipairs

local PANEL = {}

XeninUI:CreateFont("RussianRoulette.Games.Title", 28)
XeninUI:CreateFont("RussianRoulette.Games.Button", 20)

local function ActiveCurrency()
    local Wallet = UnifiedGambling and UnifiedGambling.Wallet
    if (Wallet and Wallet.XeninCurrencyId) then
        return Wallet.XeninCurrencyId()
    end
    return "DarkRP"
end

function PANEL:Init()
    self.Title = self:Add("DLabel")
    self.Title:SetTextInset(0, 2)
    self.Title:SetFont("RussianRoulette.Games.Title")
    self.Title:SetTextColor(Color(220, 220, 220))

    self.CreateGame = self:Add("DButton")
    self.CreateGame:SetText(RussianRoulette.i18n:get("ui.games.createGame", nil, "Create game"))
    self.CreateGame:SetFont("RussianRoulette.Games.Button")
    self.CreateGame:SizeToContentsY(15)
    self.CreateGame:SizeToContentsX(48)
    self.CreateGame:SetTextColor(Color(212, 212, 212))
    self.CreateGame.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Primary)

        if pnl:IsHovered() then
            draw.RoundedBox(6, 0, 0, w, h, Color(255, 255, 255, 8))
        end
    end
    self.CreateGame.IsAtGameLimit = function(pnl)
        local gamesUp = 0
        if (RussianRoulette.Config.MaxGames != 0) then
            local currency = ActiveCurrency()
            for i, v in pairs(RussianRoulette.Games) do
                if (v.author != LocalPlayer() or v.currency != currency) then continue end

                gamesUp = gamesUp + 1
            end

            if (gamesUp >= RussianRoulette.Config.MaxGames) then
                return true
            end
        end
    end
    self.CreateGame.DoClick = function(pnl)
        if (pnl:IsAtGameLimit()) then
            return UnifiedGambling.Notify(RussianRoulette.i18n:get("ui.games.maxGamesReached", {
                number = RussianRoulette.Config.MaxGames
                }, "You can maximum have :number: games active!"),
                "error", 4, XeninUI.Theme.Red)
        end

        local panel = vgui.Create("RussianRoulette.Games.Create")
    end

    self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    self.Scroll:Dock(FILL)
    self.Scroll:DockMargin(16, 60, 16, 16)

    self.Rows = {}

    self:Populate()

    hook.Add("RussianRoulette.Created", self, function(self, id)
        self:Populate()
    end)
    hook.Add("RussianRoulette.Removed", self, function(self, id)
        self:Populate()
    end)
    hook.Add("RussianRoulette.Join.Error", self, function(self, err)
        for _, row in ipairs(self.Rows) do
            if (IsValid(row) and IsValid(row.Join) and row.Join.drawLoading) then
                row.Join.drawLoading = false
                row.Join:SetText(RussianRoulette.i18n:get("ui.games.row.join", nil, "Join"))
                row.Join:SizeToContentsX(48)
            end
        end
    end)
    hook.Add("UnifiedGambling.CurrencyChanged", self, function(self)
        self:Populate()
    end)
end

function PANEL:OnRemove()
    hook.Remove("UnifiedGambling.CurrencyChanged", self)
end

function PANEL:Populate()
    self.Rows = {}

    for i, v in pairs(self.Scroll:GetChildren()[1]:GetChildren()) do
        v:Remove()
        self.Scroll:GetChildren()[1]:GetChildren()[i] = nil
    end

    local currency = ActiveCurrency()
    local amt = 0
    for i, v in pairs(RussianRoulette.Games) do
        if (v.currency == currency) then amt = amt + 1 end
    end
    self.Title:SetText(RussianRoulette.i18n:get("ui.games.title", { games = amt }, ":games: active games"))

    for i, v in pairs(RussianRoulette.Games) do
        if (!IsValid(v.author) or v.currency != currency) then continue end
        local panel = self.Scroll:Add("RussianRoulette.Games.Row")
        self.Rows[#self.Rows + 1] = panel
        panel:Dock(TOP)
        panel:DockMargin(0, 0, 8, 8)
        panel:SetTall(80)
        panel:SetID(i)
        panel:SetInfo(v)
    end

    self:InvalidateLayout()
end

function PANEL:PerformLayout(w, h)
    self.CreateGame:SetPos(w - self.CreateGame:GetWide() - 16, 12)

    self.Title:SetPos(16, 12)
    self.Title:SizeToContents()
end

vgui.Register("RussianRoulette.Games", PANEL, "XeninUI.Panel")

