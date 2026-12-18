-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/cabinets/cl_cabinets.lua
local T = {}
MutinyCabinets.Themes = T
local definitions = {
    lesahur = {Color(255, 204, 78), Color(111, 48, 170), "rainbow"},
    bigbass = {Color(75, 216, 240), Color(16, 77, 137), "waves"},
    ganjasnail = {Color(177, 245, 58), Color(91, 39, 149), "leaves"},
    olympus = {Color(255, 204, 93), Color(88, 47, 155), "temple"},
    leprechaun = {Color(112, 233, 113), Color(21, 89, 58), "clover"},
    levampire = {Color(244, 67, 100), Color(61, 20, 70), "wings"},
    lefisherman = {Color(255, 183, 77), Color(16, 101, 124), "waves"},
    duelatdawn = {Color(255, 193, 103), Color(130, 44, 35), "sun"},
    sweetrush = {Color(255, 121, 201), Color(66, 53, 168), "candy"},
    miamimayhem = {Color(255, 90, 179), Color(20, 127, 140), "neon"},
    dragonshoard = {Color(253, 202, 76), Color(29, 105, 79), "gems"},
    moremummy = {Color(255, 199, 74), Color(18, 118, 132), "temple"},
    plinko_halloween = {Color(255, 151, 49), Color(100, 42, 158), "pins"},
    fishingtime = {Color(87, 221, 204), Color(24, 80, 139), "waves"},
    aviamasters = {Color(96, 204, 255), Color(29, 66, 139), "flight"}
}
local fallback = {Color(193, 139, 255), Color(67, 37, 112), "gems"}

function T.Get(id)
    return definitions[id] or fallback
end

function T.Pattern(id, w, h)
    surface.SetDrawColor(8, 9, 11, 255)
    surface.DrawRect(0, 0, w, h)
    local accent = T.Get(id)[1]
    surface.SetDrawColor(accent.r, accent.g, accent.b, 180)
    surface.DrawRect(0, h - 2, w, 2)
end

function T.Icon(id, x, y, size, color)
    local ui = UnifiedGambling and UnifiedGambling.UI
    if ui and ui.DrawGameIcon then ui.DrawGameIcon(id, x, y, size, nil, color) end
end

local C = MutinyCabinets.Config
local S = MutinyCabinets.Spectate
local UI = MutinyCabinets.UI or {}
MutinyCabinets.UI = UI

local W, H = C.Screen.res[1], C.Screen.res[2]
local resolution = C.Screen.render or C.Screen.res
local RW, RH = resolution[1], resolution[2]
local PAGE = Color(30, 30, 30)
local PANEL = Color(41, 41, 41)
local RAISED = Color(49, 49, 49)
local TEXT = Color(220, 220, 220)
local MUTED = Color(150, 150, 150)
local BLACK = Color(10, 10, 12)
local CARD_BG = Color(20, 20, 22)
local CARD_ROW = Color(31, 31, 35)
local CARD_DIM = Color(118, 118, 126)
local CARD_WIN = Color(46, 204, 113)
local CARD_TRACK = Color(42, 42, 48)
local PILL = Color(14, 14, 16, 225)
local taglines = {
    lepharaoh = "Raid the tomb",
    lesahur = "Chase the rainbow",
    bigbass = "Reel in the big catch",
    ganjasnail = "Light up the multipliers",
    olympus = "Zeus multiplies the tumble",
    leprechaun = "Pots of gold",
    levampire = "Fangs and rainbows",
    lefisherman = "Reel in the rainbow",
    duelatdawn = "Duels and Outlaws",
    sweetrush = "Candy tumbles",
    miamimayhem = "Crew wilds",
    dragonshoard = "Build the hoard",
    moremummy = "Collect the cash",
    plinko_halloween = "Tricks, treats and bouncing balls",
    fishingtime = "Share the catch",
    aviamasters = "Land the plane"
}

local bigFonts = {}
local function BF(n)
    local name = bigFonts[n]
    if name then return name end
    name = "MutinyCab:" .. n
    XeninUI:CreateFont(name, n)
    bigFonts[n] = name
    return name
end

local function money(n)
    if DarkRP and DarkRP.formatMoney then return DarkRP.formatMoney(math.floor(n or 0)) end
    return "$" .. string.Comma(math.floor(n or 0))
end

local function catalogEntry(id)
    return UnifiedGambling.Games.Entry(id)
end

function MutinyCabinets.Playable(id)
    return C.Games[id] ~= nil and catalogEntry(id) ~= nil
end

local hubCache, hubSource, hubExpires = {}, nil, 0
local function hubGame(id)
    local games = UnifiedGambling.Config.Games
    local now = RealTime()
    if games ~= hubSource or now >= hubExpires then hubCache, hubSource, hubExpires = {}, games, now + 2 end
    local game = hubCache[id]
    if game == nil then
        game = catalogEntry(id) or false
        hubCache[id] = game
    end
    return game or nil
end

