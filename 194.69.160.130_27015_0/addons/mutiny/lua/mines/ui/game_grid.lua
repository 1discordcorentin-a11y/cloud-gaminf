-- oink.industries
-- lua source: addons/mutiny/lua/mines/ui/game_grid.lua
local Sc = MutinyUI.M

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local PANEL = {}

local MineImage = Material("gambling/bomb.png", "smooth")
local GemImage = Material("gambling/diamond.png", "smooth")

local COL_TILE_IDLE = Color(50, 50, 50)
local COL_TILE_SAFE = Color(50, 200, 50)
local COL_TILE_MINE = Color(200, 50, 50)
local COL_TILE_HOVER = Color(70, 70, 70)
local COL_TILE_REVEAL = Color(50, 200, 50)

function PANEL:Init()
    self.GridSize = Mines.Config.GridSize or 25
    self.GridWidth = math.sqrt(self.GridSize)
    self.Tiles = {}
    self.GameActive = false
    self.RevealedTiles = {}
    self.MinePositions = {}
    self.BoardShown = false
    self.NextMultiplier = 1.00
    self.GridCreated = false
    self.PendingReveals = {}
    self.RevealGen = 0
    self.NextRevealAt = 0

    hook.Add("Mines.TileRevealFailed", self, self.OnTileRevealFailed)
end

function PANEL:CreateGrid()
    if self.GridCreated then return end
    self.GridCreated = true

    for i, v in pairs(self.Tiles) do
        if IsValid(v) then
            v:Remove()
        end
    end
    self.Tiles = {}

    local padding = Sc(60)
    local spacing = Sc(6)
    local gridW = self:GetWide() - (padding * 2)
    local gridH = self:GetTall() - (padding * 2)

    local tileSize = math.min(
        (gridW - (self.GridWidth - 1) * spacing) / self.GridWidth,
        (gridH - (self.GridWidth - 1) * spacing) / self.GridWidth
    )

    local totalGridSize = (tileSize * self.GridWidth) + (spacing * (self.GridWidth - 1))
    local startX = (self:GetWide() - totalGridSize) / 2
    local startY = (self:GetTall() - totalGridSize) / 2

    for i = 0, self.GridSize - 1 do
        local row = math.floor(i / self.GridWidth)
        local col = i % self.GridWidth

        local tile = self:Add("DButton")
        tile:SetText("")
        tile:SetPos(startX + col * (tileSize + spacing), startY + row * (tileSize + spacing))
        tile:SetSize(tileSize, tileSize)
        tile.Index = i
        tile.Revealed = false
        tile.IsMine = false
        tile.Unpicked = false
        tile.AnimationProgress = 0
        tile.HoverAnimation = 0

        if self.RevealedTiles[i] then
            tile.Revealed = true
            tile.AnimationProgress = 1
        end
        if self.BoardShown and !self.RevealedTiles[i] then
            tile.Revealed = true
            tile.Unpicked = true
            tile.AnimationProgress = 1
        end
        if table.HasValue(self.MinePositions, i) then
            tile.IsMine = true
            tile.Revealed = true
            tile.AnimationProgress = 1
        end

        tile.Paint = function(pnl, w, h)
            if pnl.Revealed then
                local base = pnl.IsMine and COL_TILE_MINE or COL_TILE_SAFE
                local alpha = 255 * pnl.AnimationProgress * (pnl.Unpicked and 0.45 or 1)

                COL_TILE_REVEAL.r = base.r
                COL_TILE_REVEAL.g = base.g
                COL_TILE_REVEAL.b = base.b
                COL_TILE_REVEAL.a = alpha

                XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, COL_TILE_REVEAL)

                local iconSize = math.min(w, h) * 0.6
                local iconX = (w - iconSize) / 2
                local iconY = (h - iconSize) / 2

                surface.SetDrawColor(255, 255, 255, alpha)

                if pnl.IsMine then
                    surface.SetMaterial(MineImage)
                else
                    surface.SetMaterial(GemImage)
                end

                surface.DrawTexturedRect(iconX, iconY, iconSize, iconSize)
            else
                local color = COL_TILE_IDLE

                if pnl:IsHovered() and self.GameActive and !self.RevealedTiles[pnl.Index] and !self.PendingReveals[pnl.Index] then
                    local shade = 70 + pnl.HoverAnimation * 30
                    COL_TILE_HOVER.r = shade
                    COL_TILE_HOVER.g = shade
                    COL_TILE_HOVER.b = shade
                    color = COL_TILE_HOVER
                end

                XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, color)
            end
        end

        tile.Think = function(pnl)
            if pnl.Revealed and pnl.AnimationProgress < 1 then
                pnl.AnimationProgress = math.min(1, pnl.AnimationProgress + FrameTime() * 4)
            end

            if pnl:IsHovered() and self.GameActive and !self.RevealedTiles[pnl.Index] and !self.PendingReveals[pnl.Index] then
                pnl.HoverAnimation = math.min(1, pnl.HoverAnimation + FrameTime() * 5)
            else
                pnl.HoverAnimation = math.max(0, pnl.HoverAnimation - FrameTime() * 5)
            end
        end

        tile.DoClick = function(pnl)
            if !self.GameActive then return end
            if self.RevealedTiles[pnl.Index] then return end
            if next(self.PendingReveals) then return end
            if CurTime() < self.NextRevealAt then return end

            self.NextRevealAt = CurTime() + 0.3
            self.PendingReveals[pnl.Index] = true

            net.Start("Mines.RevealTile")
                net.WriteUInt(pnl.Index, 8)
            net.SendToServer()
        end

        self.Tiles[i] = tile
    end
