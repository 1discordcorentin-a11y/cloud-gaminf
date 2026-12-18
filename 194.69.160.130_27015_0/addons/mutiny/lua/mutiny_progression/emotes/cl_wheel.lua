-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/emotes/cl_wheel.lua
local E = MUTINY_EMOTES
E.UIRevision = 7

local GREEN_UP = Color(60, 220, 128)
local RAISED_UP = Color(56, 56, 56)
local LIFTED = Color(58, 58, 58)
local WHITE = Color(255, 255, 255)
local BODY = Color(220, 220, 220)
local MUTED = Color(150, 150, 150)
local FAINT = Color(105, 105, 105)
local CLEAR = Color(0, 0, 0, 0)
local DROPDOWN_HOVER = Color(70, 70, 70)

local ORDER = {"Uncommon", "Rare", "Epic", "Legendary", "Glitched", "Mythical"}
local RANK = {}
for index, name in ipairs(ORDER) do RANK[name] = index end
local SLOT_TEXT = {}
for slot = 1, E.Slots do SLOT_TEXT[slot] = tostring(slot) end
local EMPTY_LINES, IDLE_LINES = {"Empty slot"}, {"Your emotes"}
local SECTOR_HOT, PILL, PILL_UP, TINT = 63, 49, 56, .28
local PILL_FILL = Color(PILL, PILL, PILL)

local RING, RING_X, RING_Y = 268, 1.07, .93
local CARD_W, CARD_H, CENTRE_W, CENTRE_H = 140, 122, 196, 128
local SPAN_W, SPAN_H = RING * RING_X * 2 + CARD_W, RING * RING_Y * 2 + CARD_H
local UX, UY = {}, {}
for slot = 1, E.Slots do
    local angle = math.rad(-90 + (slot - 1) * 360 / E.Slots)
    UX[slot], UY[slot] = math.cos(angle), math.sin(angle)
end

local function scale() return math.max(ScrH() / 1080, .8) end
local function S(n) return math.Round(n * scale()) end
local fonts = {}
local function font(n, scale)
    local size = math.Clamp(math.Round(n * scale), 12, 100)
    local name = fonts[size]
    if not name then
        name = "JobCreator:" .. size
        XeninUI:CreateFont(name, size)
        fonts[size] = name
    end
    return name
end
local function jf(n) return font(n, scale()) end
E.UIFont = jf

local function fontHeight(name)
    surface.SetFont(name)
    local _, h = surface.GetTextSize("Ag")
    return h
end

local rarityColours, rainbow, rainbowFrame = {}, Color(255, 255, 255), -1
local function paletteColour(value)
    if istable(value) and value.r then return value end
    if istable(value) and istable(value[1]) and value[1].r then return value[1] end
end
local function rarityColour(name)
    local cached = rarityColours[name]
    if cached == nil then
        local func = BRICKS_SERVER and BRICKS_SERVER.Func
        local info = func and func.GetRarityInfo and func.GetRarityInfo(name)
        if not info or info[1] ~= name then return BODY end
        if info[2] == "Rainbow" then cached = false else cached = paletteColour(info[3]) or BODY end
        rarityColours[name] = cached
    end
    if cached then return cached end
    local frame = FrameNumber()
    if rainbowFrame ~= frame then
        rainbowFrame = frame
        local hue = (RealTime() * .6) % 6
        local sector = math.floor(hue)
        local f = hue - sector
        local r, g, b
        if sector == 0 then r, g, b = 1, f, 0
        elseif sector == 1 then r, g, b = 1 - f, 1, 0
        elseif sector == 2 then r, g, b = 0, 1, f
        elseif sector == 3 then r, g, b = 0, 1 - f, 1
        elseif sector == 4 then r, g, b = f, 0, 1
        else r, g, b = 1, 0, 1 - f end
        rainbow.r, rainbow.g, rainbow.b = 115 + r * 140, 115 + g * 140, 115 + b * 140
    end
    return rainbow
end
E.RarityColour = rarityColour
hook.Add("BRS.Hooks.ConfigReceived", "MutinyEmotes.Rarity", function() rarityColours = {} end)

local Fit = MutinyUI.Fit

