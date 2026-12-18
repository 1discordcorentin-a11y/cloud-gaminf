-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/vgui/bricks_server_dvscrollbar.lua
local math_Clamp = math.Clamp
local math_max = math.max
local draw_RoundedBox = draw.RoundedBox

local length = 0.3
local ease = 0.25
local amount = 50

local PANEL = {}

function PANEL:Init()
    self.Offset = 0
    self.Scroll = 0
    self.CanvasSize = 1
    self.BarSize = 1
    self.cornerRadius = 5
    self.Old_Pos = nil
    self.Old_Sign = nil
    self.tScroll = 0
    self.newerT = 0

    self.btnGrip = vgui.Create("DScrollBarGrip", self)
    local Alpha = 0
    self.btnGrip.Paint = function(self2, w, h)
        if h >= self.BarSize - 1 then return end

        if self2:IsHovered() then
            Alpha = math.Clamp(Alpha + 10, 0, 100)
        else
            Alpha = math.Clamp(Alpha - 10, 0, 100)
        end

        if self.roundedBoxEx then
            draw.RoundedBoxEx(self.cornerRadius, 0, 0, w, h, (self.barColor or BRICKS_SERVER.Func.GetTheme(3)), self.roundTopLeft, self.roundTopRight, self.roundBottomLeft, self.roundBottomRight)
        else
            draw.RoundedBox(self.cornerRadius, 0, 0, w, h, (self.barColor or BRICKS_SERVER.Func.GetTheme(3)))
        end

        surface.SetAlphaMultiplier(Alpha / 255)
        if self.roundedBoxEx then
            draw.RoundedBoxEx(self.cornerRadius, 0, 0, w, h, (self.barDownColor or BRICKS_SERVER.Func.GetTheme(2)), self.roundTopLeft, self.roundTopRight, self.roundBottomLeft, self.roundBottomRight)
        else
            draw.RoundedBox(self.cornerRadius, 0, 0, w, h, (self.barDownColor or BRICKS_SERVER.Func.GetTheme(2)))
        end
        surface.SetAlphaMultiplier(1)
    end

    self:SetSize(10, 15)
    self:SetEnabled(true)
end

function PANEL:SetRoundedCorners(roundTopLeft, roundTopRight, roundBottomLeft, roundBottomRight)
    self.roundedBoxEx = true
    self.roundTopLeft, self.roundTopRight, self.roundBottomLeft, self.roundBottomRight = roundTopLeft, roundTopRight, roundBottomLeft, roundBottomRight
end

function PANEL:SetRounded(cornerRadius)
    self.cornerRadius = cornerRadius
end

function PANEL:SetEnabled(b)
    if not b then
        self.Offset = 0
        self:SetScroll(0)
        self.HasChanged = true
    end

    self:SetMouseInputEnabled(b)
    self:SetVisible(b)

    if self.Enabled ~= b then
        self:GetParent():InvalidateLayout()

        if self:GetParent().OnScrollbarAppear then
            self:GetParent():OnScrollbarAppear()
        end
    end

    self.Enabled = b
end

function PANEL:Value()
    return self.Pos
end

function PANEL:BarScale()
    if self.BarSize == 0 then return 1 end
    return self.BarSize / (self.CanvasSize + self.BarSize)
end

function PANEL:SetUp(_barsize_, _canvassize_)
    self.BarSize = _barsize_
    self.CanvasSize = math.max(_canvassize_ - _barsize_, 1)
    self:InvalidateLayout()
end

function PANEL:OnMouseWheeled(dlta)
    if not self:IsVisible() then return false end

    if self.btnGrip:GetTall() >= self.BarSize - 1 then return end

    return self:AddScroll(dlta * -2)
end

local function sign(num)
    return num > 0
end

function PANEL:AddScroll(dlta)
    self.Old_Pos = nil
    self.Old_Sign = nil
    local OldScroll = self:GetScroll()

    dlta = dlta * amount

    local anim = self:NewAnimation(length, 0, ease)
    anim.StartPos = OldScroll
    anim.TargetPos = OldScroll + dlta + self.tScroll
    self.tScroll = self.tScroll + dlta

    local ctime = RealTime()
    local doing_scroll = true
    self.newerT = ctime

    anim.Think = function(anim, pnl, fraction)
        local nowpos = Lerp(fraction, anim.StartPos, anim.TargetPos)
        if ctime == self.newerT then
            self:SetScroll(nowpos)
            self.tScroll = self.tScroll - (self.tScroll * fraction)
        end
        if doing_scroll then
            self.Old_Sign = sign(dlta)
            self.Old_Pos = nowpos
        end
        if ctime ~= self.newerT then doing_scroll = false end
    end

    return math.Clamp(self:GetScroll() + self.tScroll, 0, self.CanvasSize) ~= self:GetScroll()
end

function PANEL:SetScroll(scrll)
    if not self.Enabled then self.Scroll = 0 return end

    self.Scroll = math.Clamp(scrll, 0, self.CanvasSize)
    self:InvalidateLayout()

    local func = self:GetParent().OnVScroll
    if func then
        func(self:GetParent(), self:GetOffset())
    else
        self:GetParent():InvalidateLayout()
    end
end

function PANEL:GetScroll()
    if not self.Enabled then self.Scroll = 0 end
    return self.Scroll
end

function PANEL:GetOffset()
    if not self.Enabled then return 0 end
    return self.Scroll * -1
end

function PANEL:Think()
end

function PANEL:Paint(w, h)
    if self.roundedBoxEx then
        draw.RoundedBoxEx(self.cornerRadius, 0, 0, w, h, (self.backColor or BRICKS_SERVER.Func.GetTheme(2)), self.roundTopLeft, self.roundTopRight, self.roundBottomLeft, self.roundBottomRight)
    else
        draw.RoundedBox(self.cornerRadius, 0, 0, w, h, (self.backColor or BRICKS_SERVER.Func.GetTheme(2)))
    end
end

function PANEL:OnMousePressed()
    local x, y = self:CursorPos()

    local PageSize = self.BarSize

    if y > self.btnGrip.y then
        self:SetScroll(self:GetScroll() + PageSize)
    else
        self:SetScroll(self:GetScroll() - PageSize)
    end
end

function PANEL:OnMouseReleased()
    self.Dragging = false
    self.DraggingCanvas = nil
    self:MouseCapture(false)

    self.btnGrip.Depressed = false
end

function PANEL:OnCursorMoved(x, y)
    if not self.Enabled then return end
    if not self.Dragging then return end

    local x, y = self:ScreenToLocal(0, gui.MouseY())

    y = y - self.HoldPos

    local TrackSize = self:GetTall() - self.btnGrip:GetTall()

    y = y / TrackSize

    self:SetScroll(y * self.CanvasSize)
end

function PANEL:Grip()
    if not self.Enabled then return end
    if self.BarSize == 0 then return end

    self:MouseCapture(true)
    self.Dragging = true

    local x, y = self.btnGrip:ScreenToLocal(0, gui.MouseY())
    self.HoldPos = y

    self.btnGrip.Depressed = true
end

function PANEL:PerformLayout()
    local Wide = self:GetWide()
    local Scroll = self:GetScroll() / self.CanvasSize
    local BarSize = math.max(self:BarScale() * (self:GetTall()), 10)
    local Track = self:GetTall() - BarSize
    Track = Track + 1

    Scroll = Scroll * Track

    self.btnGrip:SetPos(0, Scroll)
    self.btnGrip:SetSize(Wide, BarSize)
end

derma.DefineControl("bricks_server_dvscrollbar", "A Scrollbar with Smooth Scrolling", PANEL, "Panel")

