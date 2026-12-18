-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/unifiedgambling/ui/theme.lua
UnifiedGambling.UI = UnifiedGambling.UI or {}

local UI = UnifiedGambling.UI

UI.CornerRadius = 6
UI.CardMargin = 8
UI.DockPad = 16

local THEME_FONTS = {
    {"UnifiedGambling.Tab.Name", 18}, {"UnifiedGambling.Tab.Count", 14}, {"UnifiedGambling.Title", 24}, {"UnifiedGambling.SubTitle", 18},
    {"UnifiedGambling.Body", 14, true}, {"UnifiedGambling.Small", 12}, {"UnifiedGambling.Pill", 12}, {"UnifiedGambling.Meta", 13, true}, {"UnifiedGambling.Button", 16},
    {"UnifiedGambling.History.Title", 28}, {"UnifiedGambling.History.Tab", 14, true}, {"UnifiedGambling.History.Session", 16},
    {"UnifiedGambling.History.Row.Game", 16}, {"UnifiedGambling.History.Row.Amount", 18}, {"UnifiedGambling.History.Row.Info", 14},
    {"UnifiedGambling.Session.Title", 16}, {"UnifiedGambling.Session.Stat", 14}, {"UnifiedGambling.Session.Small", 12},
    {"UnifiedGambling.Leaderboard.Title", 28}, {"UnifiedGambling.Leaderboard.Rank", 32}, {"UnifiedGambling.Leaderboard.Name", 20},
    {"UnifiedGambling.Leaderboard.Stat", 16}, {"UnifiedGambling.Leaderboard.Small", 14}, {"UnifiedGambling.Leaderboard.Tab", 14},
    {"UnifiedGambling.Rakeback.Title", 28}, {"UnifiedGambling.Rakeback.Balance", 48}, {"UnifiedGambling.Rakeback.Label", 16, true},
    {"UnifiedGambling.Rakeback.Value", 18}, {"UnifiedGambling.Rakeback.Btn", 16, true}, {"UnifiedGambling.Rakeback.Small", 13}, {"UnifiedGambling.Rakeback.Rate", 22},
    {"UnifiedGambling.Credits.CardName", 17}, {"UnifiedGambling.Credits.Total", 22, true}, {"UnifiedGambling.Credits.Empty", 20, true},
    {"UnifiedGambling.Credits.Help", 13, true}, {"UnifiedGambling.Credits.Count", 12, true},
    {"UnifiedGambling.Chicken.LockTitle", 32}, {"UnifiedGambling.Chicken.LockBody", 18}, {"UnifiedGambling.Chicken.LockHint", 14},
}

local function themeFonts()
    local S = MutinyUI.M
    for _, f in ipairs(THEME_FONTS) do
        XeninUI:CreateFont(f[1], f[3] and math.max(12, S(f[2])) or f[2])
    end
end
themeFonts()
hook.Add("OnScreenSizeChanged", "UnifiedGambling.ThemeFonts", themeFonts)

UI.Win = Color(46, 204, 113)
UI.Loss = Color(231, 76, 60)
UI.Profit = Color(100, 255, 100)
UI.LossText = Color(255, 100, 100)
UI.Muted = Color(150, 150, 150)
UI.SubMuted = Color(105, 105, 105)
UI.TextPrimary = Color(220, 220, 220)
UI.TextSecondary = Color(180, 180, 180)
UI.Highlight = Color(255, 215, 0)
UI.Coin = Color(255, 205, 64)
UI.Raised = Color(52, 52, 52)
UI.Well = Color(36, 36, 36)

local pageColors = {
    leaderboard = Color(255, 215, 0),
    history = Color(100, 200, 255),
    rakeback = Color(255, 215, 0),
    f4menu = Color(200, 60, 123),
    deposit = Color(255, 215, 0),
    withdraw = Color(255, 215, 0),
    credits_history = Color(255, 215, 0),
}

local pageNames = {
    leaderboard = "Leaderboard",
    history = "History",
    rakeback = "Rakeback",
    f4menu = "Back to F4",
    all = "All Games",
    deposit = "Deposit",
    withdraw = "Withdraw",
    credits_history = "Credits History",
}