local function wrap(text, name, width, limit)
    surface.SetFont(name)
    local out, line = {}, ""
    for word in string.gmatch(text, "%S+") do
        local candidate = line == "" and word or line .. " " .. word
        if surface.GetTextSize(candidate) <= width then
            line = candidate
        else
            if line ~= "" then out[#out + 1] = line end
            while #out < limit - 1 and surface.GetTextSize(word) > width do
                local cut = math.ceil(#word * .5)
                while cut > 1 and surface.GetTextSize(string.sub(word, 1, cut)) > width do cut = cut - 1 end
                if surface.GetTextSize(string.sub(word, cut + 1)) > width then
                    cut = #word - 1
                    while cut > 1 and surface.GetTextSize(string.sub(word, 1, cut)) > width do cut = cut - 1 end
                end
                out[#out + 1], word = string.sub(word, 1, cut), string.sub(word, cut + 1)
            end
            line = word
        end
    end
    if line ~= "" then out[#out + 1] = line end
    if #out > limit then
        local rest = table.concat(out, " ", limit)
        for index = #out, limit, -1 do out[index] = nil end
        out[limit] = rest
    end
    for index = 1, #out do out[index] = Fit(out[index], name, width, true) end
    return out
end

local lowerNames = {}
local function lowerName(entry)
    local value = lowerNames[entry.id]
    if not value then value = string.lower(entry.name) lowerNames[entry.id] = value end
    return value
end

local function sortRows(a, b)
    local ra, rb = RANK[a.rarity] or 0, RANK[b.rarity] or 0
    if ra ~= rb then return ra > rb end
    return a.name < b.name
end

local ARC = 8
local MASK, ARC_COS, ARC_SIN = {}, {}, {}
for index = 1, ARC * 2 + 4 do MASK[index] = {x = 0, y = 0} end
for side = 0, 1 do
    for step = 0, ARC do
        local angle = math.pi * (1 + side * .5 + step / ARC * .5)
        local index = side * (ARC + 1) + step + 1
        ARC_COS[index], ARC_SIN[index] = math.cos(angle), math.sin(angle)
    end
end

local function shape(x, y, w, h, radius)
    for index = 1, ARC * 2 + 2 do
        local point = MASK[index]
        point.x = (index > ARC + 1 and x + w - radius or x + radius) + ARC_COS[index] * radius
        point.y = y + radius + ARC_SIN[index] * radius
    end
    MASK[ARC * 2 + 3].x, MASK[ARC * 2 + 3].y = x + w, y + h
    MASK[ARC * 2 + 4].x, MASK[ARC * 2 + 4].y = x, y + h
end

local function glass(x, y, w, h, radius, scale, plate)
    local hud = MutinyHUD
    shape(x, y, w, h, radius)
    render.ClearStencil()
    render.SetStencilEnable(true)
    render.SetStencilWriteMask(255)
    render.SetStencilTestMask(255)
    render.SetStencilReferenceValue(1)
    render.SetStencilPassOperation(STENCIL_KEEP)
    render.SetStencilZFailOperation(STENCIL_KEEP)
    render.SetStencilCompareFunction(STENCIL_NEVER)
    render.SetStencilFailOperation(STENCIL_REPLACE)
    draw.NoTexture()
    surface.SetDrawColor(255, 255, 255, 255)
    surface.DrawPoly(MASK)
    render.SetStencilCompareFunction(STENCIL_EQUAL)
    render.SetStencilFailOperation(STENCIL_KEEP)
    if hud and hud.Blur then hud.Blur(x, y, w, h) end
    render.SetStencilEnable(false)
    draw.RoundedBoxEx(radius, x, y, w, h, plate, true, true, false, false)
    if hud and hud.SeasonPattern then
        render.SetStencilEnable(true)
        hud.SeasonPattern(x, y, w, h, scale, 6)
        render.SetStencilEnable(false)
    end
end
E.Glass = glass

local function tile(x, y, w, h, radius, fill, edge)
    if edge then
        local thick = math.max(2, S(2))
        draw.RoundedBoxEx(radius, x, y, w, h, edge, true, true, false, false)
        draw.RoundedBoxEx(math.max(radius - thick, 0), x + thick, y + thick, w - thick * 2, h - thick * 2, fill, true, true, false, false)
        return
    end
    draw.RoundedBoxEx(radius, x, y, w, h, fill, true, true, false, false)
end

local function bar(x, y, w, h, colour)
    local line = math.max(2, S(2))
    surface.SetDrawColor(colour.r, colour.g, colour.b, 255)
    surface.DrawRect(x, y + h - line, w, line)
end

local function plus(cx, cy, arm, thick, ink)
    surface.SetDrawColor(ink.r, ink.g, ink.b, 255)
    surface.DrawRect(cx - arm, cy - math.floor(thick * .5), arm * 2, thick)
    surface.DrawRect(cx - math.floor(thick * .5), cy - arm, thick, arm * 2)
end

local function tick(x, y, size, thick, ink)
    surface.SetDrawColor(ink.r, ink.g, ink.b, 255)
    for offset = 0, thick - 1 do
        surface.DrawLine(x - size * .45, y + offset, x - size * .1, y + size * .35 + offset)
        surface.DrawLine(x - size * .1, y + size * .35 + offset, x + size * .5, y - size * .4 + offset)
    end
end

local function sector(cx, cy, inner, outer, first, last)
    local shapes = {}
    for step = 0, 15 do
        local a, b = math.rad(first + (last - first) * step / 16), math.rad(first + (last - first) * (step + 1) / 16)
        shapes[#shapes + 1] = {
            {x = cx + math.cos(a) * inner, y = cy + math.sin(a) * inner},
            {x = cx + math.cos(a) * outer, y = cy + math.sin(a) * outer},
            {x = cx + math.cos(b) * outer, y = cy + math.sin(b) * outer},
            {x = cx + math.cos(b) * inner, y = cy + math.sin(b) * inner}
        }
    end
    return shapes
end

local KINDS = {
    confirm = function(theme) return theme.Green, GREEN_UP, WHITE end,
    secondary = function(theme) return theme.Primary, RAISED_UP, BODY end,
    disabled = function(theme) return theme.Background, theme.Background, FAINT end
}

local function button(parent, label, kind, action)
    local panel = vgui.Create("XeninUI.ButtonV2", parent)
    panel:SetText("")
    panel:SetRoundness(S(6))
    panel.Label = label
    panel.SetKind = function(p, value)
        if p.Kind == value then return end
        p.Kind = value
        local solid, hover, ink = KINDS[value](XeninUI.Theme)
        p:Stop()
        p:SetSolidColor(solid)
        p:SetHoverColor(hover)
        if value ~= "disabled" and p:IsHovered() then p._cSolidColor = hover end
        p:SetTextColor(ink)
        p.Ink = ink
        p:SetMouseInputEnabled(value ~= "disabled")
        p:SetCursor(value == "disabled" and "arrow" or "hand")
    end
    panel:SetKind(kind)
    panel.PaintOver = function(p, w, h)
        draw.SimpleText(p.Label, p.Font or jf(15), w * .5, h * .5, p.Ink, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    panel.DoClick = function(p) if p.Kind ~= "disabled" then action(p) end end
    return panel
end

local function keyName(code)
    local name = code and code > 0 and input.GetKeyName(code)
    return name and string.upper(name) or "None"
end

local FOV = 30
local TAN_H = math.tan(math.rad(FOV * .5))
local BONES = {"Pelvis", "Head1", "L_Hand", "R_Hand", "L_Forearm", "R_Forearm", "L_Calf", "R_Calf", "L_Foot", "R_Foot"}
local HEAD, SAMPLES, REACH, CEILING = 2, 24, 44, 100
local VIEW = Vector(1, -.12, .06):GetNormalized()
local VIEW_RIGHT, VIEW_UP = (-VIEW):Angle():Right(), (-VIEW):Angle():Up()
local DEFAULT_CLOUD = {}
for _, x in ipairs({-14, 14}) do
    for _, y in ipairs({-16, 16}) do
        for _, z in ipairs({0, 74}) do
            local n = #DEFAULT_CLOUD
            DEFAULT_CLOUD[n + 1], DEFAULT_CLOUD[n + 2], DEFAULT_CLOUD[n + 3] = x, y, z
        end
    end
end

local function frameCloud(cloud, w, h)
    local minX, minY, minZ, maxX, maxY, maxZ = math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge
    for index = 1, #cloud, 3 do
        local x, y, z = cloud[index], cloud[index + 1], cloud[index + 2]
        if x < minX then minX = x end
        if x > maxX then maxX = x end
        if y < minY then minY = y end
        if y > maxY then maxY = y end
        if z < minZ then minZ = z end
        if z > maxZ then maxZ = z end
    end
    local cx, cy, cz = (minX + maxX) * .5, (minY + maxY) * .5, (minZ + maxZ) * .5
    local tanV = TAN_H * h / math.max(w, 1)
    local rx, ry, rz, ux, uy, uz, vx, vy, vz = VIEW_RIGHT.x, VIEW_RIGHT.y, VIEW_RIGHT.z, VIEW_UP.x, VIEW_UP.y, VIEW_UP.z, VIEW.x, VIEW.y, VIEW.z
    local distance = 0
    for index = 1, #cloud, 3 do
        local qx, qy, qz = cloud[index] - cx, cloud[index + 1] - cy, cloud[index + 2] - cz
        local toward = qx * vx + qy * vy + qz * vz
        local side = math.abs(qx * rx + qy * ry + qz * rz)
        local rise = math.abs(qx * ux + qy * uy + qz * uz)
        distance = math.max(distance, (side + 8) / TAN_H + toward, (rise + 9) / tanV + toward)
    end
    return distance, cx, cy, cz
end

local GRID = {}

function GRID:Init()
    self.Lines = {}
    self:SetCursor("hand")
end

function GRID:Measure(w)
    w = math.min(w, self.Owner.GridW or w)
    local gap = S(10)
    local cols = math.max(2, math.floor((w + gap) / (math.max(S(100), 84) + gap)))
    self.Gap, self.Cols = gap, cols
    self.TileW = math.floor((w - gap * (cols - 1)) / cols)
    self.Icon = math.floor(self.TileW * .56)
    self.Font, self.Small = jf(14), jf(13)
    self.LineH = fontHeight(self.Font)
    self.TileH = S(10) + self.Icon + S(6) + self.LineH * 2 + S(8)
    self.Lines = {}
    local rows = math.ceil(#self.Owner.Rows / cols)
    return math.max(rows * (self.TileH + gap) - gap, 0)
end

function GRID:PerformLayout(w, h)
    local tall = self:Measure(w)
    if tall ~= h then self:SetTall(tall) end
end

function GRID:IndexAt(x, y)
    if not self.Cols then return end
    local pitchX, pitchY = self.TileW + self.Gap, self.TileH + self.Gap
    local col, row = math.floor(x / pitchX), math.floor(y / pitchY)
    if col < 0 or row < 0 or col >= self.Cols or x - col * pitchX > self.TileW or y - row * pitchY > self.TileH then return end
    local index = row * self.Cols + col + 1
    if index <= #self.Owner.Rows then return index end
end

function GRID:OnCursorMoved(x, y) self.HoverIndex = self:IndexAt(x, y) end
function GRID:OnCursorExited() self.HoverIndex = nil end

function GRID:OnMousePressed(code)
    if code ~= MOUSE_LEFT then return end
    local index = self:IndexAt(self:CursorPos())
    if not index then return end
    local id, now = self.Owner.Rows[index].id, RealTime()
    if self.LastClick == id and now - (self.LastClickAt or 0) < .35 then
        self.LastClick = nil
        self.Owner:Select(id)
        self.Owner:AssignSelected()
        return
    end
    self.LastClick, self.LastClickAt = id, now
    self.Owner:Select(id)
end

function GRID:Paint(w, h)
    local owner = self.Owner
    local rows = owner.Rows
    local count = #rows
    if count == 0 or not self.Cols then return end
    local pitch = self.TileH + self.Gap
    local top = -owner.List:GetCanvas():GetY()
    local first = math.max(math.floor(top / pitch), 0) * self.Cols + 1
    local last = math.min((math.floor((top + owner.List:GetTall()) / pitch) + 1) * self.Cols, count)
    local radius, tileW, tileH, icon = S(6), self.TileW, self.TileH, self.Icon
    local raised = XeninUI.Theme.Primary
    local iconY, nameY, lineH = S(10), S(16) + icon, self.LineH
    local wrapW, slotX, slotY = tileW - S(14), tileW - S(8), S(6)
    local list = owner.List
    local sx, sy = list:LocalToScreen(0, 0)
    render.SetScissorRect(sx, sy, sx + list:GetWide(), sy + list:GetTall(), true)
    for index = first, last do
        local entry = rows[index]
        local x = ((index - 1) % self.Cols) * (tileW + self.Gap)
        local y = math.floor((index - 1) / self.Cols) * pitch
        local selected = owner.SelectedID == entry.id
        local hovered = self.HoverIndex == index
        local hot = selected or hovered
        local colour = rarityColour(entry.rarity)
        tile(x, y, tileW, tileH, radius, selected and LIFTED or raised, selected and colour)
        if hovered and not selected then bar(x, y, tileW, tileH, colour) end
        local lines = self.Lines[entry.id]
        if not lines then
            lines = wrap(entry.name, self.Font, wrapW, 2)
            self.Lines[entry.id] = lines
        end
        local drop = math.floor((2 - #lines) * lineH * .5)
        E.DrawIcon(entry.id, x + math.floor((tileW - icon) * .5), y + iconY + drop, icon, hot and WHITE or BODY)
        for line = 1, #lines do
            draw.SimpleText(lines[line], self.Font, x + tileW * .5, y + nameY + drop + (line - 1) * lineH, colour, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        end
        local slot = owner.SlotOf[entry.id]
        if slot then draw.SimpleText(SLOT_TEXT[slot], self.Small, x + slotX, y + slotY, MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP) end
    end
    render.SetScissorRect(0, 0, 0, 0, false)
end
vgui.Register("MutinyEmoteGrid", GRID, "Panel")

local MENU = {}

function MENU:Init()
    self:SetTitle("Emotes")
    self.MtyHwWebOptOut = true
    self.Query, self.Rows, self.Owned, self.OwnedIds, self.SlotOf = "", {}, {}, {}, {}
    self.HeaderNames, self.CellLines = {}, {}
    self.PreviewAngle = Angle(0, 0, 0)
    self.PreviewPin = Vector(0, 0, 0)
    self.Slot = 1
    local w = math.min(S(1360), ScrW() - S(40))
    local h = math.min(S(720), ScrH() - S(40))
    self:SetSize(w, h)
    self:Center()

    self.Collection = vgui.Create("Panel", self)
    self.Collection.Paint = function(_, pw, ph) self:PaintCollection(pw, ph) end
    self.Search = vgui.Create("XeninUI.TextEntry", self.Collection)
    self.Search:SetBackgroundColor(XeninUI.Theme.Background)
    self.Search:SetPlaceholder("Search")
    self.Search:SetUpdateOnType(true)
    self.Search.OnValueChange = function(_, value)
        self.Query = string.lower(string.Trim(value or ""))
        self:Populate()
    end
    self.Filter = vgui.Create("XeninUI.ButtonV2", self.Collection)
    self.Filter:SetText("")
    self.Filter:SetRoundness(S(6))
    self.Filter:SetSolidColor(XeninUI.Theme.Background)
    self.Filter:SetHoverColor(XeninUI.Theme.Primary)
    self.Filter.PaintOver = function(p, pw, ph) self:PaintFilter(p, pw, ph) end
    self.Filter.DoClick = function() self:OpenFilter() end
    self.List = vgui.Create("XeninUI.ScrollPanel", self.Collection)
    self.Grid = vgui.Create("MutinyEmoteGrid", self.List)
    self.Grid.Owner = self
    self.Grid:Dock(TOP)
    self.Reset = button(self.Collection, "Clear search", "secondary", function() self:ResetFilters() end)
    self.Reset:SetVisible(false)

    self.Detail = vgui.Create("Panel", self)
    self.Detail.Paint = function(_, pw, ph) self:PaintDetail(pw, ph) end
    self.Stage = vgui.Create("Panel", self.Detail)
    self.Stage.Paint = function(_, pw, ph) self:PaintStage(pw, ph) end
    self.Preview = vgui.Create("DModelPanel", self.Stage)
    self.Preview:SetFOV(FOV)
    self.Preview:SetAmbientLight(Color(150, 150, 150))
    self.Preview:SetDirectionalLight(BOX_FRONT, Color(255, 255, 255))
    self.Preview:SetDirectionalLight(BOX_RIGHT, Color(150, 150, 160))
    self.Preview:SetDirectionalLight(BOX_TOP, Color(120, 120, 120))
    self.Preview:SetCursor("sizewe")
    self.Preview.LayoutEntity = function(_, ent) self:LayoutPreview(ent) end
    self.Preview.PreDrawModel = function() return self.MeasureFrame == nil end
    self.Preview.OnMousePressed = function(p, code)
        if code ~= MOUSE_LEFT then return end
        p.DragX = gui.MouseX()
        p:MouseCapture(true)
    end
    self.Preview.OnMouseReleased = function(p)
        p.DragX = nil
        p:MouseCapture(false)
    end
    self.Play = button(self.Detail, "Play", "disabled", function() self:PlaySelected() end)
    self.Assign = button(self.Detail, "Assign", "disabled", function() self:AssignSelected() end)

    self.Loadout = vgui.Create("Panel", self)
    self.Loadout.Paint = function(_, pw, ph)
        draw.RoundedBox(S(8), 0, 0, pw, ph, XeninUI.Theme.Navbar)
        draw.SimpleText("WHEEL", jf(14), self.Pad, self.Pad + self.LabelH * .5, MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    self.Cells = {}
    for slot = 1, E.Slots do
        local cell = vgui.Create("DButton", self.Loadout)
        cell:SetText("")
        cell.Slot = slot
        cell.Paint = function(p, pw, ph) self:PaintCell(p, pw, ph) end
        cell.DoClick = function(p) self:SelectSlot(p.Slot) end
        cell.DoDoubleClick = function(p)
            self:SelectSlot(p.Slot)
            self:AssignSelected()
        end
        cell.DoRightClick = function(p) self:ClearSlotAt(p.Slot) end
        self.Cells[slot] = cell
    end
    self.Key = vgui.Create("DBinder", self.Loadout)
    self.Key:SetTextColor(CLEAR)
    self.Key:SetValue(E.Key:GetInt())
    self.Key:SetTooltip("Click to set your emote key\nRight click to clear")
    self.KeyText = keyName(E.Key:GetInt())
    self.Key.OnChange = function(p, code)
        if not code or code < 0 or code > BUTTON_CODE_LAST then return end
        self.KeyText = keyName(code)
        if code ~= E.Key:GetInt() then RunConsoleCommand("mutiny_emotes_key", tostring(code)) end
    end
    self.Key.Paint = function(p, pw, ph) self:PaintKey(p, pw, ph) end
    self.ClearSlot = button(self.Loadout, "Clear slot", "disabled", function() self:ClearSlotAt(self.Slot) end)
    self.Camera = vgui.Create("XeninUI.CheckboxV2", self.Loadout)
    self.Camera.Text = "Third person"
    self.Camera.TextColor = BODY
    self.Camera.Color = XeninUI.Theme.Green
    self.Camera:SetState(E.ThirdPerson:GetBool(), true)
    self.Camera.DoClick = function(p) p:Toggle() end
    self.Camera.OnStateChanged = function(_, state) RunConsoleCommand("mutiny_emotes_camera", state and "1" or "0") end

    self:Refresh()
    for slot = 1, E.Slots do
        local id = E.Wheel[slot]
        if not id or id == 0 or not E.Owns(LocalPlayer(), id) then self.Slot = slot break end
    end
    local current = E.Wheel[self.Slot]
    self.SelectedID = current and current > 0 and E.Owns(LocalPlayer(), current) and current or self.Rows[1] and self.Rows[1].id or nil
    self:UpdateActions()
    self:UpdatePreview()
    hook.Add("MutinyEmotes.WheelChanged", self, function(panel) panel:Refresh() end)
    hook.Add("PostLoadAnimations", self, function(panel) panel.PreviewKey = nil panel:UpdatePreview() end)
end

function MENU:Refresh()
    local ply = LocalPlayer()
    local ids, changed = {}, false
    for _, entry in ipairs(E.Catalog) do
        if E.Owns(ply, entry.id) then
            ids[#ids + 1] = entry.id
            if self.OwnedIds[#ids] ~= entry.id then changed = true end
        end
    end
    if #ids ~= #self.OwnedIds then changed = true end
    table.Empty(self.SlotOf)
    for slot = 1, E.Slots do
        local id = E.Wheel[slot]
        if id and id > 0 then self.SlotOf[id] = slot end
    end
    if changed then
        local owned = {}
        for index, id in ipairs(ids) do owned[index] = E.Catalog[id] end
        table.sort(owned, sortRows)
        self.OwnedIds, self.Owned, self.CountText = ids, owned, tostring(#ids)
        self:Populate()
    end
    if self.SelectedID and not E.Owns(ply, self.SelectedID) then
        self.SelectedID = self.Rows[1] and self.Rows[1].id or nil
        self:UpdatePreview()
    end
    self:UpdateActions()
end

function MENU:Populate()
    local rows, query, rarity = {}, self.Query, self.Rarity
    for _, entry in ipairs(self.Owned) do
        if (not rarity or entry.rarity == rarity) and (query == "" or string.find(lowerName(entry), query, 1, true)) then rows[#rows + 1] = entry end
    end
    self.Rows = rows
    self.Reset:SetVisible(#rows == 0 and #self.Owned > 0)
    self.Grid.HoverIndex = nil
    self.Grid:InvalidateLayout(true)
    self.List:InvalidateLayout(true)
    self.List:GetVBar():SetScroll(0)
end

function MENU:ResetFilters()
    self.Query, self.Rarity = "", nil
    self.Search:SetText("")
    self:Populate()
end

function MENU:OpenFilter()
    if IsValid(self.FilterMenu) then self.FilterMenu:Remove() end
    local x, y = self.Filter:LocalToScreen(0, self.Filter:GetTall())
    local menu = XeninUI:DropdownPopup(x - 12, y - 12 + S(4))
    self.FilterMenu = menu
    menu:SetBackgroundColor(XeninUI.Theme.Primary)
    menu:SetAccentColor(DROPDOWN_HOVER)
    local minimum, rowH, rowFont = self.Filter:GetWide(), S(40), jf(16)
    menu.PerformLayout = function(p)
        local wide = minimum
        surface.SetFont(rowFont)
        for _, choice in ipairs(p.choices) do wide = math.max(wide, surface.GetTextSize(choice.str) + S(48)) end
        p:SetWide(wide)
        p:SetTall(16 + #p.choices * rowH)
    end
    local present = {}
    for _, entry in ipairs(self.Owned) do present[entry.rarity] = true end
    local function add(label, value, colour)
        local choice = menu:AddChoice(label, function()
            if not IsValid(self) then return end
            self.Rarity = value
            self:Populate()
        end, colour, DROPDOWN_HOVER)
        choice:SetFont(rowFont)
        choice:SetTall(rowH)
        choice:SetTextInset(S(16), 0)
    end
    add("All", nil, BODY)
    for rank = #ORDER, 1, -1 do
        local name = ORDER[rank]
        if present[name] then add(name, name, rarityColour(name)) end
    end
end

function MENU:Select(id)
    if self.SelectedID == id then return end
    self.SelectedID = id
    self:UpdateActions()
    self:UpdatePreview()
end

function MENU:SelectSlot(slot)
    self.Slot = math.Clamp(math.floor(tonumber(slot) or 1), 1, E.Slots)
    self:UpdateActions()
end

function MENU:Focus(id)
    if not E.Catalog[id] then return end
    if self.Query ~= "" or self.Rarity then self:ResetFilters() end
    local slot = self.SlotOf[id]
    if not slot then
        for candidate = 1, E.Slots do
            local current = E.Wheel[candidate]
            if not current or current == 0 then slot = candidate break end
        end
    end
    self:SelectSlot(slot or self.Slot)
    self:Select(id)
    self.ScrollTo, self.ScrollGoal, self.ScrollTries = id, nil, nil
end

function MENU:ApplyScroll()
    local grid, list, target = self.Grid, self.List, self.ScrollTo
    local canvas = list:GetCanvas()
    if not grid.Cols or grid:GetWide() <= 0 or grid:GetTall() <= 0 or list:GetTall() <= 0 or canvas:GetTall() < grid:GetTall() then return end
    local position
    for index, entry in ipairs(self.Rows) do
        if entry.id == target then position = index break end
    end
    self.ScrollTries = (self.ScrollTries or 0) + 1
    if not position or self.ScrollTries > 30 then self.ScrollTo, self.ScrollGoal, self.ScrollTries = nil, nil, nil return end
    local y = math.floor((position - 1) / grid.Cols) * (grid.TileH + grid.Gap)
    local goal = math.Clamp(y - math.floor((list:GetTall() - grid.TileH) * .5), 0, math.max(canvas:GetTall() - list:GetTall(), 0))
    local bar = list:GetVBar()
    if goal == self.ScrollGoal and bar:GetScroll() == goal then self.ScrollTo, self.ScrollGoal, self.ScrollTries = nil, nil, nil return end
    self.ScrollGoal = goal
    bar:SetUp(list:GetTall(), canvas:GetTall())
    bar:SetScroll(goal)
end

function MENU:AssignSelected()
    local id, slot = self.SelectedID, self.Slot
    if not id or not E.Owns(LocalPlayer(), id) or E.Wheel[slot] == id then return end
    local moving = self.SlotOf[id]
    if not E.Request(2, slot, id) then return end
    if moving then return end
    for offset = 1, E.Slots - 1 do
        local candidate = (slot + offset - 1) % E.Slots + 1
        local current = E.Wheel[candidate]
        if not current or current == 0 then self:SelectSlot(candidate) return end
    end
end

function MENU:ClearSlotAt(slot)
    local current = E.Wheel[slot]
    if not current or current == 0 then return end
    E.Request(2, slot, 0)
end

function MENU:PlaySelected()
    local id = self.SelectedID
    if not id or not E.Owns(LocalPlayer(), id) then return end
    if E.Request(1, id) then self:Remove() end
end

function MENU:UpdateActions()
    if not IsValid(self.Assign) then return end
    local id, slot = self.SelectedID, self.Slot
    local owned = id and E.Owns(LocalPlayer(), id)
    local current = E.Wheel[slot]
    if owned and current == id then
        self.Assign.Label = "In slot " .. slot
        self.Assign:SetKind("disabled")
    elseif owned then
        self.Assign.Label = "Assign to slot " .. slot
        self.Assign:SetKind("confirm")
    else
        self.Assign.Label = "Assign"
        self.Assign:SetKind("disabled")
    end
    self.Play:SetKind(owned and "secondary" or "disabled")
    self.ClearSlot:SetKind(current and current > 0 and "secondary" or "disabled")
end

function MENU:UpdatePreview()
    local ply = LocalPlayer()
    local model = IsValid(ply) and ply:GetModel() or "models/player/kleiner.mdl"
    local entry = self.SelectedID and E.Catalog[self.SelectedID]
    local key = entry and entry.id or 0
    if self.PreviewKey == key and self.PreviewModel == model and IsValid(self.Preview.Entity) then return end
    self.PreviewKey, self.PreviewModel, self.PreviewStart = key, model, RealTime()
    self.Preview:SetModel(model)
    local ent = self.Preview.Entity
    if not IsValid(ent) then return end
    local sequence = entry and ent:LookupSequence(entry.sequence) or -1
    self.PreviewMissing = entry ~= nil and sequence < 0
    if sequence < 0 then sequence = ent:LookupSequence("idle_all_01") end
    self.PreviewDuration = entry and not self.PreviewMissing and entry.duration or math.max(sequence >= 0 and ent:SequenceDuration(sequence) or 1, .1)
    if sequence >= 0 then
        ent:ResetSequence(sequence)
        ent:ResetSequenceInfo()
    end
    ent:SetPlaybackRate(0)
    ent:SetCycle(0)
    if IsValid(ply) then
        ent:SetSkin(ply:GetSkin())
        for _, group in ipairs(ply:GetBodyGroups()) do ent:SetBodygroup(group.id, ply:GetBodygroup(group.id)) end
        local colour = ply:GetPlayerColor()
        ent.GetPlayerColor = function() return colour end
    end
    local bones = {}
    for index, name in ipairs(BONES) do bones[index] = ent:LookupBone("ValveBiped.Bip01_" .. name) or false end
    self.PreviewBones, self.PelvisBone = bones, bones[1] or nil
    self.PinPreview, self.PreviewCloud = false, nil
    self.MeasureFrame = FrameNumber() + 1
    self:FrameCamera()
end

function MENU:FrameCamera()
    local w, h = self.Preview:GetSize()
    if w < 2 or h < 2 then return end
    local distance, cx, cy, cz = frameCloud(self.PreviewCloud or DEFAULT_CLOUD, w, h)
    local center = Vector(cx, cy, cz)
    local camPos = center + VIEW * distance
    self.Preview:SetCamPos(camPos)
    self.Preview:SetLookAt(center)
end

function MENU:MeasurePreview(ent)
    local bones, pelvis = self.PreviewBones, self.PelvisBone
    if not bones then return end
    ent:SetPos(vector_origin)
    local raw, pinned = {}, {}
    for sample = 0, SAMPLES - 1 do
        ent:SetCycle(sample / SAMPLES)
        ent:InvalidateBoneCache()
        ent:SetupBones()
        local root = pelvis and ent:GetBoneMatrix(pelvis)
        local origin = root and root:GetTranslation()
        local ox, oy = origin and origin.x or 0, origin and origin.y or 0
        for index, bone in ipairs(bones) do
            local matrix = bone and ent:GetBoneMatrix(bone)
            if matrix then
                local point = matrix:GetTranslation()
                local z = math.Clamp(point.z + (index == HEAD and 8 or 0), -8, CEILING)
                local n = #raw
                raw[n + 1], raw[n + 2], raw[n + 3] = point.x, point.y, z
                pinned[n + 1], pinned[n + 2], pinned[n + 3] = math.Clamp(point.x - ox, -REACH, REACH), math.Clamp(point.y - oy, -REACH, REACH), z
            end
        end
    end
    for index = 1, #DEFAULT_CLOUD do raw[#raw + 1], pinned[#pinned + 1] = DEFAULT_CLOUD[index], DEFAULT_CLOUD[index] end
    local w, h = self.Preview:GetSize()
    self.PinPreview = pelvis ~= nil and frameCloud(pinned, w, h) < frameCloud(raw, w, h) * .85
    self.PreviewCloud = self.PinPreview and pinned or raw
    self:FrameCamera()
end

function MENU:LayoutPreview(ent)
    local drag = self.Preview.DragX
    if drag then
        local x = gui.MouseX()
        self.PreviewAngle.y = (self.PreviewAngle.y + (x - drag) * .6) % 360
        self.Preview.DragX = x
    end
    ent:SetAngles(self.PreviewAngle)
    if self.MeasureFrame and FrameNumber() >= self.MeasureFrame then
        self.MeasureFrame = nil
        self:MeasurePreview(ent)
    end
    local duration = self.PreviewDuration or 1
    ent:SetCycle(((RealTime() - (self.PreviewStart or 0)) % duration) / duration)
    if self.PinPreview then
        ent:SetPos(vector_origin)
        ent:InvalidateBoneCache()
        ent:SetupBones()
        local matrix = ent:GetBoneMatrix(self.PelvisBone)
        if matrix then
            local origin = matrix:GetTranslation()
            self.PreviewPin.x, self.PreviewPin.y = -origin.x, -origin.y
            ent:SetPos(self.PreviewPin)
        end
    end
    ent:InvalidateBoneCache()
end

function MENU:Think()
    if self.ScrollTo then self:ApplyScroll() end
    local now = RealTime()
    if (self.NextCamera or 0) <= now then
        self.NextCamera = now + .25
        local third = E.ThirdPerson:GetBool()
        if self.Camera.State ~= third then self.Camera:SetState(third, true) end
        local ply = LocalPlayer()
        if IsValid(ply) and self.PreviewModel ~= ply:GetModel() then self:UpdatePreview() end
    end
end

function MENU:PaintCollection(w, h)
    draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
    local pad = self.Pad
    if not pad then return end
    draw.SimpleText("COLLECTION", jf(14), pad, pad + self.LabelH * .5, MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(self.CountText or "0", jf(14), w - pad, pad + self.LabelH * .5, MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    if #self.Rows > 0 then return end
    local cx, cy = w * .5, self.ListY + self.ListH * .4
    if #self.Owned == 0 then
        draw.SimpleText("No emotes yet", jf(18), cx, cy, BODY, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(self.EmptyHint, jf(14), cx, cy + S(26), MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    else
        draw.SimpleText("No matches", jf(18), cx, cy, BODY, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function MENU:PaintFilter(p, w, h)
    local label = self.Rarity or "All"
    local colour = self.Rarity and rarityColour(self.Rarity) or BODY
    draw.SimpleText(label, jf(15), S(12), h * .5, colour, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    local cx, cy, size = w - S(14), h * .5 + S(1), S(4)
    draw.NoTexture()
    surface.SetDrawColor(MUTED.r, MUTED.g, MUTED.b, 255)
    local tri = self.Chevron
    if not tri or tri.size ~= size or tri.cx ~= cx then
        tri = {size = size, cx = cx, {x = cx - size, y = cy - size * .5}, {x = cx + size, y = cy - size * .5}, {x = cx, y = cy + size * .6}}
        self.Chevron = tri
    end
    surface.DrawPoly(tri)
end

function MENU:PaintDetail(w, h)
    draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
    local pad = self.Pad
    if not pad then return end
    local entry = self.SelectedID and E.Catalog[self.SelectedID]
    if not entry then
        draw.SimpleText("PREVIEW", jf(14), pad, pad + self.LabelH * .5, MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        return
    end
    local name = self.HeaderNames[entry.id]
    if not name then
        name = Fit(entry.name, jf(22), w - pad * 2, true)
        self.HeaderNames[entry.id] = name
    end
    draw.SimpleText(name, jf(22), pad, pad + S(11), rarityColour(entry.rarity), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(entry.rarity, jf(14), pad, pad + S(35), MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

function MENU:PaintStage(w, h)
    draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Background)
    if self.PreviewMissing then draw.SimpleText("Preview unavailable", jf(14), w * .5, h - S(20), FAINT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) end
end

function MENU:PaintCell(cell, w, h)
    local slot = cell.Slot
    local active = self.Slot == slot
    local hovered = cell:IsHovered()
    local id = E.Wheel[slot]
    local entry = id and id > 0 and E.Catalog[id] or nil
    local theme = XeninUI.Theme
    local radius = S(6)
    if entry then
        local colour = rarityColour(entry.rarity)
        tile(0, 0, w, h, radius, active and LIFTED or theme.Primary, active and colour)
        if hovered and not active then bar(0, 0, w, h, colour) end
        local icon, lineH = self.CellIcon, self.CellLineH
        local lines = self.CellLines[entry.id]
        if not lines then
            lines = wrap(entry.name, self.CellFont, w - S(12), 2)
            self.CellLines[entry.id] = lines
        end
        local iconY = self.CellIconY + math.floor((2 - #lines) * lineH * .5)
        local nameY = iconY + icon + S(4)
        E.DrawIcon(entry.id, math.floor((w - icon) * .5), iconY, icon, (active or hovered) and WHITE or BODY)
        for line = 1, #lines do
            draw.SimpleText(lines[line], self.CellFont, w * .5, nameY + (line - 1) * lineH, colour, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        end
    else
        tile(0, 0, w, h, radius, active and LIFTED or theme.Background, active and MUTED)
        plus(math.floor(w * .5), math.floor(h * .5), self.CellArm, math.max(2, S(2)), active and WHITE or hovered and BODY or FAINT)
    end
    draw.SimpleText(SLOT_TEXT[slot], self.CellSmall, w - S(7), S(5), MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
end

function MENU:PaintKey(p, w, h)
    draw.RoundedBoxEx(S(6), 0, 0, w, h, XeninUI.Theme.Primary, true, true, false, false)
    draw.SimpleText("KEY", jf(13), w * .5, h * .5 - S(16), MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(p.Trapping and "..." or self.KeyText, jf(24), w * .5, h * .5 + S(6), (p.Trapping or p:IsHovered()) and WHITE or BODY, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function MENU:PerformLayout(w, h)
    if self.BaseClass.PerformLayout then self.BaseClass.PerformLayout(self, w, h) end
    if not IsValid(self.Loadout) then return end
    local edge, gap, pad = S(12), S(12), S(14)
    local top = 40 + edge
    local bodyW, bodyH = w - edge * 2, h - top - edge
    local left, middle = math.floor(bodyW * .29), math.floor(bodyW * .27)
    local right = bodyW - left - middle - gap * 2
    self.Pad, self.LabelH = pad, S(20)
    local controlsY = pad + self.LabelH + S(8)
    local controlH = S(38)
    local buttonH = S(38)
    local buttonsY = bodyH - pad - buttonH

    self.Collection:SetPos(edge, top)
    self.Collection:SetSize(left, bodyH)
    local filterW = S(118)
    self.Search:SetPos(pad, controlsY)
    self.Search:SetSize(left - pad * 2 - filterW - S(8), controlH)
    self.Search:SetFont(jf(16))
    self.Filter:SetPos(left - pad - filterW, controlsY)
    self.Filter:SetSize(filterW, controlH)
    self.ListY = controlsY + controlH + S(12)
    self.ListH = bodyH - self.ListY - pad
    self.GridW = left - pad * 2
    self.List:SetPos(pad, self.ListY)
    self.List:SetSize(self.GridW + S(10), self.ListH)
    self.List:GetVBar():SetWide(S(6))
    self.Reset:SetSize(S(132), S(34))
    self.Reset:SetPos(math.floor((left - S(132)) * .5), math.floor(self.ListY + self.ListH * .4 + S(24)))
    local groups = {}
    for _, group in ipairs(E.Groups) do groups[#groups + 1] = group.name end
    self.EmptyHint = "Unbox " .. table.concat(groups, " and ") .. " cases"

    self.Detail:SetPos(edge + left + gap, top)
    self.Detail:SetSize(middle, bodyH)
    local headerH = S(50)
    self.Stage:SetPos(pad, pad + headerH)
    self.Stage:SetSize(middle - pad * 2, buttonsY - S(12) - pad - headerH)
    self.Preview:SetPos(0, 0)
    self.Preview:SetSize(self.Stage:GetSize())
    local playW = math.floor((middle - pad * 2 - S(8)) * .38)
    self.Play:SetPos(pad, buttonsY)
    self.Play:SetSize(playW, buttonH)
    self.Assign:SetPos(pad + playW + S(8), buttonsY)
    self.Assign:SetSize(middle - pad * 2 - playW - S(8), buttonH)
    self.HeaderNames = {}
    self:FrameCamera()

    self.Loadout:SetPos(edge + left + gap + middle + gap, top)
    self.Loadout:SetSize(right, bodyH)
    local inner = right - pad * 2
    local areaY = controlsY + S(4)
    local areaH = buttonsY - S(16) - areaY
    local k = math.min(inner / SPAN_W, areaH / SPAN_H)
    local cx, cy = pad + inner * .5, areaY + areaH * .5
    local cellW, cellH = math.Round(CARD_W * k), math.Round(CARD_H * k)
    local ringX, ringY = RING * RING_X * k, RING * RING_Y * k
    for slot, cell in ipairs(self.Cells) do
        cell:SetPos(math.Round(cx + UX[slot] * ringX - cellW * .5), math.Round(cy + UY[slot] * ringY - cellH * .5))
        cell:SetSize(cellW, cellH)
    end
    local keyW, keyH = math.Round(CENTRE_W * k), math.Round(CENTRE_H * k)
    self.Key:SetPos(math.Round(cx - keyW * .5), math.Round(cy - keyH * .5))
    self.Key:SetSize(keyW, keyH)
    self.CellFont, self.CellSmall = jf(13), jf(13)
    self.CellLineH = fontHeight(self.CellFont)
    self.CellIcon = math.max(math.min(math.floor(cellW * .5), cellH - S(16) - self.CellLineH * 2), S(16))
    self.CellIconY = math.floor((cellH - self.CellIcon - S(4) - self.CellLineH * 2) * .5)
    self.CellArm = math.max(5, math.Round(cellW * .08))
    self.CellLines = {}
    local half = math.floor((inner - S(8)) * .5)
    self.ClearSlot:SetPos(pad + inner - half, buttonsY)
    self.ClearSlot:SetSize(half, buttonH)
    local box = S(24)
    self.Camera.Font = jf(15)
    self.Camera:SetTall(box)
    self.Camera:SizeToContentsX()
    self.Camera:SetPos(pad, buttonsY + math.floor((buttonH - box) * .5))
end

function MENU:OnKeyCodePressed(key) if key == KEY_ESCAPE then self:Remove() end end
function MENU:OnRemove()
    if IsValid(self.FilterMenu) then self.FilterMenu:Remove() end
    if E.Panel == self then E.Panel = nil end
    E.ClearIconQueue()
end
vgui.Register("MutinyEmoteMenu", MENU, "XeninUI.Frame")

local QUICK = {}
QUICK.Quick = true

function QUICK:Init()
    self.Opened = RealTime()
    self.Entries, self.Amount, self.CentreLines = {}, {}, {}
    for slot = 1, E.Slots do self.Amount[slot] = 0 end
    self.PillAmount = {edit = 0, stop = 0}
    local ply = LocalPlayer()
    self.Emoting = IsValid(ply) and E.GetState(ply) ~= nil
    self.PillList = {{id = "edit", label = "Customise wheel", base = 180}}
    if self.Emoting then self.PillList[2] = {id = "stop", label = "Stop emote", base = 120} end
    self:SetSize(ScrW(), ScrH())
    self:SetAlpha(0)
    self:Refresh()
    hook.Add("MutinyEmotes.WheelChanged", self, function(panel) panel:Refresh() end)
end

function QUICK:Refresh()
    local ply = LocalPlayer()
    for slot = 1, E.Slots do
        local id = E.Wheel[slot]
        local entry = id and id > 0 and E.Catalog[id] or nil
        self.Entries[slot] = entry and E.Owns(ply, entry.id) and entry or false
    end
end

function QUICK:PerformLayout(w, h)
    local k = math.min(math.max(h / 1080, .8), w / 1400)
    self.K = k
    local size = math.min(math.Round(520 * k), h - math.Round(230 * k))
    self.CX, self.CY = math.Round(w * .5), math.Round(h * .5)
    self.Outer = size * .49
    self.Inner = self.Outer * .47
    self.Top = self.CY - math.Round(size * .5)
    self.Icon = math.Round(self.Outer * .34)
    self.Arm, self.Thick = math.Round(8 * k), math.max(2, math.Round(2 * k))
    self.Tick, self.TickThick = math.Round(11 * k), math.max(2, math.Round(2 * k))
    self.Radius = math.Round(6 * k)
    self.NameFont, self.RarityFont, self.NumberFont = font(23, k), font(13, k), font(12, k)
    self.TitleFont, self.HintFont, self.PillFont = font(28, k), font(15, k), font(16, k)
    self.NameH, self.RarityH = fontHeight(self.NameFont), fontHeight(self.RarityFont)
    self.Shapes, self.Points = {}, {}
    local step = 360 / E.Slots
    for slot = 1, E.Slots do
        local centre = -90 + (slot - 1) * step
        local angle = math.rad(centre)
        self.Shapes[slot] = sector(self.CX, self.CY, self.Inner, self.Outer, centre - step * .5 + 1.1, centre + step * .5 - 1.1)
        self.Points[slot] = {
            x = math.Round(self.CX + math.cos(angle) * self.Outer * .735), y = math.Round(self.CY + math.sin(angle) * self.Outer * .735),
            nx = math.Round(self.CX + math.cos(angle) * self.Outer * .925), ny = math.Round(self.CY + math.sin(angle) * self.Outer * .925)
        }
    end
    local pillH, pillGap = math.Round(40 * k), math.Round(16 * k)
    local total = 0
    for _, pill in ipairs(self.PillList) do
        pill.w, pill.h = math.Round(pill.base * k), pillH
        total = total + pill.w
    end
    total = total + pillGap * (#self.PillList - 1)
    local x = self.CX - math.Round(total * .5)
    local y = self.CY + math.Round(size * .5) + math.Round(28 * k)
    for _, pill in ipairs(self.PillList) do
        pill.x, pill.y = x, y
        x = x + pill.w + pillGap
    end
    self.CentreLines = {}
end

function QUICK:Pick(x, y)
    for _, pill in ipairs(self.PillList) do
        if pill.x and x >= pill.x and x <= pill.x + pill.w and y >= pill.y and y <= pill.y + pill.h then return pill.id end
    end
    local dx, dy = x - self.CX, y - self.CY
    if dx * dx + dy * dy < self.Inner * self.Inner then return end
    return math.floor(((math.deg(math.atan2(dy, dx)) + 90 + 180 / E.Slots) % 360) / (360 / E.Slots)) + 1
end

function QUICK:Think()
    if gui.IsGameUIVisible() then self:Remove() return end
    if not self.CX then return end
    local now = RealTime()
    self.Hover = self:Pick(self:CursorPos())
    local step = math.min(FrameTime() * 18, 1)
    for slot = 1, E.Slots do
        self.Amount[slot] = self.Amount[slot] + ((self.Hover == slot and 1 or 0) - self.Amount[slot]) * step
    end
    for id, value in pairs(self.PillAmount) do
        self.PillAmount[id] = value + ((self.Hover == id and 1 or 0) - value) * step
    end
    local t = (now - self.Opened) / .12
    if t < 1 then self:SetAlpha(255 * (1 - (1 - t) ^ 4)) elseif self:GetAlpha() < 255 then self:SetAlpha(255) end
    if self.Held and not self.Bound and not input.IsButtonDown(E.Key:GetInt()) then
        if now - self.Opened < .25 then self.Held = false else self:Release() end
    end
end

function QUICK:PaintCentre()
    local entry = isnumber(self.Hover) and self.Entries[self.Hover]
    local lines, sub, subColour = IDLE_LINES
    if entry then
        lines = self.CentreLines[entry.id]
        if not lines then
            lines = wrap(entry.name, self.NameFont, self.Inner * 1.75, 2)
            self.CentreLines[entry.id] = lines
        end
        sub, subColour = entry.rarity, rarityColour(entry.rarity)
    elseif isnumber(self.Hover) then
        lines, sub, subColour = EMPTY_LINES, "Click to assign", MUTED
    end
    local gap = math.Round(4 * self.K)
    local block = #lines * self.NameH + (sub and gap + self.RarityH or 0)
    local y = math.Round(self.CY - block * .5)
    for index = 1, #lines do
        draw.SimpleText(lines[index], self.NameFont, self.CX, y + (index - 1) * self.NameH, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    end
    if sub then draw.SimpleText(sub, self.RarityFont, self.CX, y + #lines * self.NameH + gap, subColour, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP) end
end

function QUICK:Paint(w, h)
    if not self.CX then return end
    surface.SetDrawColor(0, 0, 0, 100)
    surface.DrawRect(0, 0, w, h)
    local base = XeninUI.Theme.Navbar
    for slot = 1, E.Slots do
        local entry, amount, point = self.Entries[slot], self.Amount[slot], self.Points[slot]
        local r, g, b = SECTOR_HOT, SECTOR_HOT, SECTOR_HOT
        if entry then
            local colour = rarityColour(entry.rarity)
            r, g, b = base.r + (colour.r - base.r) * TINT, base.g + (colour.g - base.g) * TINT, base.b + (colour.b - base.b) * TINT
        end
        draw.NoTexture()
        surface.SetDrawColor(base.r + (r - base.r) * amount, base.g + (g - base.g) * amount, base.b + (b - base.b) * amount, 255)
        for _, polygon in ipairs(self.Shapes[slot]) do surface.DrawPoly(polygon) end
        local hot = amount > .5
        if entry then
            E.DrawIcon(entry.id, point.x - math.Round(self.Icon * .5), point.y - math.Round(self.Icon * .5), self.Icon, hot and WHITE or BODY)
        else
            plus(point.x, point.y, self.Arm, self.Thick, hot and BODY or FAINT)
        end
        draw.NoTexture()
        if self.Hover == slot then
            tick(point.nx, point.ny, self.Tick, self.TickThick, WHITE)
        else
            draw.SimpleText(SLOT_TEXT[slot], self.NumberFont, point.nx, point.ny, MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
    self:PaintCentre()
    draw.SimpleText("Emotes", self.TitleFont, self.CX, self.Top - math.Round(52 * self.K), WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    local hint = self.Held and not self.Bound and "Hold " .. keyName(E.Key:GetInt()) .. ", choose, release to play" or "Choose an emote to play"
    draw.SimpleText(hint, self.HintFont, self.CX, self.Top - math.Round(24 * self.K), BODY, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    for _, pill in ipairs(self.PillList) do
        local shade = PILL + (PILL_UP - PILL) * self.PillAmount[pill.id]
        PILL_FILL.r, PILL_FILL.g, PILL_FILL.b = shade, shade, shade
        draw.RoundedBox(self.Radius, pill.x, pill.y, pill.w, pill.h, PILL_FILL)
        draw.SimpleText(pill.label, self.PillFont, pill.x + pill.w * .5, pill.y + pill.h * .5, BODY, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function QUICK:OnMousePressed(code)
    if code == MOUSE_RIGHT then self:Remove() return end
    if code ~= MOUSE_LEFT or not self.CX then return end
    self.Hover = self:Pick(self:CursorPos())
    self:Release()
end

function QUICK:Release()
    local hover = self.Hover
    self:Remove()
    if hover == "edit" then E.Open(true) return end
    if hover == "stop" then E.Request(0) return end
    if not hover then return end
    local entry = self.Entries[hover]
    if entry then E.Request(1, entry.id) return end
    local panel = E.Open(true)
    if IsValid(panel) then panel:SelectSlot(hover) end
end

function QUICK:OnRemove() if E.Panel == self then E.Panel = nil end E.ClearIconQueue() end
vgui.Register("MutinyEmoteQuick", QUICK, "EditablePanel")

function E.Open(editor, held, bound)
    if not IsValid(LocalPlayer()) then return end
    if IsValid(E.Panel) then E.Panel:Remove() end
    E.Request(3)
    local panel = vgui.Create(editor and "MutinyEmoteMenu" or "MutinyEmoteQuick")
    E.Panel = panel
    panel.Held, panel.Bound = held == true, bound == true
    panel:MakePopup()
    if editor then
        panel:SetAlpha(0)
        panel:AlphaTo(255, .18, 0)
    else
        panel:SetKeyboardInputEnabled(false)
        panel:InvalidateLayout(true)
        input.SetCursorPos(panel.CX or ScrW() * .5, panel.CY or ScrH() * .5)
    end
    return panel
end

hook.Add("OnPauseMenuShow", "MutinyEmotes.Close", function()
    if IsValid(E.Panel) then
        E.Panel:Remove()
        return false
    end
end)

hook.Add("MutinyEmotes.WheelChanged", "MutinyEmotes.WarmIcons", function()
    if E.WarmIcons then E.WarmIcons(E.Wheel) end
end)

