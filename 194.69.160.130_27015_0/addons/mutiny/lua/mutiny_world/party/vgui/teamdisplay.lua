-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/vgui/teamdisplay.lua
local IsValid = IsValid
local pairs = pairs
local FrameTime = FrameTime
local Lerp = Lerp
local math_Approach = math.Approach
local math_max = math.max
local math_Round = math.Round
local ScrH = ScrH

local fonts = {}

local PANEL = {}

AccessorFunc(PANEL, "players", "Players")

function PANEL:Init()
    self.player_panels = {}
    self.collapsed = false
    self.animProgress = 0

    self.toggleButton = vgui.Create("DButton")
    self.toggleButton:SetText("")
    self.toggleButton:SetZPos(100)
    self.toggleButton.DoClick = function()
        self:ToggleCollapse()
    end

    self.toggleButton.Paint = function(s, w, h)
        draw.SimpleText(self.collapsed and "▶" or "◀", self.nickFont, w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self:ApplyHUDLayout(0, 0, 1)
end

function PANEL:ApplyHUDLayout(x, y, scale)
    local unit = MutinyHUD.DesignScale() * scale

    local targetWidth = math_Round(225 * unit)
    local rowHeight = math_Round(48 * unit)
    local rowGap = math_Round(8 * unit)
    local sizeChanged = self.unit ~= unit
    local fontSize = math_max(1, math_Round(22 * unit))
    if not fonts[fontSize] then
        fonts[fontSize] = "PARTY.TeamDisplay.ScaledNick." .. fontSize
        PARTY.Funcs:CreateFont(fonts[fontSize], fontSize)
    end

    self.unit = unit
    self.nickFont = fonts[fontSize]
    self.hudX = x
    self.hudY = y
    self.hudScale = scale
    self.targetWidth = targetWidth
    self.rowHeight = rowHeight
    self.rowGap = rowGap
    self.buttonSize = 24 * unit
    self.buttonInset = 28 * unit
    self.buttonPad = 4 * unit

    self:SetWide(self.targetWidth)
    self:SetTall(ScrH())

    if IsValid(self.toggleButton) then
        self.toggleButton:SetSize(math_Round(self.buttonSize), math_Round(self.buttonSize))
    end

    if sizeChanged then
        for _, pnl in pairs(self.player_panels) do
            if IsValid(pnl) then
                pnl:DockMargin(0, 0, 0, rowGap)
                pnl:SetSize(targetWidth, rowHeight)
                pnl:ApplyHUDScale(unit, self.nickFont)
            end
        end
        self:InvalidateLayout(true)
    end
end

function PANEL:Rebuild()
    self.rebuildAt = nil

    if not self:GetPlayers() then return end

    for k, pnl in pairs(self.player_panels) do
        if IsValid(pnl) then
            pnl:Remove()
        end
    end

    self.player_panels = {}
    self:PostInit()
end

function PANEL:PostInit()
    for k, player in pairs(self:GetPlayers()) do
        if IsValid(player) then
            local pnl = self:Add("PARTY.TeamDisplay.Row")
            pnl:Dock(TOP)
            pnl:DockMargin(0, 0, 0, math_Round(self.rowGap))
            pnl:SetSize(self:GetWide(), math_Round(self.rowHeight))
            pnl:SetPlayer(player)
            pnl:SetDead(false)
            pnl:ApplyHUDScale(self.unit, self.nickFont)
            pnl:PostInit()

            self.player_panels[k] = pnl
        end
    end

    self:InvalidateLayout(true)
end

function PANEL:ToggleCollapse()
    self.collapsed = not self.collapsed
end

function PANEL:UpdateVisibility()
    local visible = not self.hudHidden and GetConVar("party_disable_hud"):GetBool()
    self:SetVisible(visible)
    if IsValid(self.toggleButton) then
        self.toggleButton:SetVisible(visible)
    end
end

function PANEL:Think()

    if self.collapsed then
        self.animProgress = math_Approach(self.animProgress, 1, FrameTime() * 3)
    else
        self.animProgress = math_Approach(self.animProgress, 0, FrameTime() * 3)
    end

    local baseX = self.hudX
    local targetX = Lerp(self.animProgress, baseX, -self.targetWidth - 60 * self.unit - 1)
    self:SetPos(targetX, self.hudY)

    local rowsCollapsed = self.animProgress >= 1
    if self.rowsCollapsed ~= rowsCollapsed then
        self.rowsCollapsed = rowsCollapsed
        for _, pnl in pairs(self.player_panels) do
            if IsValid(pnl) then pnl:UpdateVisibility() end
        end
    end

    if IsValid(self.toggleButton) then
        self.toggleButton:SetPos(math_max(self.buttonPad, self.x + self.targetWidth - self.buttonInset), self.y + self.buttonPad)
    end
end

function PANEL:SetPlayerDead(p)
    local pnl = self.player_panels[p]
    if pnl then
        pnl:SetDead(true)
    end
end

function PANEL:OnRemove()
    if IsValid(self.toggleButton) then
        self.toggleButton:Remove()
    end
end

function PANEL:Paint(w, h)

end

vgui.Register("PARTY.TeamDisplay", PANEL, "Panel")

cvars.AddChangeCallback("party_disable_hud", function()
    local ply = LocalPlayer()
    if IsValid(ply) and IsValid(ply.partyTeamDisplay) then
        ply.partyTeamDisplay:UpdateVisibility()
    end
end, "PARTY.TeamDisplay.Visibility")

