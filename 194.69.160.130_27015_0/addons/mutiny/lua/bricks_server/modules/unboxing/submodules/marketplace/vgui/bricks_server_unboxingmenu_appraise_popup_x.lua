-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/marketplace/vgui/bricks_server_unboxingmenu_appraise_popup_x.lua
local LocalPlayer = LocalPlayer

local OpenPopups = {}
local HIGH_EVIDENCE_THRESHOLD = 0.65
local REQUEST_TIMEOUT = 12
local NOT_ENOUGH_DATA = "Not enough data to appraise this item yet."

local failureCopy = {
    timeout = {
        title = "Appraisal request timed out",
        message = "The appraisal service did not respond in time.",
        retryable = true,
    },
    service_unavailable = {
        title = "Appraisal temporarily unavailable",
        message = "The appraisal service is temporarily unavailable.",
        retryable = true,
    },
    throttled = {
        title = "Appraisal request limited",
        message = "Please wait a moment before requesting another appraisal.",
        retryable = false,
    },
    not_owned = {
        title = "Item not in inventory",
        message = "You can only appraise an item that is currently in your inventory.",
        retryable = false,
    },
    invalid = {
        title = "Item cannot be appraised",
        message = "This item is not eligible for a marketplace appraisal.",
        retryable = false,
    },
    invalid_item = {
        title = "Item cannot be appraised",
        message = "This item is not eligible for a marketplace appraisal.",
        retryable = false,
    },
    error = {
        title = "Appraisal unavailable",
        message = "The appraisal could not be loaded.",
        retryable = false,
    },
}

local function cleanServerText(value, maxLength)
    if not isstring(value) then return "" end
    value = string.gsub(value, "[%c]", " ")
    value = string.Trim(value)
    return string.sub(value, 1, maxLength or 180)
end

local function isFiniteNumber(value)
    value = tonumber(value)
    return value ~= nil and value == value and value > -math.huge and value < math.huge
end

local function networkDataRemaining()
    if not net.BytesLeft then return false end
    local bytes, bits = net.BytesLeft()
    return (tonumber(bytes) or 0) > 0 or (tonumber(bits) or 0) > 0
end

local function wrapText(text, font, maxW)
    surface.SetFont(font)
    local lines = {}
    for paragraph in string.gmatch(text .. "\n", "(.-)\n") do
        if paragraph == "" then
            table.insert(lines, "")
        else
            local line = ""
            for word in string.gmatch(paragraph, "%S+") do
                local trial = line == "" and word or (line .. " " .. word)
                local tw = surface.GetTextSize(trial)
                if tw > maxW and line ~= "" then
                    table.insert(lines, line)
                    line = word
                else
                    line = trial
                end
            end
            if line ~= "" then table.insert(lines, line) end
        end
    end
    return lines
end