local pageIcons = {
    leaderboard = "rFFulJK",
    history = "rKPSnOg",
    rakeback = "X9SXBLq",
    f4menu = "J7alB0X",
}

local pageDescs = {
    leaderboard = "Top earners by stat",
    history = "Browse past games",
    rakeback = "MVP+ house-edge rewards",
    deposit = "Items to credits",
    withdraw = "Credits to items",
    credits_history = "Your credits activity",
}
local index, indexed, indexedCount = {}, nil, 0
local function findGame(id)
    local games = UnifiedGambling.Config and UnifiedGambling.Config.Games
    if not games then return nil end
    local n = #games
    if indexed ~= games or indexedCount ~= n then
        index = {}
        for _, g in ipairs(games) do index[g.id] = g end
        indexed, indexedCount = games, n
    end
    return index[id]
end
UI.FindGame = findGame

function UI.GameColor(id)
    local g = findGame(id)
    if g and g.color then return g.color end
    return pageColors[id] or UI.TextPrimary
end

function UI.GameName(id)
    local g = findGame(id)
    if g and g.name then return g.name end
    return pageNames[id] or tostring(id or "Unknown")
end

function UI.GameIcon(id)
    local g = findGame(id)
    if g and g.icon then return g.icon end
    return pageIcons[id]
end

function UI.GameDesc(id)
    local g = findGame(id)
    if g and g.desc then return g.desc end
    return pageDescs[id] or ""
end

function UI.MedalColor(rank)
    if rank == 1 then return Color(255, 215, 0) end
    if rank == 2 then return Color(192, 192, 192) end
    if rank == 3 then return Color(205, 127, 50) end
    return Color(60, 60, 60)
end

UI.MaxWinX = UI.MaxWinX or {}

local sheetMaterials, sheetRetry = {}, {}

local function coverOf(id)
    local game = findGame(id)
    local cover = game and game.cover
    if not istable(cover) or not isstring(cover.sheet) or not istable(cover.uv) then return end
    local art = cover.art
    if not art then
        local uv = cover.uv
        art = {cover.sheet, tonumber(uv[1]) or 0, tonumber(uv[2]) or 0, tonumber(uv[3]) or 1, tonumber(uv[4]) or 1}
        cover.art = art
    end
    return cover.sheet, art
end

function UI.CoverMaterial(id)
    local sheet, art = coverOf(id)
    if not sheet then return end
    local mat = sheetMaterials[sheet]
    if mat then return mat, art end
    if (sheetRetry[sheet] or 0) > RealTime() then return nil, art end
    sheetRetry[sheet] = RealTime() + 0.5
    mat = MutinyHUD and MutinyHUD.Icon and MutinyHUD.Icon(sheet) or nil
    if mat and mat:IsError() then mat = nil end
    sheetMaterials[sheet] = mat
    return mat, art
end

hook.Add("UnifiedGambling.CatalogUpdated", "UnifiedGambling.CoverSheets", function(rows)
    local seen = {}
    for _, row in ipairs(rows) do
        local sheet = istable(row.cover) and row.cover.sheet
        if isstring(sheet) and not seen[sheet] then
            seen[sheet] = true
            UI.CoverMaterial(row.id)
        end
    end
end)

function UI.CoverURL(id)
    local sheet, art = coverOf(id)
    if not sheet then return end
    return "https://cdn.mty.gg/" .. sheet .. ".png", art
end

