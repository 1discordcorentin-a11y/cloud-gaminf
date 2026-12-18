-- oink.industries
-- lua source: addons/mutiny/lua/keno/ui/game_grid.lua
local Sc = MutinyUI.M
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs
local cvCasinoMute = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)

local function CreateFonts()
    XeninUI:CreateFont("Keno.Tile", Sc(24))
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "Keno.Grid.Fonts", CreateFonts)

local GemImage = Material("gambling/diamond.png", "smooth")

local ACCENT   = Color(158, 53, 210)
local GREEN    = Color(46, 204, 113)
local TEXT     = Color(236, 240, 250)
local IDLE     = Color(54, 55, 60)
local HOVER    = Color(72, 73, 80)
local DRAWN    = Color(92, 95, 104)
local DRAWNTXT = Color(220, 225, 234)

local function shade(c, d)
    return Color(math.Clamp(c.r + d, 0, 255), math.Clamp(c.g + d, 0, 255), math.Clamp(c.b + d, 0, 255))
end

local EDGE = {[ACCENT] = shade(ACCENT, -20), [GREEN] = shade(GREEN, -20), [IDLE] = shade(IDLE, -20), [DRAWN] = shade(DRAWN, -20)}

local nextCoinSnd = 0
local nextDenySnd = 0

local function sndMatch(hits)
    if cvCasinoMute:GetBool() or RealTime() < nextCoinSnd then return end
    nextCoinSnd = RealTime() + 0.3
    UnifiedGambling.Audio.EmitSound(LocalPlayer(), "ambient/levels/labs/coinslot1.wav", 75, math.min(100 + hits * 5, 150), 0.4, CHAN_STATIC)
end

local function sndDeny()
    if cvCasinoMute:GetBool() or RealTime() < nextDenySnd then return end
    nextDenySnd = RealTime() + 0.35
    UnifiedGambling.Audio.PlaySound("buttons/button10.wav")
end

local function easeOutCubic(t)
    return 1 - math.pow(1 - t, 3)
end

local PANEL = {}

function PANEL:Init()
    self.Cols = 8
    self.Rows = 5
    self.Size = (Keno.Config and Keno.Config.GridSize) or 40
    self.MaxPicks = (Keno.Config and Keno.Config.MaxPicks) or 10

    self.Tiles = {}
    self.Selected = {}
    self.SelectedCount = 0
    self.GridCreated = false

    self.Locked = false
    self.ResultActive = false
    self.Drawing = false
    self.DrawnOrder = {}
    self.Drawn = {}
    self.Revealed = {}
    self.PickSnapshot = {}
    self.RevealIndex = 0
    self.NextRevealTime = 0
    self.RevealHits = 0
end

function PANEL:CanSelectMore()
    return self.SelectedCount < self.MaxPicks
end