local initials = {}
local function gameIcon(id, x, y, size, color)
    local ui = UnifiedGambling and UnifiedGambling.UI
    if ui and ui.HasVectorIcon and ui.HasVectorIcon(id) then
        ui.DrawGameIcon(id, x, y, size, nil, color)
        return
    end
    local game = hubGame(id)
    if not game then return end
    if not initials[id] then
        local text = ""
        for word in string.gmatch(game.name, "%a+") do
            if #text < 2 and word:lower() ~= "le" and word:lower() ~= "of" then text = text .. word:sub(1, 1):upper() end
        end
        initials[id] = text
    end
    draw.RoundedBox(size / 2, x, y, size, size, Color(color.r, color.g, color.b, math.floor((color.a or 255) * 0.16)))
    local font = BF(math.floor(size * 0.42))
    draw.SimpleText(initials[id], font, x + size / 2, y + size / 2, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local M = MutinyCabinets.Screen
local buttons = {
    games = { x = 0, y = H + 12, w = 150, h = 52 },
    leave = { x = W - 180, y = H + 12, w = 180, h = 52 }
}
local pageButtons = {
    previous = {x = W - 144, y = 8, w = 40, h = 40},
    next = {x = W - 56, y = 8, w = 40, h = 40}
}

local function clockwise(points)
    local area = 0
    for i = 1, #points do
        local a, b = points[i], points[i % #points + 1]
        area = area + a.x * b.y - b.x * a.y
    end
    if area < 0 then
        for i = 1, math.floor(#points / 2) do points[i], points[#points + 1 - i] = points[#points + 1 - i], points[i] end
    end
    return points
end

local function chevron(rect, direction)
    local cx, cy = rect.x + rect.w / 2, rect.y + rect.h / 2
    local arm, half = 6, 1.5
    local tip, back = cx - direction * arm / 2, cx + direction * arm / 2
    local miter, offset = half * math.sqrt(2), half / math.sqrt(2)
    local shapes = {}
    for _, side in ipairs({-1, 1}) do
        shapes[#shapes + 1] = clockwise({
            {x = back - direction * offset, y = cy + side * (arm + offset)},
            {x = back + direction * offset, y = cy + side * (arm - offset)},
            {x = tip + direction * miter, y = cy},
            {x = tip - direction * miter, y = cy},
        })
    end
    return shapes
end
local chevrons = {previous = chevron(pageButtons.previous, 1), next = chevron(pageButtons.next, -1)}
local function coverVertices(entry, art)
    local vertices = {}
    local radius = 6
    for _, corner in ipairs({{entry.w - radius, radius, -90}, {entry.w - radius, entry.h - radius, 0}, {radius, entry.h - radius, 90}, {radius, radius, 180}}) do
        for step = 0, 4 do
            local angle = math.rad(corner[3] + step * 22.5)
            local x, y = corner[1] + math.cos(angle) * radius, corner[2] + math.sin(angle) * radius
            vertices[#vertices + 1] = {x = entry.x + x, y = entry.y + y,
                u = art[2] + (art[4] - art[2]) * x / entry.w,
                v = art[3] + (art[5] - art[3]) * y / entry.h}
        end
    end
    return vertices
end

function UI.PageCount(entries)
    return math.max(1, math.ceil(#(entries or UI.Entries or {}) / 10))
end

local function htmlPanel()
    return IsValid(UI.Game) and IsValid(UI.Game.Panel) and UI.Game.Panel.dhtml or nil
end

function MutinyCabinets.OwnScreen()
    local html = htmlPanel()
    if not IsValid(html) then return end
    return S.HTMLMaterial(html, RW, RH)
end

local function leave(cab)
    net.Start("MutinyCabinets.Leave")
    net.WriteEntity(cab)
    net.SendToServer()
end

local function pick(cab, id)
    net.Start("MutinyCabinets.Pick")
    net.WriteEntity(cab)
    net.WriteString(id)
    net.SendToServer()
end

function UI.CancelPointer()
    M.Pointer(htmlPanel(), "cancel")
    UI.Pressed, UI.MouseX, UI.MouseY, UI.Hover = nil, nil, nil, nil
end

local function launcher()
    local ui = UnifiedGambling and UnifiedGambling.UI
    return ui and ui.Launch
end

function UI.CloseAll()
    UI.CancelPointer()
    local L = launcher()
    if L and UI.Launch then L.End(UI.Launch) end
    UI.Launch = nil
    if IsValid(UI.Menu) then UI.Menu:Remove() end
    if IsValid(UI.Game) then
        UI.Game:Remove()
        UnifiedGambling.NotifyMenuClosed()
    end
    UI.Menu, UI.Game, UI.Mode, UI.Cabinet, UI.Choosing = nil, nil, nil, nil, nil
    UI.LookX, UI.LookY, UI.RightDown = 0, 0, false
    if UI.CursorOwned then gui.EnableScreenClicker(false) end
    UI.CursorOwned = false
end

local function begin(cab, mode)
    UI.CloseAll()
    UI.Cabinet, UI.Mode = cab, mode
    UI.LeftDown = input.IsMouseDown(MOUSE_LEFT)
    UI.GraceUntil = RealTime() + 2
    local hub = UnifiedGambling and UnifiedGambling.Frame
    if IsValid(hub) and ispanel(hub) then hub:Remove() end
    gui.EnableScreenClicker(true)
    UI.CursorOwned = true
end

function UI.BuildMenuEntries()
    local entries = {}
    for _, playable in ipairs({true, false}) do
        for _, id in ipairs(C.Order) do
            local game = hubGame(id)
            if game and MutinyCabinets.Playable(id) == playable then
                entries[#entries + 1] = {
                    id = id, game = game, playable = playable,
                    description = taglines[id] or game.desc or ""
                }
            end
        end
    end
    for i, entry in ipairs(entries) do
        local slot, page = (i - 1) % 10, math.floor((i - 1) / 10)
        local rows = math.ceil(math.min(10, #entries - page * 10) / 5)
        local height = rows * 216 + (rows - 1) * 16
        entry.page, entry.w, entry.h = page + 1, 162, 216
        entry.x = (W - 898) / 2 + (slot % 5) * 184
        entry.y = 56 + (H - 56 - height) / 2 + math.floor(slot / 5) * 232
        local _, art = UnifiedGambling.UI.CoverMaterial(entry.id)
        entry.cover = art
        if art then entry.vertices = coverVertices(entry, art) end
    end
    return entries
end

if UI.Mode == "menu" then
    UI.Entries = UI.BuildMenuEntries()
    UI.MenuPage = math.Clamp(UI.MenuPage or 1, 1, UI.PageCount())
end

function UI.OpenMenu(cab)
    begin(cab, "menu")
    UI.Entries = UI.BuildMenuEntries()
    UI.MenuPage = math.Clamp(UI.MenuPage or 1, 1, UI.PageCount())
end

local function noPaint() end

function UI.OpenGame(cab, id)
    if not MutinyCabinets.Playable(id) then return UI.OpenMenu(cab) end
    begin(cab, "game")
    local frame = vgui.Create("EditablePanel")
    frame:SetSize(RW, RH)
    frame:SetPos(0, 0)
    frame:SetPaintedManually(true)
    frame.Paint = noPaint
    UI.Game = frame
    local L = launcher()
    local session = L and L.Begin(id, {
        manual = true, back = "Back to games",
        retry = function() if UI.Cabinet == cab then UI.OpenGame(cab, id) end end,
        backTo = function() if UI.Cabinet == cab then UI.Activate("games") end end,
    })
    UI.Launch = session
    if session then L.Layout(session, W, H) end
    UnifiedGambling.Games.Create(id, frame, function(panel, _, reason, message)
        if UI.Game ~= frame then
            if IsValid(panel) then panel:Remove() end
            return
        end
        if not panel then
            if session and L.Locked(reason) then return L.Lock(session, reason, message) end
            if session then return L.Fail(session, reason == "busy" and message or nil) end
            pick(cab, "")
            UI.OpenMenu(cab)
            return
        end
        panel:SetPos(0, 0)
        panel:SetSize(RW, RH)
        panel:InvalidateLayout(true)
        frame.Panel = panel
        if session then L.Bind(session, panel) end
        M.DisablePanelInput(frame)
        UI.InputSweepAt = RealTime() + 0.5
        if panel.OnSwitchedTo then panel:OnSwitchedTo() end
    end)
    UnifiedGambling.NotifyGameChange(id)
end

local function within(panel, root)
    while IsValid(panel) do
        if panel == root then return true end
        panel = panel:GetParent()
    end
    return false
end

local function blocked()
    if gui.IsGameUIVisible() or gui.IsConsoleVisible() or UI.ChatOpen or not system.HasFocus() then return true end
    if IsValid(vgui.GetKeyboardFocus()) then return true end
    local hovered = vgui.GetHoveredPanel()
    while IsValid(hovered) and hovered ~= vgui.GetWorldPanel() do
        if hovered:IsPopup() then return true end
        hovered = hovered:GetParent()
    end
    return false
end

function UI.Hit(x, y)
    if M.Contains(x, y, buttons.leave) then return "leave" end
    if UI.Mode == "game" and M.Contains(x, y, buttons.games) then return "games" end
    if UI.Mode == "menu" then
        local page = UI.MenuPage or 1
        if not UI.Choosing then
            if page > 1 and M.Contains(x, y, pageButtons.previous) then return "page_previous" end
            if page < UI.PageCount() and M.Contains(x, y, pageButtons.next) then return "page_next" end
        end
        for _, entry in ipairs(UI.Entries or {}) do
            if entry.page == page and entry.playable and not UI.Choosing and M.Contains(x, y, entry) then return entry.id end
        end
    elseif M.Contains(x, y, {x = 0, y = 0, w = W, h = H}) then
        local L, session = launcher(), UI.Launch
        if L and session and L.Alive(session) then
            local action = L.Hover(session, x, y)
            return action and "launch_" .. action or nil
        end
        local html = htmlPanel()
        if not IsValid(html) or html:IsLoading() then return end
        return "browser"
    end
end

function UI.Activate(action)
    local cab = UI.Cabinet
    if not IsValid(cab) then return end
    if action == "leave" then
        UI.CancelPointer()
        leave(cab)
    elseif action == "games" then
        pick(cab, "")
        UI.OpenMenu(cab)
    elseif action == "launch_retry" or action == "launch_act" or action == "launch_back" then
        local L = launcher()
        if L and UI.Launch then L.Action(UI.Launch, action:sub(8)) end
    elseif (action == "page_previous" or action == "page_next") and UI.Mode == "menu" and not UI.Choosing then
        UI.MenuPage = math.Clamp((UI.MenuPage or 1) + (action == "page_next" and 1 or -1), 1, UI.PageCount())
        UI.CancelPointer()
    elseif C.Games[action] and UI.Mode == "menu" and not UI.Choosing then
        for _, entry in ipairs(UI.Entries or {}) do
            if entry.id == action and entry.page == (UI.MenuPage or 1) and entry.playable then
                UI.Choosing = RealTime()
                pick(cab, action)
                return
            end
        end
    end
end

hook.Add("Think", "MutinyCabinets.Input", function()
    local cab = UI.Cabinet
    if not UI.Mode then return end
    local ply = LocalPlayer()
    if not IsValid(cab) or not IsValid(ply) or not ply:Alive()
        or (RealTime() > UI.GraceUntil and (cab:GetOccupant() ~= ply or ply:GetVehicle() ~= cab:GetSeat())) then
        UI.CloseAll()
        return
    end
    local html = htmlPanel()
    local game = UI.Game
    local L = launcher()
    if L and UI.Launch then
        L.Tick(UI.Launch)
        if UI.Launch.done or UI.Launch.ended then UI.Launch = nil end
    end
    if IsValid(game) then
        local now = RealTime()
        if now >= (UI.InputSweepAt or 0) or within(vgui.GetHoveredPanel(), game) or within(vgui.GetKeyboardFocus(), game) then
            UI.InputSweepAt = now + 0.5
            M.DisablePanelInput(game)
        end
    end
    local left, right = input.IsMouseDown(MOUSE_LEFT), input.IsMouseDown(MOUSE_RIGHT)
    if blocked() then
        if UI.MouseX or UI.Pressed then UI.CancelPointer() end
        UI.LeftDown, UI.RightDown = left, right
        UI.DragX, UI.DragY, UI.LookX, UI.LookY = nil, nil, 0, 0
        return
    end
    if not vgui.CursorVisible() then gui.EnableScreenClicker(true) end
    local mx, my = gui.MousePos()
    if right then
        if not UI.RightDown then UI.CancelPointer() end
        if UI.DragX then
            UI.LookX = math.Clamp((UI.LookX or 0) - (mx - UI.DragX) * 0.2, -100, 100)
            UI.LookY = math.Clamp((UI.LookY or 0) + (my - UI.DragY) * 0.2, -45, 45)
        end
        UI.DragX, UI.DragY = mx, my
        UI.LeftDown, UI.RightDown = left, right
        return
    end
    if UI.RightDown then
        UI.DragX, UI.DragY, UI.LookX, UI.LookY = nil, nil, 0, 0
        UI.RightDown, UI.LeftDown = false, left
        return
    end
    local x, y = M.Project(cab, UI.ViewOrigin or EyePos(), gui.ScreenToVector(mx, my))
    local action = UI.Hit(x, y)
    local bx, by = action == "browser" and x or -1, action == "browser" and y or -1
    if IsValid(html) and (bx ~= UI.MouseX or by ~= UI.MouseY) then M.Pointer(html, "move", bx, by) end
    UI.MouseX, UI.MouseY, UI.Hover = bx, by, action
    if left and not UI.LeftDown then
        UI.Pressed = action
        if action == "browser" then M.Pointer(html, "down", bx, by) end
    elseif not left and UI.LeftDown then
        local pressed = UI.Pressed
        UI.Pressed = nil
        if pressed == "browser" then
            M.Pointer(html, "up", bx, by)
        elseif pressed and pressed == action then
            UI.Activate(action)
        end
    end
    UI.LeftDown = left
    if UI.Choosing and RealTime() - UI.Choosing > 5 then UI.Choosing = nil end
end)

hook.Add("PreRender", "MutinyCabinets.OwnTexture", function()
    local html = htmlPanel()
    if IsValid(html) then html:UpdateHTMLTexture() end
end)

hook.Add("StartChat", "MutinyCabinets.Chat", function() UI.ChatOpen = true end)
hook.Add("FinishChat", "MutinyCabinets.Chat", function() UI.ChatOpen = false end)
hook.Add("ShutDown", "MutinyCabinets.Close", UI.CloseAll)
hook.Add("EntityRemoved", "MutinyCabinets.Close", function(ent, fullUpdate)
    if not fullUpdate and UI.Cabinet == ent then UI.CloseAll() end
end)

concommand.Add("mutiny_cabinet_preview", function(_, _, args)
    local mode = args[1]
    MutinyDelivery.Require("cabinets.preview", function(P) P.Command(mode) end)
end)

net.Receive("MutinyCabinets.Open", function()
    local cab = net.ReadEntity()
    if IsValid(cab) then UI.OpenMenu(cab) end
end)
net.Receive("MutinyCabinets.Play", function()
    local cab, id = net.ReadEntity(), net.ReadString()
    if IsValid(cab) and cab == UI.Cabinet then UI.OpenGame(cab, id) end
end)
net.Receive("MutinyCabinets.Close", function()
    local cab = net.ReadEntity()
    if cab == UI.Cabinet then UI.CloseAll() end
end)

hook.Add("CalcVehicleView", "MutinyCabinets.View", function(veh, ply, view)
    local cab = UI.Cabinet
    if ply ~= LocalPlayer() or not IsValid(cab) or cab:GetSeat() ~= veh then return end
    local origin = cab:LocalToWorld(C.View.pos)
    local angles = (cab:LocalToWorld(C.View.target) - origin):Angle()
    angles.y = angles.y + (UI.LookX or 0)
    angles.p = angles.p + (UI.LookY or 0)
    UI.ViewOrigin = origin
    return { origin = origin, angles = angles, fov = C.View.fov, drawviewer = false }
end)

local menuFonts = {}
local function menuFont(text, size, width)
    local key = text .. ":" .. size .. ":" .. width
    if menuFonts[key] then return menuFonts[key] end
    while size > 12 do
        surface.SetFont(BF(size))
        if surface.GetTextSize(text) <= width then break end
        size = size - 1
    end
    menuFonts[key] = BF(size)
    return menuFonts[key]
end

function UI.DrawMenu(entries, hover, choosing, page)
    if not entries then entries, hover, choosing = UI.Entries or {}, UI.Hover, UI.Choosing end
    page = math.Clamp(page or UI.MenuPage or 1, 1, UI.PageCount(entries))
    local theme = XeninUI and XeninUI.Theme or {}
    local shared = UnifiedGambling and UnifiedGambling.UI or {}
    local primary, background = theme.Primary or PANEL, theme.Background or PAGE
    local text, muted = shared.TextPrimary or TEXT, shared.Muted or MUTED
    surface.SetDrawColor(background)
    surface.DrawRect(0, 0, W, H)
    surface.SetDrawColor(primary)
    surface.DrawRect(0, 0, W, 56)
    draw.SimpleText("Games", BF(24), 24, 28, text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    local hovered = hover and hubGame(hover)
    if choosing or hovered then
        draw.SimpleText(choosing and "Opening game..." or hovered.name, BF(18), 132, 28, muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    if UI.PageCount(entries) > 1 then
        draw.SimpleText(page .. " / " .. UI.PageCount(entries), BF(16), W - 80, 28, text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        for id, rect in pairs(pageButtons) do
            local enabled = not choosing and (id == "previous" and page > 1 or id == "next" and page < UI.PageCount(entries))
            draw.RoundedBox(4, rect.x, rect.y, rect.w, rect.h, enabled and hover == "page_" .. id and (shared.Raised or RAISED) or primary)
            draw.NoTexture()
            surface.SetDrawColor(enabled and text or muted)
            for _, shape in ipairs(chevrons[id]) do surface.DrawPoly(shape) end
        end
    end
    local ready = true
    for _, entry in ipairs(entries) do
        if entry.page == page then
            local c = shared.GameColor and shared.GameColor(entry.id) or entry.game.color or text
            if hover == entry.id and entry.playable and not choosing then
                draw.RoundedBox(8, entry.x - 3, entry.y - 3, entry.w + 6, entry.h + 6, c)
            end
            draw.RoundedBox(6, entry.x, entry.y, entry.w, entry.h, primary)
            local mat = entry.cover and UnifiedGambling.UI.CoverMaterial(entry.id)
            if mat then
                surface.SetMaterial(mat)
                surface.SetDrawColor(255, 255, 255, entry.playable and 255 or 90)
                surface.DrawPoly(entry.vertices)
            else
                if entry.cover then ready = false end
                gameIcon(entry.id, entry.x + (entry.w - 72) / 2, entry.y + 42, 72, entry.playable and c or muted)
                draw.SimpleText(entry.game.name, menuFont(entry.game.name, 19, entry.w - 20), entry.x + entry.w / 2,
                    entry.y + entry.h - 44, text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            if not entry.playable then
                draw.RoundedBox(4, entry.x + 8, entry.y + entry.h - 30, entry.w - 16, 22, background)
                draw.SimpleText("Unavailable", BF(14), entry.x + entry.w / 2, entry.y + entry.h - 19, muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end
    end
    return ready
end

local function drawControls()
    local theme = XeninUI and XeninUI.Theme or {}
    local shared = UnifiedGambling and UnifiedGambling.UI or {}
    local text, muted = shared.TextPrimary or TEXT, shared.Muted or MUTED
    for id, rect in pairs(buttons) do
        if id == "leave" or UI.Mode == "game" then
            surface.SetDrawColor(UI.Hover == id and (shared.Raised or RAISED) or (theme.Primary or PANEL))
            surface.DrawRect(rect.x, rect.y, rect.w, rect.h)
            local label = id == "games" and "Games" or "Stand up"
            draw.SimpleText(label, BF(20), rect.x + rect.w / 2,
                rect.y + rect.h / 2, text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
    draw.SimpleText("Right-drag to look around", BF(16), W / 2, H + 38, muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local SCREEN_ANG = M.Angle
local scale = C.Screen.w / W
local topScale = C.Topper.w / W
local topH = math.floor(C.Topper.h / topScale)
local sideBadges = {{Vector(4, 17.12, 60), Angle(0, 180, 90)}, {Vector(-7, -17.12, 60), Angle(0, 0, 90)}}
local titleFonts = {}

local function titleFont(label, width)
    if titleFonts[label] then return titleFonts[label] end
    local size = 64
    repeat
        surface.SetFont(BF(size))
        if surface.GetTextSize(label) <= width then break end
        size = size - 2
    until size <= 32
    titleFonts[label] = BF(size)
    return titleFonts[label]
end

local brandLetters, brandWidth
local function drawWordmark(cx, cy, color)
    local font = MutinyHUD and MutinyHUD.Font and MutinyHUD.Font(72, 1) or BF(72)
    if not brandLetters then
        brandLetters, brandWidth = {}, 0
        surface.SetFont(font)
        for letter in string.gmatch("MUTINY", ".") do
            local width = surface.GetTextSize(letter)
            brandLetters[#brandLetters + 1] = {text = letter, x = brandWidth}
            brandWidth = brandWidth + width + 7
        end
        brandWidth = brandWidth - 7
    end
    for _, letter in ipairs(brandLetters) do
        draw.SimpleText(letter.text, font, cx - brandWidth / 2 + letter.x, cy, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

function UI.DrawTopper(id, game, detail)
    local theme = XeninUI and XeninUI.Theme or {}
    local shared = UnifiedGambling and UnifiedGambling.UI or {}
    local text = shared.TextPrimary or TEXT
    local logo = MutinyHUD and MutinyHUD.Icon and MutinyHUD.Icon("mutiny_logo")
    detail = detail ~= false
    game = game or id ~= "" and hubGame(id)
    surface.SetDrawColor(theme.Background or PAGE)
    surface.DrawRect(0, 0, W, topH)
    if game then
        local accent = shared.GameColor and shared.GameColor(id) or game.color or text
        gameIcon(id, 40, (topH - 80) / 2, 80, accent)
        if detail then draw.SimpleText(game.name, titleFont(game.name, W - 280), 150, topH / 2, text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER) end
        if logo then
            surface.SetMaterial(logo)
            surface.SetDrawColor(text)
            surface.DrawTexturedRect(W - 92, (topH - 56) / 2, 56, 56)
        end
    else
        if logo then
            if detail or brandWidth then
                if detail then drawWordmark(W / 2 + 70, topH / 2, text) end
                surface.SetMaterial(logo)
                surface.SetDrawColor(text)
                surface.DrawTexturedRect(W / 2 + 70 - brandWidth / 2 - 136, (topH - 104) / 2, 104, 104)
            end
        elseif detail then
            drawWordmark(W / 2, topH / 2, text)
        end
    end
end

local function attract(cab, id, game, occupant)
    surface.SetDrawColor(BLACK)
    surface.DrawRect(0, 0, W, H)
    if game then
        local c = game.color or TEXT
        gameIcon(id, W / 2 - 80, 110, 160, c, true)
        draw.SimpleText(game.name, BF(64), W / 2, 330, c, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        if IsValid(occupant) then draw.SimpleText(occupant:Nick(), BF(30), W / 2, 395, MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) end
    elseif IsValid(occupant) then
        draw.SimpleText(occupant:Nick(), BF(52), W / 2, H / 2 - 26, TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Choosing a game", BF(30), W / 2, H / 2 + 34, MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    else
        draw.SimpleText("MUTINY", BF(96), W / 2, H / 2 - 28, TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Sit down to play", BF(30), W / 2, H / 2 + 50, MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

local function fit(text, font, width)
    local ui = UnifiedGambling and UnifiedGambling.UI
    return ui and ui.FitText and ui.FitText(text, font, width) or text
end

local function ago(row, now)
    local seconds = math.max(0, math.floor(now - (row.at or now)))
    local bucket = seconds < 60 and seconds or seconds < 3600 and 60 + math.floor(seconds / 60) or 200 + math.floor(seconds / 3600)
    if row.agoBucket ~= bucket then
        row.agoBucket = bucket
        row.agoText = seconds < 5 and "Just now" or seconds < 60 and seconds .. "s ago" or seconds < 3600 and math.floor(seconds / 60) .. "m ago" or math.floor(seconds / 3600) .. "h ago"
    end
    return row.agoText
end

local playing = setmetatable({}, {__mode = "k"})
local function playingLabel(occupant)
    local nick = occupant:Nick()
    local row = playing[occupant]
    if not row or row[1] ~= nick then
        row = {nick, nick .. " is playing"}
        playing[occupant] = row
    end
    return row[2]
end

local function spectatorCard(id, game, occupant, s, note, busy, detail, now)
    surface.SetDrawColor(CARD_BG)
    surface.DrawRect(0, 0, W, H)
    local accent = game.color or TEXT
    local cardX, cardY, cardW, cardH = 48, 60, 315, 420
    local ui = UnifiedGambling and UnifiedGambling.UI
    if not (ui and ui.DrawCover and ui.DrawCover(id, cardX, cardY, cardW, cardH, 14)) then
        draw.RoundedBox(14, cardX, cardY, cardW, cardH, RAISED)
        gameIcon(id, cardX + 78, cardY + 130, 160, accent)
    end
    local x = cardX + cardW + 44
    local width = W - x - 48
    draw.SimpleText(fit(game.name, BF(46), width), BF(46), x, cardY + 24, TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if IsValid(occupant) then draw.SimpleText(fit(playingLabel(occupant), BF(26), width), BF(26), x, cardY + 72, MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER) end
    local history = detail and s and s.history
    if history and #history > 0 then
        draw.SimpleText("Recent spins", BF(20), x, cardY + 128, CARD_DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        for i = 1, math.min(4, #history) do
            local row = history[i]
            local y = cardY + 150 + (i - 1) * 48
            draw.RoundedBox(8, x, y, width, 40, CARD_ROW)
            draw.SimpleText(ago(row, now), BF(20), x + 16, y + 20, CARD_DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            if row.win > 0 then
                if row.winValue ~= row.win then row.winValue, row.winText = row.win, money(row.win) end
                draw.SimpleText(row.winText, BF(24), x + width - 16, y + 20, CARD_WIN, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
        end
    end
    if not note then return end
    local barY = cardY + cardH - 6
    draw.SimpleText(fit(note, BF(22), width), BF(22), x, busy and barY - 24 or cardY + cardH - 14, MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if busy then
        draw.RoundedBox(3, x, barY, width, 6, CARD_TRACK)
        local phase = (now % 1.6) / 1.6
        local a, b = math.max(0, phase * 1.28 - 0.28) * width, math.min(1, phase * 1.28) * width
        if b - a >= 1 then draw.RoundedBox(3, x + a, barY, b - a, 6, accent) end
    end
end

local function statusPill(note)
    local font = BF(22)
    surface.SetFont(font)
    local width = surface.GetTextSize(note) + 36
    draw.RoundedBox(10, 16, H - 60, width, 44, PILL)
    draw.SimpleText(note, font, 34, H - 38, TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end


local transforms = setmetatable({}, {__mode = "k"})
local function transform(cab)
    local pos, ang = cab:GetPos(), cab:GetAngles()
    local f = transforms[cab]
    if f and f.config == C.Screen and f.x == pos.x and f.y == pos.y and f.z == pos.z and f.p == ang.p and f.yaw == ang.y and f.r == ang.r then return f, pos end
    f = f or {badges = {}, strips = {}}
    transforms[cab] = f
    local screen, strips = C.Screen, C.Strips
    f.config, f.x, f.y, f.z, f.p, f.yaw, f.r = screen, pos.x, pos.y, pos.z, ang.p, ang.y, ang.r
    f.screen = cab:LocalToWorld(screen.pos)
    f.center = cab:LocalToWorld(Vector(screen.pos.x + 3, screen.pos.y + screen.w / 2, screen.pos.z - screen.h / 2))
    f.topper = cab:LocalToWorld(C.Topper.pos)
    f.angle = cab:LocalToWorldAngles(SCREEN_ANG)
    f.forward = cab:GetForward()
    f.screenDot = f.screen:Dot(f.forward)
    for i, badge in ipairs(sideBadges) do
        local row = f.badges[i] or {}
        row.pos, row.ang = cab:LocalToWorld(badge[1]), cab:LocalToWorldAngles(badge[2])
        row.up = row.ang:Up()
        row.dot = row.pos:Dot(row.up)
        f.badges[i] = row
    end
    for i, side in ipairs({-1, 1}) do f.strips[i] = cab:LocalToWorld(Vector(strips.x, side * strips.y - strips.w / 2, strips.top)) end
    return f, pos
end

local mainOrigin, mainFrame = Vector(0, 0, 0), -10
hook.Add("RenderScene", "MutinyCabinets.View", function(origin)
    if origin then
        mainOrigin:Set(origin)
        mainFrame = FrameNumber()
    end
end)

UI.DrawStats = {main = 0, other = 0, hidden = 0, occluded = 0}
local drawStats = UI.DrawStats

local function noteView(view, eye, frame)
    if view.frame == frame then return end
    view.frame = frame
    view.origin:Set(eye)
    view.forward:Set(EyeVector())
    local setup = render.GetViewSetup()
    local fov, aspect = setup and setup.fov, setup and setup.aspect
    if fov and aspect and fov >= 1 and fov <= 179 and aspect > 0 then view.tan = math.tan(math.rad(fov) / 2) / aspect end
end

local occlusion = setmetatable({}, {__mode = "k"})
local occlusionTrusted = false
local function occluded(cab, center, now)
    local row = occlusion[cab]
    if not row then
        row = {handle = util.GetPixelVisibleHandle(), visibleAt = now, queriedAt = now}
        occlusion[cab] = row
    end
    if now - row.queriedAt > 0.25 then row.visibleAt = now end
    row.queriedAt = now
    local amount = util.PixelVisible(center, 12, row.handle)
    if amount and amount > 0 then row.visibleAt, occlusionTrusted = now, true end
    local gap = now - row.visibleAt
    return occlusionTrusted and gap > 0.4, occlusionTrusted and gap > 0.1
end

local function winText(s)
    if s.winValue ~= s.win then s.winValue, s.winText = s.win, money(s.win) end
    return s.winText
end

function MutinyCabinets.DrawCabinet(cab)
    local eye = EyePos()
    local f, pos = transform(cab)
    if pos:DistToSqr(eye) > C.DrawRange * C.DrawRange then return end
    local frame, now = FrameNumber(), RealTime()
    local preview = MutinyCabinets.PreviewRendering
    local main = not preview and (mainFrame < frame - 1 or eye:DistToSqr(mainOrigin) < 1)
    local view = S.view
    if main then
        drawStats.main = drawStats.main + 1
        if view then noteView(view, eye, frame) end
    else
        drawStats.other = drawStats.other + 1
    end
    local distance = f.center:Distance(eye)
    local fraction = S.ViewFraction and S.ViewFraction(distance) or 1
    local pixels = main and fraction * ScrH() or math.huge
    local front = eye:Dot(f.forward) > f.screenDot
    local id = cab:GetGameId()
    local occupant = cab:GetOccupant()
    local s = S.cabs[cab]
    if id == "" and s and s.echo and s.gameId and not IsValid(occupant) then id = s.gameId end
    local game = id ~= "" and hubGame(id) or nil

    local themes = MutinyCabinets.Themes
    local accent = themes and themes.Get(id)[1] or game and game.color or TEXT
    if themes and game and pixels >= 40 then
        for _, badge in ipairs(f.badges) do
            if eye:Dot(badge.up) > badge.dot then
                cam.Start3D2D(badge.pos, badge.ang, 11 / 500)
                themes.Icon(id, 10, 8, 64, accent)
                cam.End3D2D()
            end
        end
    end
    if not front then return end
    local me = LocalPlayer()
    local own = occupant == me and cab == UI.Cabinet and not preview
    local mat, u, v
    if IsValid(occupant) and occupant == me and not preview then mat, u, v = MutinyCabinets.OwnScreen() end
    if not mat and game then
        local hidden, blocked = false, false
        if not preview then
            if not main or fraction < (S.MinFraction or 0) then
                hidden = true
            elseif distance > 40 then
                hidden, blocked = occluded(cab, f.center, now)
                if hidden then drawStats.occluded = drawStats.occluded + 1 end
            end
        end
        if hidden then drawStats.hidden = drawStats.hidden + 1 end
        mat, u, v = S.ScreenMaterial(cab, hidden, blocked)
    end
    local watching = not own and IsValid(occupant) and occupant ~= me and not preview and game
    local status, note, busy
    if watching and S.ScreenStatus then status, note, busy = S.ScreenStatus(cab) end
    cam.Start3D2D(f.screen, f.angle, scale)
    if own and UI.Mode == "menu" then
        UI.DrawMenu()
    elseif mat and status ~= "card" then
        render.PushFilterMag(TEXFILTER.LINEAR)
        render.PushFilterMin(TEXFILTER.LINEAR)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.SetMaterial(mat)
        surface.DrawTexturedRectUV(0, 0, W, H, 0, 0, u, v)
        render.PopFilterMin()
        render.PopFilterMag()
        if status == "paused" and note and pixels >= 40 then statusPill(note) end
    elseif watching then
        spectatorCard(id, game, occupant, s, pixels >= 40 and note or nil, busy, pixels >= 60, now)
    else
        attract(cab, id, game, occupant)
    end
    if own and UI.Mode == "game" and UI.Launch then
        local L = launcher()
        if L then L.Paint(UI.Launch, W, H) end
    end
    if own then drawControls() end
    if not own and IsValid(occupant) and game and pixels >= 52 then
        draw.SimpleText(occupant:Nick(), BF(26), 4, H + 30, TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if s and s.win and s.win > 0 then draw.SimpleText(winText(s), BF(26), W - 4, H + 30, game.color or TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER) end
    end
    cam.End3D2D()

    cam.Start3D2D(f.topper, f.angle, topScale)
    UI.DrawTopper(id, game, pixels >= 21)
    cam.End3D2D()

    local st = C.Strips
    local alpha = game and 235 or 60
    surface.SetDrawColor(accent.r, accent.g, accent.b, alpha)
    for _, position in ipairs(f.strips) do
        cam.Start3D2D(position, f.angle, 0.1)
        surface.DrawRect(0, 0, st.w * 10, (st.top - st.bottom) * 10)
        cam.End3D2D()
    end
end