local function drawWrapped(text, font, x, y, maxW, color, lineH)
    local lines = wrapText(text, font, maxW)
    for i, line in ipairs(lines) do
        draw.SimpleText(line, font, x, y + (i - 1) * lineH, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end
    return #lines * lineH
end

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

function PANEL:Init()
    self.name = "NIL"
    self.rarity = "NIL"
    self.config = {}
    self.retryCount = 0
end

function PANEL:CreatePopout()
    self.panelWide, self.panelTall = self:GetWide(), self:GetTall()
    self.popoutWide, self.popoutTall = self.panelWide * 0.4, self.panelTall * 0.9

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel(self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall)
    self.popoutPanel.Paint = function(self2, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end
    self.popoutPanel.OnRemove = function()
        self:Remove()
    end

    self.mainPanel = TDLib("XeninUI.Panel", self.popoutPanel)
    self.mainPanel:Stick(FILL)

    self.buttons = TDLib("XeninUI.Panel", self.mainPanel)
    self.buttons:Stick(BOTTOM)
    self.buttons:SetTall(Scale(40))
    self.buttons:DockMargin(Scale(25), 0, Scale(25), Scale(25))
    self.buttons.PerformLayout = function(s, w, h)
        self.closeButton:SetPos(0, 0)
        self.closeButton:SetSize(w, h)
    end

    self.closeButton = vgui.Create("DButton", self.buttons)
    self.closeButton:SetText("")
    self.closeButton:DockMargin(Scale(25), 0, Scale(25), Scale(25))
    self.closeButton.changeAlpha = 0
    self.closeButton.Paint = BRICKS_SERVER.UNBOXING.Func.PaintCloseButton
    self.closeButton.DoClick = self.popoutPanel.ClosePopout

    self.rarityBack = TDLib("bricks_server_raritybox", self.mainPanel)
    self.rarityBack:Stick(FILL)
    self.rarityBack:DockMargin(Scale(25), Scale(25), Scale(25), Scale(25))
    self.rarityBack:SetRarityName(self.rarity or "")
    self.rarityBack:SetCornerRadius(4)

    local panelCol = Color(49, 49, 49, 240)

    self.panelInfo = TDLib("XeninUI.Panel", self.rarityBack)
    self.panelInfo:Stick(FILL)
    self.panelInfo:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.panelInfo.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, panelCol)
    end

    self.itemDisplay = TDLib("bricks_server_unboxing_itemdisplay_x", self.panelInfo)
    self.itemDisplay:SetPos(Scale(-20), Scale(10))
    self.itemDisplay:SetSize(self.popoutWide, self.popoutTall / 2)
    self.itemDisplay:SetIconSizeAdjust(Scale(4))

    local _inspectSkinData = self.instanceDataOverride or (self.key and (BRS_UNBOXING_INVENTORYDATA or {})[self.key])
    if _inspectSkinData and _inspectSkinData.Skin and _inspectSkinData.Skin.material then
        self.itemDisplay:SetInstanceSkin(_inspectSkinData.Skin.material)
    end

    self.itemDisplay:SetItemData(self.ctype or "ITEM", self.config)
    self.itemDisplay:SetAmbientLight(color_black)

    local topInfo = TDLib("DPanel", self.panelInfo)
    topInfo:Stick(TOP)
    topInfo:SetTall(Scale(90))
    topInfo:DockMargin(Scale(4), Scale(4), Scale(4), Scale(4))
    local ntData = self.instanceDataOverride or (self.key and (BRS_UNBOXING_INVENTORYDATA or {})[self.key])
    local nametag = ntData and ntData.Nametag or nil
    local skinName = ntData and ntData.Skin and ntData.Skin.name or nil
    local displayName = self.name
    if skinName then
        displayName = self.name .. " | " .. skinName
    end
    topInfo.Paint = function(s, w, h)
        local yOff = 0
        if nametag then
            draw.SimpleText("\"" .. nametag .. "\"", "BRS_X_Unboxing_18", w / 2, h / 6, Color(255, 170, 50), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            yOff = Scale(14)
        end
        draw.SimpleText(displayName, "BRS_X_Unboxing_20", w / 2, h / 4 + yOff, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(self.rarity, "BRS_X_Unboxing_18", w / 2, h / 2 + yOff, BRICKS_SERVER.Func.GetRarityColor(self.rarityinfo), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.appraisalPanel = TDLib("DPanel", self.panelInfo)
    self.appraisalPanel:Stick(BOTTOM)
    self.appraisalPanel:SetTall(Scale(140))
    self.appraisalPanel.Paint = function(s, w, h)
        draw.RoundedBox(4, 4, 4, w - 8, h - 8, ColorAlpha(color_black, 80))

        if self.loading then
            XeninUI:DrawLoadingCircle(w / 2, h / 2, 22, color_white)
            return
        end

        if self.failed then
            local failure = self.failure or failureCopy.error
            if failure.code == "insufficient_data" then
                draw.SimpleText(NOT_ENOUGH_DATA, "BRS_X_Unboxing_18", w / 2, h / 2, Color(220, 90, 90), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                return
            end

            draw.SimpleText(failure.title or failureCopy.error.title, "BRS_X_Unboxing_18", w / 2, Scale(24), Color(220, 90, 90), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
            drawWrapped(failure.message or failureCopy.error.message, "BRS_X_Unboxing_12", Scale(18), Scale(58), w - Scale(36), Color(210, 210, 210), Scale(16))
            return
        end

        local r = self.result
        if not r then return end

        local format = BRICKS_SERVER.UNBOXING.Func.FormatCurrency
        local perUnit = r.per_unit == true
        draw.SimpleText(perUnit and "Estimated Value per Item" or "Estimated Value", "BRS_X_Unboxing_14", w / 2, Scale(12), Color(180, 180, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        draw.SimpleText(format(r.estimated_value or 0), "BRS_X_Unboxing_24", w / 2, Scale(30), Color(120, 230, 140), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

        local unitSuffix = perUnit and " per item" or ""
        draw.SimpleText("Likely value range" .. unitSuffix .. ": " .. format(r.low_value or 0) .. " to " .. format(r.high_value or 0), "BRS_X_Unboxing_12", w / 2, Scale(70), Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    end

    self.retryButton = vgui.Create("DButton", self.appraisalPanel)
    self.retryButton:SetText("")
    self.retryButton:SetSize(Scale(150), Scale(34))
    self.retryButton:SetPos((self.appraisalPanel:GetWide() - self.retryButton:GetWide()) / 2, Scale(96))
    self.retryButton:SetVisible(false)
    self.retryButton.changeAlpha = 0
    self.retryButton.Paint = function(s, w, h)
        local ready = CurTime() >= (self.retryAvailableAt or 0)
        if ready and not s:IsDown() and s:IsHovered() then
            s.changeAlpha = math.Clamp(s.changeAlpha + 10, 0, 255)
        else
            s.changeAlpha = math.Clamp(s.changeAlpha - 10, 0, 255)
        end

        draw.RoundedBox(4, 0, 0, w, h, ready and BRICKS_SERVER.Func.GetTheme(5) or BRICKS_SERVER.Func.GetTheme(3))
        if ready then
            surface.SetAlphaMultiplier(s.changeAlpha / 255)
            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(4))
            surface.SetAlphaMultiplier(1)
            BRICKS_SERVER.Func.DrawClickCircle(s, w, h, BRICKS_SERVER.Func.GetTheme(4), 8)
        end

        local label = "Retry"
        if not ready then
            label = "Retry in " .. math.max(1, math.ceil((self.retryAvailableAt or 0) - CurTime())) .. "s"
        end
        draw.SimpleText(label, "BRS_X_Unboxing_14", w / 2, h / 2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.retryButton.DoClick = function()
        if CurTime() < (self.retryAvailableAt or 0) then return end
        self:RequestData(true)
    end
    self.appraisalPanel.PerformLayout = function(s, w)
        if IsValid(self.retryButton) then
            self.retryButton:SetPos((w - self.retryButton:GetWide()) / 2, Scale(96))
        end
    end

    self:RequestData()
end

function PANEL:GetRequestTimerName()
    return "BRS_UNBOXING_APPRAISAL_TIMEOUT_" .. tostring(self)
end

function PANEL:SetFailure(code, message, retryAfter)
    code = cleanServerText(code, 48)
    if code == "" then code = "error" end

    if code == "insufficient_data" then
        self.failure = {
            code = code,
            title = NOT_ENOUGH_DATA,
            message = "",
            retryable = false,
        }
    else
        local defaults = failureCopy[code] or failureCopy.error
        local serverMessage = cleanServerText(message, 180)
        self.failure = {
            code = code,
            title = defaults.title,
            message = serverMessage ~= "" and serverMessage or defaults.message,
            retryable = defaults.retryable and self.retryCount < 1,
        }
    end

    self.loading = false
    self.failed = true
    self.result = nil
    self.retryAvailableAt = CurTime() + math.max(0, tonumber(retryAfter) or 0)

    if IsValid(self.retryButton) then
        self.retryButton:SetVisible(self.failure.retryable == true)
    end
end

function PANEL:ApplyResponse(result, metadata)
    timer.Remove(self:GetRequestTimerName())

    metadata = metadata or {}
    local status = cleanServerText(metadata.status, 48)
    if status == "" then
        status = result and "ok" or "insufficient_data"
    end

    if not result then
        self:SetFailure(status, metadata.message, metadata.retry_after)
        return
    end

    result.protocol_version = metadata.protocol_version
    result.status = status
    result.as_of = tonumber(metadata.as_of) or 0
    result.interval_level = tonumber(metadata.interval_level) or 0
    if metadata.protocol_version then
        result.per_unit = metadata.per_unit == true
    else
        result.per_unit = true
    end
    result.evidence = metadata.evidence

    if failureCopy[status] then
        self:SetFailure(status, metadata.message, metadata.retry_after)
        return
    end

    if not isFiniteNumber(result.confidence) or not isFiniteNumber(result.estimated_value)
        or not isFiniteNumber(result.low_value) or not isFiniteNumber(result.high_value)
        or result.estimated_value < 0 or result.low_value < 0 or result.high_value < result.low_value then
        self:SetFailure("error", "The appraisal service returned an invalid result.")
        return
    end

    result.confidence = math.Clamp(result.confidence, 0, 1)
    if status == "insufficient_data" or result.confidence + 0.000001 < HIGH_EVIDENCE_THRESHOLD then
        self:SetFailure("insufficient_data")
        return
    end

    self.loading = false
    self.failed = false
    self.failure = nil
    self.result = result
    if IsValid(self.retryButton) then
        self.retryButton:SetVisible(false)
    end
end

function PANEL:RequestData(isRetry)
    if isRetry then
        if self.retryCount >= 1 then return end
        self.retryCount = self.retryCount + 1
    end

    self.loading = true
    self.failed  = false
    self.failure = nil
    self.result  = nil
    if IsValid(self.retryButton) then
        self.retryButton:SetVisible(false)
    end

    if not self.key then
        self:SetFailure("invalid_item")
        return
    end

    OpenPopups[self.key] = OpenPopups[self.key] or {}
    if not table.HasValue(OpenPopups[self.key], self) then
        table.insert(OpenPopups[self.key], self)
    end

    net.Start("BRS.Net.RequestUnboxingAppraisal")
        net.WriteString(self.key)
    net.SendToServer()

    timer.Create(self:GetRequestTimerName(), REQUEST_TIMEOUT, 1, function()
        if not IsValid(self) or not self.loading then return end
        self:SetFailure("timeout")
    end)
end

function PANEL:OnRemove()
    timer.Remove(self:GetRequestTimerName())
    if not self.key or not OpenPopups[self.key] then return end
    for i, p in ipairs(OpenPopups[self.key]) do
        if p == self then
            table.remove(OpenPopups[self.key], i)
            break
        end
    end
    if #OpenPopups[self.key] == 0 then
        OpenPopups[self.key] = nil
    end
end

net.Receive("BRS.Net.SendUnboxingAppraisal", function()
    local globalKey = net.ReadString()
    local hasResult = net.ReadBool()

    local result
    if hasResult then
        result = {
            estimated_value  = net.ReadDouble(),
            low_value        = net.ReadDouble(),
            high_value       = net.ReadDouble(),
            confidence       = net.ReadFloat(),
            sample_count     = net.ReadUInt(16),
            distinct_sellers = net.ReadUInt(16),
            distinct_buyers  = net.ReadUInt(16),
            method           = net.ReadString(),
            last_sale_at     = net.ReadUInt(32),
            is_booster       = net.ReadBool(),
        }
    end

    local metadata = {}
    if networkDataRemaining() then
        metadata.protocol_version = net.ReadUInt(8)
        if metadata.protocol_version >= 2 then
            metadata.status = net.ReadString()
            metadata.message = net.ReadString()
            metadata.retry_after = net.ReadUInt(16)
            metadata.as_of = net.ReadUInt(32)
            metadata.interval_level = net.ReadFloat()
            metadata.per_unit = net.ReadBool()
            metadata.evidence = net.ReadString()
        end
    end

    local list = OpenPopups[globalKey]
    if not list then return end
    for _, p in ipairs(list) do
        if IsValid(p) and p.loading then
            p:ApplyResponse(result, metadata)
        end
    end
end)

function PANEL:FillPanel(itemTable, _, _, globalKey)
    self.key        = globalKey
    self.name       = itemTable and itemTable.Name or "NIL"
    self.rarity     = itemTable and itemTable.Rarity or "NIL"
    self.config     = itemTable
    self.rarityinfo = BRICKS_SERVER.Func.GetRarityInfo(self.rarity)

    local _, _, ctype = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey or "")
    self.ctype = ctype or "ITEM"
end

function PANEL:Paint(w, h) end

vgui.Register("bricks_server_unboxingmenu_appraise_popup_x", PANEL, "DPanel")