end

function PANEL:OnSizeChanged(w, h)
    if self.GridCreated then
        self.GridCreated = false
        timer.Simple(0.01, function()
            if IsValid(self) then
                self:CreateGrid()
            end
        end)
    end
end

function PANEL:Think()
    if !self.GridCreated and self:GetWide() > 0 and self:GetTall() > 0 then
        self:CreateGrid()
    end
end

function PANEL:ProcessTileReveal(tileIndex, data)
    self.PendingReveals[tileIndex] = nil
    self.RevealedTiles[tileIndex] = true

    if self.Tiles[tileIndex] and IsValid(self.Tiles[tileIndex]) then
        self.Tiles[tileIndex].Revealed = true
        self.Tiles[tileIndex].IsMine = data.isMine
        self.Tiles[tileIndex].Unpicked = false
        self.Tiles[tileIndex].AnimationProgress = 0
    end
end

function PANEL:OnTileRevealFailed(error)
    self.PendingReveals = {}
end

function PANEL:StartGame(mineCount)
    self.GameActive = true
    self.RevealedTiles = {}
    self.MinePositions = {}
    self.BoardShown = false
    self.MineCount = mineCount
    self.PendingReveals = {}
    self.RevealGen = self.RevealGen + 1

    for i, tile in pairs(self.Tiles) do
        if IsValid(tile) then
            tile.Revealed = false
            tile.IsMine = false
            tile.Unpicked = false
            tile.AnimationProgress = 0
        end
    end
end

function PANEL:RestoreGame(mineCount, revealedTiles, tilesRevealed)
    self.GameActive = true
    self.RevealedTiles = revealedTiles
    self.MinePositions = {}
    self.BoardShown = false
    self.MineCount = mineCount
    self.PendingReveals = {}
    self.RevealGen = self.RevealGen + 1

    for i, tile in pairs(self.Tiles) do
        if IsValid(tile) then
            tile.Unpicked = false
            if revealedTiles[i] then
                tile.Revealed = true
                tile.IsMine = false
                tile.AnimationProgress = 1
            else
                tile.Revealed = false
                tile.IsMine = false
                tile.AnimationProgress = 0
            end
        end
    end
end

function PANEL:RevealMines(mines)
    self.GameActive = false
    self.MinePositions = mines
    self.BoardShown = true
    self.PendingReveals = {}

    local gen = self.RevealGen
    local delay = 0.05

    for _, minePos in ipairs(mines) do
        local tile = self.Tiles[minePos]
        if tile and IsValid(tile) then
            tile.IsMine = true
            if !tile.Revealed then
                tile.Unpicked = true
                timer.Simple(delay, function()
                    if !IsValid(self) or !IsValid(tile) then return end
                    if self.RevealGen != gen then return end

                    tile.Revealed = true
                    tile.AnimationProgress = 0
                end)
                delay = delay + 0.05
            end
        end
    end

    for i, tile in pairs(self.Tiles) do
        if IsValid(tile) and !tile.Revealed and !tile.IsMine then
            tile.Unpicked = true
            timer.Simple(0.05, function()
                if !IsValid(self) or !IsValid(tile) then return end
                if self.RevealGen != gen then return end

                tile.Revealed = true
                tile.AnimationProgress = 0
            end)
        end
    end
end

function PANEL:GameWon(mines)
    self:RevealMines(mines)
end

function PANEL:SetNextMultiplier(mult)
    self.NextMultiplier = mult
end

function PANEL:GetNextMultiplier()
    return self.NextMultiplier
end

function PANEL:Paint(w, h)
    XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Navbar)
end

vgui.Register("Mines.GameGrid", PANEL)