function PANEL:GetSelectedList()
    local list = {}
    for num in pairs(self.Selected) do
        list[#list + 1] = num
    end
    table.sort(list)
    return list
end

function PANEL:NotifyChange()
    if self.OnSelectionChanged then
        self:OnSelectionChanged(self.SelectedCount)
    end
end

function PANEL:ToggleTile(num)
    if self.Locked then return end
    if self.ResultActive then
        self:ClearResults()
    end

    if self.Selected[num] then
        self.Selected[num] = nil
        self.SelectedCount = self.SelectedCount - 1
    else
        if not self:CanSelectMore() then
            sndDeny()
            return
        end
        self.Selected[num] = true
        self.SelectedCount = self.SelectedCount + 1
        local tile = self.Tiles[num]
        if IsValid(tile) then tile.Squash = 1 end
    end

    self:NotifyChange()
end

function PANEL:ClearSelection()
    if self.Locked then return end
    self:ClearResults()
    self.Selected = {}
    self.SelectedCount = 0
    self:NotifyChange()
end

function PANEL:AutoPick(count)
    if self.Locked then return end
    self:ClearResults()

    count = math.Clamp(count or self.MaxPicks, 1, self.MaxPicks)

    local pool = {}
    for i = 1, self.Size do pool[i] = i end
    for i = self.Size, 2, -1 do
        local j = math.random(1, i)
        pool[i], pool[j] = pool[j], pool[i]
    end

    self.Selected = {}
    self.SelectedCount = 0
    for i = 1, count do
        self.Selected[pool[i]] = true
        self.SelectedCount = self.SelectedCount + 1
        local tile = self.Tiles[pool[i]]
        if IsValid(tile) then tile.Squash = 1 end
    end

    self:NotifyChange()
end

function PANEL:SetLocked(state)
    self.Locked = state
end

function PANEL:ClearResults()
    self.ResultActive = false
    self.Drawing = false
    self.DrawnOrder = {}
    self.Drawn = {}
    self.Revealed = {}
    self.PickSnapshot = {}
    self.RevealIndex = 0
    self.RevealHits = 0

    for _, tile in pairs(self.Tiles) do
        if IsValid(tile) then tile.HitAnim = 0 tile.RevealPop = 0 end
    end
end

function PANEL:PlayDraw(picks, drawn, hits)
    self.ResultActive = true
    self.Drawing = true
    self.Drawn = {}
    self.Revealed = {}
    self.PickSnapshot = {}
    self.DrawnOrder = drawn or {}
    self.RevealIndex = 0
    self.RevealHits = 0
    self.NextRevealTime = CurTime()
    self.LastThinkAt = CurTime()

    for _, p in ipairs(picks or {}) do
        self.PickSnapshot[p] = true
    end
    for _, d in ipairs(self.DrawnOrder) do
        self.Drawn[d] = true
    end

    for _, tile in pairs(self.Tiles) do
        if IsValid(tile) then tile.HitAnim = 0 tile.RevealPop = 0 end
    end
end

function PANEL:CreateGrid()
    for _, v in pairs(self.Tiles) do
        if IsValid(v) then v:Remove() end
    end
    self.Tiles = {}

    local spacing = Sc(8)
    local padX, padY = Sc(18), Sc(18)
    local availW = self:GetWide() - padX * 2
    local availH = self:GetTall() - padY * 2

    local tileSize = math.min(
        (availW - (self.Cols - 1) * spacing) / self.Cols,
        (availH - (self.Rows - 1) * spacing) / self.Rows
    )
    tileSize = math.floor(tileSize)
    if tileSize < 8 then return end

    local totalW = tileSize * self.Cols + spacing * (self.Cols - 1)
    local totalH = tileSize * self.Rows + spacing * (self.Rows - 1)
    local startX = (self:GetWide() - totalW) / 2
    local startY = (self:GetTall() - totalH) / 2

    self.GridCreated = true

    for i = 0, self.Size - 1 do
        local row = math.floor(i / self.Cols)
        local col = i % self.Cols
        local num = i + 1

        local tile = self:Add("DButton")
        tile:SetText("")
        tile:SetPos(startX + col * (tileSize + spacing), startY + row * (tileSize + spacing))
        tile:SetSize(tileSize, tileSize)
        tile.Number = num
        tile.HoverAnim = 0
        tile.HoverFace = Color(IDLE.r, IDLE.g, IDLE.b)
        tile.HoverEdge = Color(IDLE.r, IDLE.g, IDLE.b)
        tile.HitAnim = 0
        tile.Squash = 0
        tile.RevealPop = 0

        tile.Think = function(pnl)
            local hovered = pnl:IsHovered() and not self.Locked and not self.ResultActive
                and (self.Selected[pnl.Number] or self:CanSelectMore())
            if hovered then
                pnl.HoverAnim = math.min(1, pnl.HoverAnim + FrameTime() * 8)
            else
                pnl.HoverAnim = math.max(0, pnl.HoverAnim - FrameTime() * 8)
            end

            if pnl.Squash > 0 then
                pnl.Squash = math.max(0, pnl.Squash - FrameTime() * 5)
            end

            if pnl.RevealPop > 0 then
                pnl.RevealPop = math.max(0, pnl.RevealPop - FrameTime() * 4)
            end

            if self.ResultActive and self.Revealed[pnl.Number] and pnl.HitAnim < 1 then
                pnl.HitAnim = math.min(1, pnl.HitAnim + FrameTime() * 6)
            end
        end

        tile.Paint = function(pnl, w, h)
            local num = pnl.Number
            local selected = self.Selected[num]
            local revealed = self.ResultActive and self.Revealed[num]
            local isPick = self.PickSnapshot[num]
            local isDrawn = self.Drawn[num]

            local scale = 1 - pnl.Squash * 0.06 - pnl.RevealPop * 0.12
            local bw, bh = w * scale, h * scale
            local bx, by = (w - bw) / 2, (h - bh) / 2
            local r = math.max(6, math.Round(bw * 0.16))
            local cx, cy = w / 2, h / 2

            local face = IDLE
            local edge
            local numColor = TEXT
            local hit = false

            if revealed and isPick and isDrawn then
                face = GREEN
                hit = true
            elseif revealed and isDrawn then
                face = DRAWN
                numColor = DRAWNTXT
            elseif selected then
                face = ACCENT
            elseif pnl.HoverAnim > 0 then
                local ha = pnl.HoverAnim
                face, edge = pnl.HoverFace, pnl.HoverEdge
                face.r, face.g, face.b = Lerp(ha, IDLE.r, HOVER.r), Lerp(ha, IDLE.g, HOVER.g), Lerp(ha, IDLE.b, HOVER.b)
                edge.r, edge.g, edge.b = math.Clamp(face.r - 20, 0, 255), math.Clamp(face.g - 20, 0, 255), math.Clamp(face.b - 20, 0, 255)
            end

            local lift = math.max(2, math.Round(bh * 0.045))
            draw.RoundedBox(r, bx, by, bw, bh, edge or EDGE[face])
            draw.RoundedBox(r, bx, by, bw, bh - lift, face)

            local fcy = by + (bh - lift) / 2

            if hit then
                local gs = bw * 0.58 * easeOutCubic(pnl.HitAnim)
                if gs > 1 then
                    surface.SetDrawColor(255, 255, 255, 255 * math.min(1, pnl.HitAnim * 1.6))
                    surface.SetMaterial(GemImage)
                    surface.DrawTexturedRect(cx - gs / 2, fcy - gs / 2, gs, gs)
                end
            else
                draw.SimpleText(num, "Keno.Tile", cx, fcy, numColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end

        tile.DoClick = function(pnl)
            self:ToggleTile(pnl.Number)
        end

        self.Tiles[num] = tile
    end
end

function PANEL:Think()
    if not self.GridCreated and self:GetWide() > 0 and self:GetTall() > 0 then
        self:CreateGrid()
    end

    local thinkGap = CurTime() - (self.LastThinkAt or CurTime())
    self.LastThinkAt = CurTime()

    if self.Drawing and thinkGap > 0.4 then
        for i = self.RevealIndex + 1, #self.DrawnOrder do
            local num = self.DrawnOrder[i]
            self.Revealed[num] = true
            local tile = self.Tiles[num]
            if IsValid(tile) then
                tile.HitAnim = 1
                tile.RevealPop = 0
            end
        end
        self.RevealIndex = #self.DrawnOrder
        self.Drawing = false
        self.Locked = false
        if self.OnDrawComplete then
            self:OnDrawComplete(true)
        end
        return
    end

    if self.Drawing and CurTime() >= self.NextRevealTime then
        if self.RevealIndex < #self.DrawnOrder then
            self.RevealIndex = self.RevealIndex + 1
            local num = self.DrawnOrder[self.RevealIndex]
            self.Revealed[num] = true
            if self.PickSnapshot[num] then
                self.RevealHits = (self.RevealHits or 0) + 1
                sndMatch(self.RevealHits)
            end
            local tile = self.Tiles[num]
            if IsValid(tile) then
                tile.HitAnim = 0
                tile.RevealPop = 1
            end
            self.NextRevealTime = CurTime() + 0.12

            if self.RevealIndex >= #self.DrawnOrder then
                self.Drawing = false
                self.Locked = false
                if self.OnDrawComplete then
                    self:OnDrawComplete()
                end
            end
        end
    end
end

function PANEL:OnSizeChanged(w, h)
    if self.GridCreated then
        timer.Simple(0.01, function()
            if IsValid(self) then
                self:CreateGrid()
            end
        end)
    end
end

function PANEL:Paint(w, h)
    XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Background)
end

vgui.Register("Keno.Grid", PANEL, "Panel")