local polyCache, polyCount = {}, 0
local corners = {{1, 0, -90}, {1, 1, 0}, {0, 1, 90}, {0, 0, 180}}
local function coverPoly(art, x, y, w, h, r)
    local key = art[1] .. ":" .. art[2] .. ":" .. art[5] .. ":" .. x .. ":" .. y .. ":" .. w .. ":" .. h .. ":" .. r
    local poly = polyCache[key]
    if poly then return poly end
    if polyCount >= 256 then polyCache, polyCount = {}, 0 end
    poly = {}
    local du, dv = art[4] - art[2], art[5] - art[3]
    for _, corner in ipairs(corners) do
        local cx, cy = corner[1] == 1 and w - r or r, corner[2] == 1 and h - r or r
        for step = 0, 4 do
            local angle = math.rad(corner[3] + step * 22.5)
            local px, py = cx + math.cos(angle) * r, cy + math.sin(angle) * r
            poly[#poly + 1] = {x = x + px, y = y + py, u = art[2] + du * px / w, v = art[3] + dv * py / h}
        end
    end
    polyCache[key] = poly
    polyCount = polyCount + 1
    return poly
end

function UI.DrawCover(id, x, y, w, h, r, alpha)
    local mat, art = UI.CoverMaterial(id)
    if not mat then return false end
    x, y, w, h = math.floor(x + 0.5), math.floor(y + 0.5), math.floor(w + 0.5), math.floor(h + 0.5)
    surface.SetMaterial(mat)
    surface.SetDrawColor(255, 255, 255, alpha or 255)
    surface.DrawPoly(coverPoly(art, x, y, w, h, math.max(1, math.floor((r or 0) + 0.5))))
    draw.NoTexture()
    return true
end

local loadFonts = {}
function UI.LoadFont(px)
    local size = math.max(10, math.floor(px * 1.379 - 2 + 0.5))
    local name = loadFonts[size]
    if name then return name end
    name = "UnifiedGambling.Load." .. size
    XeninUI:CreateFont(name, size)
    loadFonts[size] = name
    return name
end

local fitCache, fitCount = {}, 0
function UI.FitText(text, font, width)
    width = math.floor(width)
    local byFont = fitCache[font]
    local byWidth = byFont and byFont[width]
    local fitted = byWidth and byWidth[text]
    if fitted then return fitted end
    if fitCount >= 256 then fitCache, fitCount, byFont, byWidth = {}, 0, nil, nil end
    if not byFont then byFont = {} fitCache[font] = byFont end
    if not byWidth then byWidth = {} byFont[width] = byWidth end
    surface.SetFont(font)
    fitted = text
    if surface.GetTextSize(text) > width then
        local cut = text
        while #cut > 1 do
            cut = cut:sub(1, -2):gsub("%s+$", "")
            if surface.GetTextSize(cut .. "...") <= width then break end
        end
        fitted = cut .. "..."
    end
    byWidth[text] = fitted
    fitCount = fitCount + 1
    return fitted
end

function UI.LoadingChips(id)
    local chips = {}
    local maxWin = id and UI.MaxWinX[id]
    if maxWin then chips[#chips + 1] = "Max win " .. string.Comma(maxWin) .. "x" end
    local counts = UnifiedGambling.PlayerCounts
    local playing = id and counts and tonumber(counts[id]) or 0
    if playing > 0 then chips[#chips + 1] = playing .. " playing" end
    return chips
end

local panelGames, panelGamesSource
function UI.LoadingGameId(panel)
    local games = UnifiedGambling.Config and UnifiedGambling.Config.Games
    if panelGamesSource ~= games then
        panelGames, panelGamesSource = {}, games
        for _, game in ipairs(games or {}) do
            if isstring(game.id) then
                panelGames[game.id:lower():gsub("[^%w]", "")] = game.id
                if isstring(game.name) then panelGames[game.name:lower():gsub("[^%w]", "")] = game.id end
            end
        end
        local cabinets = MutinyCabinets and MutinyCabinets.Config and MutinyCabinets.Config.Games
        for id, game in pairs(cabinets or {}) do
            if istable(game) and isstring(game.panel) then panelGames[game.panel] = id end
        end
    end
    local current = panel
    for _ = 1, 4 do
        if not IsValid(current) then break end
        local class = current.ThisClass
        if isstring(class) then
            if panelGames[class] then return panelGames[class] end
            local flat, best, bestLength = class:lower():gsub("[^%w]", ""), nil, 0
            for key, id in pairs(panelGames) do
                if #key > bestLength and #key >= 4 and not key:find(".", 1, true) and flat:find(key, 1, true) then best, bestLength = id, #key end
            end
            if best then return best end
        end
        current = current:GetParent()
    end
end

