-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/cl_icons.lua
local CDN = "https://cdn.mty.gg"

http._mtyRealFetch = http._mtyRealFetch or http.Fetch
local realFetch = http._mtyRealFetch

http.Fetch = function(url, onSuccess, onFailure, headers)
    if isstring(url) then
        url = url:gsub("^https?://i%.imgur%.com/", CDN .. "/")
        url = url:gsub("^https?://m%.imgur%.com/", CDN .. "/")
        url = url:gsub("^https?://imgur%.com/", CDN .. "/")
    end
    return realFetch(url, onSuccess, onFailure, headers)
end

local function IsImage(head)
    if not head or #head < 6 then return false end
    if head:sub(1, 4) == "\137PNG" then return true end
    if head:sub(1, 2) == "\255\216" then return true end
    if head:sub(1, 6) == "GIF87a" or head:sub(1, 6) == "GIF89a" then return true end
    return false
end

local function ReadHead(path)
    local f = file.Open(path, "rb", "DATA")
    if not f then return end
    local head = f:Read(16)
    f:Close()
    return head
end

local function ClearDir(dir)
    for _, name in ipairs(file.Find(dir .. "/*", "DATA") or {}) do
        file.Delete(dir .. "/" .. name)
    end
end

if file.Read("mty_imgcache.txt", "DATA") ~= "mty_icons_v1" then
    ClearDir("xenin/icons/imgur")
    ClearDir("xenin/icons")
    ClearDir("xenin_deathscreen")
    ClearDir("bluesdecals")
    file.Write("mty_imgcache.txt", "mty_icons_v1")
else
    for _, dir in ipairs({ "xenin/icons", "xenin/icons/imgur" }) do
        for _, name in ipairs(file.Find(dir .. "/*", "DATA") or {}) do
            local path = dir .. "/" .. name
            if not IsImage(ReadHead(path)) then
                file.Delete(path)
            end
        end
    end
end

local function LoadMat(rel)
    local mat = Material("../data/" .. rel, "smooth noclamp")
    if mat and not mat:IsError() then return mat end
end

local failedAt = {}

local function OnCooldown(key)
    return failedAt[key] and CurTime() - failedAt[key] < 30
end

local function Patch()
    XeninUI.CachedIcons = XeninUI.CachedIcons or {}

    for id, v in pairs(XeninUI.CachedIcons) do
        if v == "Loading" or (type(v) == "IMaterial" and v:IsError()) then
            XeninUI.CachedIcons[id] = nil
        end
    end

    local function FetchIcon(tbl, onDone, onFail)
        if not istable(tbl) or not isstring(tbl.id) then return onFail() end

        local id = tbl.id
        local ext = tbl.type or "png"
        local rel = "xenin/icons/imgur/" .. id:lower() .. "." .. ext

        local cached = XeninUI.CachedIcons[id]
        if type(cached) == "IMaterial" and not cached:IsError() then return onDone(cached) end

        if file.Exists(rel, "DATA") then
            if IsImage(ReadHead(rel)) then
                local mat = LoadMat(rel)
                if mat then
                    XeninUI.CachedIcons[id] = mat
                    return onDone(mat)
                end
            end
            file.Delete(rel)
        end

        if OnCooldown(id) then return onFail() end

        local url = tbl.fullURL or (tbl.url or CDN) .. "/" .. id .. "." .. ext
        http.Fetch(url, function(body, _, _, code)
            if code ~= 200 or not IsImage(body) then
                failedAt[id] = CurTime()
                return onFail()
            end

            file.Write(rel, body)

            local mat = LoadMat(rel)
            if not mat then
                file.Delete(rel)
                failedAt[id] = CurTime()
                return onFail()
            end

            failedAt[id] = nil
            XeninUI.CachedIcons[id] = mat
            onDone(mat)
        end, function()
            failedAt[id] = CurTime()
            onFail()
        end)
    end

    function XeninUI:DownloadIcon(pnl, tbl, pnlVar)
        if not tbl then return end

        local p = XeninUI.Promises.new()

        if isstring(tbl) then
            tbl = { { id = tbl } }
        end

        local var = pnlVar or "Icon"
        local i = 1

        local function Attempt()
            if not tbl[i] then
                if IsValid(pnl) then pnl[var] = nil end
                p:reject()
                return
            end

            if ispanel(pnl) and not IsValid(pnl) then
                p:reject()
                return
            end

            pnl[var] = "Loading"
            FetchIcon(tbl[i], function(mat)
                if IsValid(pnl) then pnl[var] = mat end
                p:resolve(mat)
            end, function()
                i = i + 1
                Attempt()
            end)
        end

        Attempt()

        return p
    end

    XeninUI.IconWarmQueue = XeninUI.IconWarmQueue or {}

    local warmScratch = {}

    function XeninUI:WarmIcons(ids)
        if not istable(ids) then return end

        for _, id in ipairs(ids) do
            if isstring(id) and id ~= "" and not XeninUI.CachedIcons[id] then
                XeninUI.IconWarmQueue[#XeninUI.IconWarmQueue + 1] = id
            end
        end

        if #XeninUI.IconWarmQueue == 0 then return end
        if timer.Exists("mty_icons_warm") then return end

        timer.Create("mty_icons_warm", 0.05, 0, function()
            local id = table.remove(XeninUI.IconWarmQueue)
            if not id then
                timer.Remove("mty_icons_warm")
                return
            end

            if XeninUI.CachedIcons[id] then return end

            XeninUI:DownloadIcon(warmScratch, id)
        end)
    end

    function XeninUI:GetIcon(id)
        if type(id) == "IMaterial" then return id end

        local cached = self.CachedIcons[id]
        if cached ~= nil and not (type(cached) == "IMaterial" and cached:IsError()) then
            return cached
        end

        local rel = "xenin/icons/" .. id:lower() .. ".png"

        if file.Exists(rel, "DATA") then
            if IsImage(ReadHead(rel)) then
                local mat = LoadMat(rel)
                if mat then
                    self.CachedIcons[id] = mat
                    return mat
                end
            end
            file.Delete(rel)
        end

        if OnCooldown("g:" .. id) then return end

        self.CachedIcons[id] = "Loading"

        http.Fetch(CDN .. "/" .. id .. ".png", function(body, _, _, code)
            if code ~= 200 or not IsImage(body) then
                self.CachedIcons[id] = nil
                failedAt["g:" .. id] = CurTime()
                return
            end

            file.Write(rel, body)

            local mat = LoadMat(rel)
            if mat then
                self.CachedIcons[id] = mat
            else
                file.Delete(rel)
                self.CachedIcons[id] = nil
                failedAt["g:" .. id] = CurTime()
            end
        end, function()
            self.CachedIcons[id] = nil
            failedAt["g:" .. id] = CurTime()
        end)

        return self.CachedIcons[id]
    end
end

if XeninUI and XeninUI.DownloadIcon then
    Patch()
else
    hook.Add("XeninUI.Loaded", "mty_icons", Patch)
end

