-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_charm_popup_x.lua
if not BRS_CUSTOMISATION then include("bricks_server/modules/unboxing/shared/sh_customisation.lua") end
local PANEL = { CustomisationVersion = 20261007 }

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

local STAGE_FOV = 45

local FALLBACK_LONG_FLIP = {
    m9k_kac_pdw = true,
    m9k_macj = true,
    m9k_ppk = true,
    m9k_remington7615p = true,
    weapon_g11 = true
}

local function AxisFrac(v, mn, mx)
    if (mx - mn) < 0.001 then return 0.5 end
    return math.Clamp((v - mn) / (mx - mn), 0, 1)
end

local function GunAxes(mn, mx)
    local s = { x = mx.x - mn.x, y = mx.y - mn.y, z = mx.z - mn.z }
    local long = "y"
    if s.x >= s.y and s.x >= s.z then
        long = "x"
    elseif s.z >= s.y and s.z >= s.x then
        long = "z"
    end
    local a, b
    if long == "x" then
        a, b = "y", "z"
    elseif long == "y" then
        a, b = "x", "z"
    else
        a, b = "x", "y"
    end
    if s[a] <= s[b] then
        return long, a, b
    end
    return long, b, a
end

local function AxisGet(v, axis)
    if axis == "x" then return v.x end
    if axis == "y" then return v.y end
    return v.z
end

local function AxisSet(v, axis, value)
    if axis == "x" then
        v.x = value
    elseif axis == "y" then
        v.y = value
    else
        v.z = value
    end
end

local function AxisVector(axis, value)
    if axis == "x" then return Vector(value, 0, 0) end
    if axis == "y" then return Vector(0, value, 0) end
    return Vector(0, 0, value)
end

local function AttachmentFrame(ent, preferred)
    if not IsValid(ent) then return nil end
    local attachment
    if preferred ~= nil and tostring(preferred) ~= "" then
        local attachmentId = tonumber(preferred)
        if not attachmentId then attachmentId = ent:LookupAttachment(tostring(preferred)) end
        if attachmentId and attachmentId > 0 then attachment = ent:GetAttachment(attachmentId) end
    end
    if not attachment then
        local attachmentId = ent:LookupAttachment("muzzle")
        if attachmentId and attachmentId > 0 then attachment = ent:GetAttachment(attachmentId) end
    end
    if not attachment or not attachment.Ang then return nil end
    return {
        forward = attachment.Ang:Forward(),
        right = attachment.Ang:Right(),
        up = attachment.Ang:Up()
    }
end

function PANEL:Init()
    self.wmResult = nil
    self.vmResult = nil
end

function PANEL:CreatePopout()
    self:SetVisible(true)
    if IsValid(self.closeButton) then
        self.closeButton:SetVisible(true)
    end
end

function PANEL:FillPanel(charmItemKey, charmItemConfig)
    self.charmItemKey = charmItemKey
    self.charmItemConfig = charmItemConfig

    local charmID = tonumber(charmItemConfig.ReqInfo and charmItemConfig.ReqInfo[1])
    self.charmCatalogue = charmID and BRS_CHARMS.Get(charmID)
    self.charmName = self.charmCatalogue and self.charmCatalogue.Name or "Unknown"

    self.background = TDLib("DPanel", self)
    self.background:SetSize(self:GetWide(), self:GetTall())
    self.background.Paint = function(s, w, h)
        BRICKS_SERVER.Func.DrawBlur(s, 4, 2)
        draw.RoundedBox(0, 0, 0, w, h, Color(0, 0, 0, 200))
    end

    self.sidePanel = TDLib("DPanel", self)
    self.sidePanel:SetSize(self:GetWide() * 0.85, self:GetTall() * 0.85)
    self.sidePanel:Center()
    self.sidePanel.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
    end

    self.closeButton = TDLib("DButton", self)
    self.closeButton:SetSize(Scale(36), Scale(36))
    local x, y = self.sidePanel:GetPos()
    self.closeButton:SetPos(x + self.sidePanel:GetWide() - Scale(50), y + Scale(14))
    self.closeButton:SetText("")
    self.closeButton:SetVisible(true)
    self.closeButton.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, s:IsHovered() and BRICKS_SERVER.DEVCONFIG.BaseThemes.Red or BRICKS_SERVER.Func.GetTheme(2))
        draw.SimpleText("X", "BRS_X_Unboxing_20", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.closeButton.DoClick = function()
        self:Remove()
    end

    self.header = TDLib("DPanel", self.sidePanel)
    self.header:Dock(TOP)
    self.header:SetTall(Scale(50))
    self.header:DockMargin(Scale(25), Scale(65), Scale(25), Scale(10))
    self.header.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))

        local title
        if self.editorMode then
            title = "Place " .. self.charmName .. " Charm"
        else
            title = "Select a Weapon for " .. self.charmName .. " Charm"
        end
        draw.SimpleText(title, "BRS_X_Unboxing_24", Scale(18), h / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    self.body = TDLib("DPanel", self.sidePanel)
    self.body:Dock(FILL)
    self.body:DockMargin(Scale(25), Scale(10), Scale(25), Scale(25))
    self.body.Paint = function() end

    self:OpenWeaponPicker()
end

function PANEL:CollectWeapons()
    local weapons = {}
    local inventory = BRS_UNBOXING_INVENTORY or {}

    for globalKey, amount in pairs(inventory) do
        if amount < 1 then continue end
        if not string.StartWith(globalKey, "BC_") then continue end

        local configItem = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)
        if not configItem or configItem.Type ~= "BoosterCard" then continue end

        local _, rarityKey = BRICKS_SERVER.Func.GetRarityInfo(configItem.Rarity or "")
        table.insert(weapons, { rarityKey, globalKey, amount, configItem.Name or "" })
    end

    table.sort(weapons, function(a, b)
        if a[1] ~= b[1] then return a[1] > b[1] end
        return a[4] < b[4]
    end)
    return weapons
end

function PANEL:OpenWeaponPicker()
    self.editorMode = false
    self.applyPending = false
    if self.targetWeaponKey then
        self.targetWeaponKey = nil
    end
    self:DestroyEditorRig()
    self.body:Clear()

    local pnl = self
    local gridWide = self.sidePanel:GetWide() - 50
    self.slotsWide = math.max(1, math.floor(gridWide / BRICKS_SERVER.Func.ScreenScale(260)))
    self.spacing = Scale(10)
    self.slotSize = 0.78 * (gridWide - ((self.slotsWide - 1) * self.spacing)) / self.slotsWide

    local weapons = self:CollectWeapons()
    local slotTall = self.slotSize * 1.45
    local shownCount = 0

    local topBar = TDLib("DPanel", self.body)
    topBar:Dock(TOP)
    topBar:SetTall(Scale(46))
    topBar:DockMargin(0, 0, 0, Scale(10))
    topBar.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
        draw.SimpleText(shownCount .. " / " .. #weapons, "BRS_X_Unboxing_14", w - Scale(14), h / 2, Color(255, 255, 255, 120), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local searchBar = TDLib("XeninUI.TextEntry", topBar)
    searchBar:Dock(FILL)
    searchBar:DockMargin(Scale(10), Scale(8), Scale(80), Scale(8))
    searchBar:SetPlaceholder("Search weapons...")
    searchBar:SetFont("BRS_X_Unboxing_18")
    searchBar:SetTextColor(color_white)
    searchBar:SetUpdateOnType(true)

    local scrollPanel = TDLib("bricks_server_scrollpanel_bar", self.body)
    scrollPanel:Dock(FILL)

    local grid = TDLib("DIconLayout", scrollPanel)
    grid:Dock(TOP)
    grid:SetSpaceY(self.spacing)
    grid:SetSpaceX(self.spacing)

    local emptyLabel = TDLib("DLabel", scrollPanel)
    emptyLabel:Dock(FILL)
    emptyLabel:SetFont("BRS_X_Unboxing_18")
    emptyLabel:SetContentAlignment(5)
    emptyLabel:SetTextColor(Color(180, 180, 190))
    emptyLabel:SetVisible(false)

    local pending = {}

    local function BuildGrid(filter)
        grid:Clear()
        pending = {}
        filter = string.lower(string.Trim(filter or ""))

        local shown = {}
        for _, wep in ipairs(weapons) do
            if filter == "" or string.find(string.lower(wep[4]), filter, 1, true) then
                shown[#shown + 1] = wep
            end
        end
        shownCount = #shown

        if #shown == 0 then
            grid:SetTall(Scale(120))
            emptyLabel:SetText(#weapons == 0
                and "You have no weapons. Charms can only be applied to weapons from cases."
                or "No weapons match your search.")
            emptyLabel:SetVisible(true)
            return
        end
        emptyLabel:SetVisible(false)

        grid:SetTall((math.ceil(#shown / pnl.slotsWide) * (slotTall + pnl.spacing)) - pnl.spacing)

        for _, wep in ipairs(shown) do
            pending[#pending + 1] = pnl:AddWeaponSlot(grid, wep[2], wep[3])
        end
    end

    scrollPanel.Think = function(s)
        local n = #pending
        if n == 0 then return end
        local _, viewY = s:LocalToScreen(0, 0)
        local viewTall = s:GetTall()
        local margin = slotTall
        local filled = 0
        local remaining = {}
        for i = 1, n do
            local slot = pending[i]
            if IsValid(slot) and slot.brsLazyFill then
                if filled < 3 then
                    local _, y = slot:LocalToScreen(0, 0)
                    if y + slotTall >= viewY - margin and y <= viewY + viewTall + margin then
                        local fill = slot.brsLazyFill
                        slot.brsLazyFill = nil
                        fill()
                        filled = filled + 1
                    else
                        remaining[#remaining + 1] = slot
                    end
                else
                    remaining[#remaining + 1] = slot
                end
            end
        end
        pending = remaining
    end

    searchBar.OnValueChange = function()
        BuildGrid(searchBar:GetText())
    end

    BuildGrid("")
end

function PANEL:AddWeaponSlot(grid, weaponKey, amount)
    local pnl = self

    local slotBack = grid:Add("bricks_server_unboxingmenu_itemslot_x")
    slotBack:SetSize(self.slotSize, self.slotSize * 1.45)
    slotBack.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end

    slotBack.brsLazyFill = function()
        if not IsValid(slotBack) or not IsValid(pnl) then return end
        slotBack.Paint = nil

        local invData = BRS_UNBOXING_INVENTORYDATA or {}
        local existingCharm = invData[weaponKey] and invData[weaponKey].Charm

        local actions = {}
        local label = existingCharm and "Replace Charm" or "Place Charm"
        table.insert(actions, { label, function()
            local inv = BRS_UNBOXING_INVENTORY or {}
            if (inv[pnl.charmItemKey] or 0) < 1 then
                BRICKS_SERVER.Func.CreateTopNotification("You don't have any of this charm left!", 3, XeninUI.Theme.Red)
                return
            end
            if (inv[weaponKey] or 0) < 1 then
                BRICKS_SERVER.Func.CreateTopNotification("You no longer own this weapon!", 3, XeninUI.Theme.Red)
                pnl:OpenWeaponPicker()
                return
            end
            local cfg = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(weaponKey)
            local class = cfg and cfg.wep
            if not class or class == "" or not weapons.GetStored(class) then
                BRICKS_SERVER.Func.CreateTopNotification("This weapon is not available on the server right now.", 4, XeninUI.Theme.Red)
                return
            end
            pnl:OpenPlacementEditor(weaponKey)
        end })

        slotBack:FillPanel(weaponKey, amount, actions)

        if existingCharm then
            slotBack:AddIndicator(existingCharm.name or "Charm", Color(255, 165, 0))
        end
    end

    return slotBack
end

function PANEL:DestroyEditorRig()
    if self.editorRig then
        if IsValid(self.editorRig.base) then self.editorRig.base:Remove() end
        if IsValid(self.editorRig.trinket) then self.editorRig.trinket:Remove() end
        self.editorRig = nil
    end
end

function PANEL:BuildPlacementStage(opts)
    self.body:Clear()
    self:DestroyEditorRig()

    local pnl = self
    local catalogue = self.charmCatalogue
    if not catalogue then return end

    local state = {
        session = nil,
        meshFailed = false,
        has = false,
        pos = nil,
        normal = nil,
        bone = 0,
        roll = opts.roll or BRS_CHARMS.DefaultRoll,
        baseDist = nil
    }

    local orbitDrag = false
    local placeDrag = false
    local lastMx, lastMy = 0, 0
    local yaw, pitch = 90, 15
    local zoom = 1.0
    local camCenter = nil
    local lastTraceX, lastTraceY, lastTraceYaw, lastTracePitch, lastTraceZoom

    local stage = TDLib("DPanel", self.body)
    stage:Dock(FILL)
    stage.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end

    local mdlPanel = TDLib("DModelPanel", stage)
    mdlPanel:Dock(FILL)
    mdlPanel:DockMargin(Scale(15), Scale(15), Scale(15), Scale(15))
    mdlPanel:SetModel(opts.model)
    mdlPanel:SetFOV(STAGE_FOV)
    mdlPanel:SetAmbientLight(Color(140, 140, 150))
    mdlPanel:SetDirectionalLight(BOX_TOP, Color(255, 255, 255))
    mdlPanel:SetDirectionalLight(BOX_FRONT, Color(180, 180, 200))
    mdlPanel:SetCursor("crosshair")

    local ent = mdlPanel:GetEntity()
    local data = (BRS_UNBOXING_INVENTORYDATA or {})[self.targetWeaponKey]
    if IsValid(ent) and data and data.Skin and SH_EASYSKINS then
        SH_EASYSKINS.ApplySkinToModel(ent, data.Skin.material)
    end
    if IsValid(ent) then
        local seq = 0
        if opts.preferIdle then
            local best
            for i = 0, ent:GetSequenceCount() - 1 do
                local nm = string.lower(ent:GetSequenceName(i) or "")
                if nm == "idle" or nm == "idle01" or nm == "idle_01" then
                    best = i
                    break
                end
                if not best and string.find(nm, "idle", 1, true) and not string.find(nm, "empty", 1, true) and not string.find(nm, "low", 1, true) then
                    best = i
                end
            end
            seq = best or 0
        end
        ent:ResetSequence(seq)
        ent:SetCycle(0)
    end

    local base = ClientsideModel(BRS_CHARMS.ConnectorModel, RENDERGROUP_OPAQUE)
    if IsValid(base) then base:SetNoDraw(true) end
    local trinket = ClientsideModel(catalogue.Model, RENDERGROUP_OPAQUE)
    if IsValid(trinket) then
        trinket:SetNoDraw(true)
        trinket:SetModelScale(BRS_CHARMS.Scale, 0)
    end
    self.editorRig = { base = base, trinket = trinket }

    mdlPanel.OnMousePressed = function(self2, code)
        if code == MOUSE_LEFT then
            placeDrag = true
            lastMx, lastMy = gui.MousePos()
            self2:MouseCapture(true)
        elseif code == MOUSE_RIGHT then
            orbitDrag = true
            lastMx, lastMy = gui.MousePos()
            self2:MouseCapture(true)
        end
    end
    mdlPanel.OnMouseReleased = function(self2, code)
        if code == MOUSE_LEFT then
            placeDrag = false
        elseif code == MOUSE_RIGHT then
            orbitDrag = false
        end
        if not placeDrag and not orbitDrag then
            self2:MouseCapture(false)
        end
    end
    mdlPanel.OnMouseWheeled = function(self2, delta)
        if input.IsKeyDown(KEY_LSHIFT) or input.IsKeyDown(KEY_RSHIFT) then
            state.roll = math.Clamp(state.roll + delta * 5, -180, 180)
        else
            zoom = math.Clamp(zoom - delta * 0.1, 0.4, 3.0)
        end
        return true
    end

    mdlPanel.LayoutEntity = function(self2, ent2)
        if not IsValid(ent2) then return end
        ent2:SetPos(vector_origin)
        ent2:SetAngles(angle_zero)

        if orbitDrag then
            local gx, gy = gui.MousePos()
            yaw   = yaw   + (gx - lastMx) * 0.5
            pitch = math.Clamp(pitch + (gy - lastMy) * 0.5, -89, 89)
            lastMx, lastMy = gx, gy
        end

        local center = camCenter
        local baseDist = state.baseDist
        if not center or not baseDist then
            local mn, mx2 = ent2:GetRenderBounds()
            center = (mn + mx2) / 2
            baseDist = math.max((mx2 - mn):Length(), 16) * 1.35
        end

        local dist = baseDist * zoom
        local radY = math.rad(yaw)
        local radP = math.rad(pitch)
        local cp = math.cos(radP)
        local camPos = center + Vector(math.cos(radY) * dist * cp, math.sin(radY) * dist * cp, math.sin(radP) * dist)
        self2:SetCamPos(camPos)
        self2:SetLookAt(center)

        if not placeDrag or not state.session or pnl.applyPending then return end
        local mouseX, mouseY = gui.MousePos()
        if mouseX == lastTraceX and mouseY == lastTraceY and yaw == lastTraceYaw
            and pitch == lastTracePitch and zoom == lastTraceZoom then return end
        lastTraceX, lastTraceY, lastTraceYaw, lastTracePitch, lastTraceZoom = mouseX, mouseY, yaw, pitch, zoom

        local pw, ph = self2:GetSize()
        if pw <= 0 or ph <= 0 then return end
        local sx, sy = self2:LocalToScreen(0, 0)
        local cx = gui.MouseX() - sx
        local cy = gui.MouseY() - sy
        if cx < 0 or cy < 0 or cx >= pw or cy >= ph then return end

        local camAng = (center - camPos):Angle()
        local dir
        if util.AimVector then
            dir = util.AimVector(camAng, STAGE_FOV, cx, cy, pw, ph)
        else
            local tanHalfX = math.tan(math.rad(STAGE_FOV) * 0.5)
            local tanHalfY = tanHalfX * ph / pw
            local ndcX = (cx / pw) * 2 - 1
            local ndcY = (cy / ph) * 2 - 1
            dir = camAng:Forward() + camAng:Right() * (ndcX * tanHalfX) - camAng:Up() * (ndcY * tanHalfY)
        end
        dir:Normalize()

        local hit, normal, bone = BRS_CHARMS.SessionRaycast(state.session, camPos, dir, opts.filterHands)
        if hit then
            local seat, seatBone = BRS_CHARMS.SessionSeatOffset(state.session, hit, normal)
            state.pos = hit + normal * seat
            state.normal = normal
            state.bone = seatBone or bone
            state.has = true
        end
    end

    local hint = TDLib("DLabel", stage)
    hint:SetText(opts.hint or "Left click or drag to place | Right drag to rotate | Scroll to zoom")
    hint:SetFont("BRS_X_Unboxing_14")
    hint:SetTextColor(Color(255, 255, 255, 160))
    hint:SizeToContents()
    hint:SetPos(Scale(25), Scale(22))

    mdlPanel.PostDrawModel = function(self2, ent2)
        if not state.session and not state.meshFailed then
            local session = BRS_CHARMS.BuildMeshSession(ent2)
            if session then
                state.session = session
                camCenter = (session.gunMin + session.gunMax) / 2
                state.baseDist = math.max((session.gunMax - session.gunMin):Length(), 16) * 1.35
                if opts.seed then
                    local p, n, b, roll = opts.seed(session, ent2)
                    if roll then state.roll = roll end
                    if p then
                        state.pos = p
                        state.normal = n
                        state.bone = b
                        state.has = true
                    end
                end
            else
                state.meshFailed = true
                if IsValid(hint) then
                    hint:SetText("No surface data for this model, placement unavailable.")
                    hint:SizeToContents()
                end
            end
        end

        if not state.has then return end
        BRS_CHARMS.DrawRigAt(pnl.editorRig, state.pos, state.normal, state.roll)
    end

    local controls = TDLib("DPanel", self.body)
    controls:Dock(BOTTOM)
    controls:SetTall(Scale(70))
    controls:DockMargin(0, Scale(10), 0, 0)
    controls.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end

    local controlInner = TDLib("DPanel", controls)
    controlInner:Dock(FILL)
    controlInner:DockMargin(Scale(20), Scale(15), Scale(20), Scale(15))
    controlInner.Paint = function() end

    local function makeButton(parent, dock, wide, text, baseCol, hoverCol, doClick)
        local btn = TDLib("DButton", parent)
        btn:Dock(dock)
        btn:SetWide(wide)
        btn:DockMargin(0, 0, dock == LEFT and Scale(10) or 0, 0)
        btn:SetText("")
        btn.Paint = function(s, w, h)
            draw.RoundedBox(6, 0, 0, w, h, s:IsHovered() and hoverCol or baseCol)
            draw.SimpleText(text, "BRS_X_Unboxing_18", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        btn.DoClick = doClick
        return btn
    end

    makeButton(controlInner, LEFT, Scale(130), "Back", BRICKS_SERVER.Func.GetTheme(1), BRICKS_SERVER.Func.GetTheme(3), opts.onBack)

    makeButton(controlInner, LEFT, Scale(130), "Reset", BRICKS_SERVER.Func.GetTheme(1), BRICKS_SERVER.Func.GetTheme(3), function()
        if pnl.applyPending then return end
        state.has = false
        state.roll = BRS_CHARMS.DefaultRoll
        yaw, pitch, zoom = 90, 15, 1
        lastTraceX = nil
    end)

    local function CommitResult()
        if not state.has or not state.session then return nil end
        local bone, lpos, lnrm = BRS_CHARMS.SessionToLocal(state.session, state.bone, state.pos, state.normal)
        return {
            bone = bone or "",
            roll = state.roll,
            pos = lpos,
            normal = lnrm,
            posedPos = Vector(state.pos.x, state.pos.y, state.pos.z),
            posedNormal = Vector(state.normal.x, state.normal.y, state.normal.z),
            gunMin = Vector(state.session.gunMin.x, state.session.gunMin.y, state.session.gunMin.z),
            gunMax = Vector(state.session.gunMax.x, state.session.gunMax.y, state.session.gunMax.z),
            reference = AttachmentFrame(ent, opts.referenceAttachment)
        }
    end

    local applyBtn = TDLib("DButton", controlInner)
    applyBtn:Dock(RIGHT)
    applyBtn:SetWide(Scale(240))
    applyBtn:SetText("")
    applyBtn.Paint = function(s, w, h)
        local col
        if not state.has or pnl.applyPending then
            col = Color(60, 70, 80)
        elseif opts.applyGreen then
            col = s:IsHovered() and XeninUI.Theme.Green or Color(50, 180, 90)
        else
            col = s:IsHovered() and Color(60, 160, 220) or Color(50, 130, 200)
        end
        draw.RoundedBox(6, 0, 0, w, h, col)
        draw.SimpleText(pnl.applyPending and "Applying..." or opts.applyLabel, "BRS_X_Unboxing_18", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    applyBtn.DoClick = function()
        if pnl.applyPending then return end
        local result = CommitResult()
        if not result then return end
        opts.onApply(result)
    end
end

function PANEL:GetWeaponModels(weaponKey)
    local weaponConfig = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(weaponKey)
    local wepClass = weaponConfig and weaponConfig.wep
    local stored = wepClass and weapons.GetStored(wepClass)

    local weGun = wepClass and BRS_CHARMS.WEGunElement and BRS_CHARMS.WEGunElement(wepClass)
    local worldModel = weGun and weGun.model or (stored and stored.WorldModel)
    if not worldModel or worldModel == "" then
        worldModel = weaponConfig and weaponConfig.Model
    end
    if not worldModel or worldModel == "" then
        worldModel = "models/weapons/w_rif_ak47.mdl"
    end

    local vmModel = stored and stored.ViewModel
    if vmModel == "" then vmModel = nil end

    return worldModel, vmModel, stored and stored.ViewModelFlip == true, stored and stored.MuzzleAttachment
end

function PANEL:DeriveViewmodelPlacement(weaponKey, vm, session)
    if not self.wmResult then return nil, "world" end

    local weaponConfig = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(weaponKey)
    local wepClass = weaponConfig and weaponConfig.wep
    if not IsValid(vm) then return nil, "mesh" end
    vm:SetupBones()
    session = session or BRS_CHARMS.BuildMeshSession(vm)
    if not session then return nil, "mesh" end

    local function Finalize(hit, normal, boneId)
        if not hit or not normal or boneId == nil then return nil end
        local seat, seatBone = BRS_CHARMS.SessionSeatOffset(session, hit, normal)
        hit = hit + normal * seat
        local bone, lpos, lnrm = BRS_CHARMS.SessionToLocal(session, seatBone or boneId, hit, normal)
        if not bone or bone == "" then return nil end
        return { bone = bone, pos = lpos, normal = lnrm }
    end

    local calib = wepClass and BRS_CHARMS.VMCalib and BRS_CHARMS.VMCalib[wepClass] or nil
    if calib and self.wmResult.posedPos and self.wmResult.posedNormal then
        local lp, ln = BRS_CHARMS.CalibMap(calib, self.wmResult.posedPos, self.wmResult.posedNormal)
        local mappedPos, mappedNormal = BRS_CHARMS.ResolveCharmWorld(vm, calib.bone, lp, ln)
        if mappedPos and mappedNormal then
            local mode = "calib+ray"
            local hit, normal, boneId = BRS_CHARMS.SessionRaycast(session, mappedPos + mappedNormal * 8, -mappedNormal, true)
            if hit and hit:Distance(mappedPos) > 4.5 then hit = nil end
            if not hit then
                local close, closeNormal, closeBone = BRS_CHARMS.SessionClosestPoint(session, mappedPos, true)
                if close and close:Distance(mappedPos) <= 4.5 then
                    if closeNormal:Dot(mappedPos - close) < 0 then closeNormal = -closeNormal end
                    if closeNormal:Dot(mappedNormal) > 0.35 then
                        hit, normal, boneId = close, closeNormal, closeBone
                        mode = "calib+cp"
                    end
                end
            end
            local result = Finalize(hit, normal, boneId)
            if result then

                return result
            end

        end
    end

    local vpos = vm:GetPos()
    local vang = vm:GetAngles()
    local mn = Vector(math.huge, math.huge, math.huge)
    local mx = Vector(-math.huge, -math.huge, -math.huge)
    local triX, triY, triZ, allowed = session.triX, session.triY, session.triZ, session.allowed
    for t = 1, session.nTris do
        if allowed[t] then
            local i = (t - 1) * 3
            for k = 1, 3 do
                local localPos = WorldToLocal(Vector(triX[i + k], triY[i + k], triZ[i + k]), angle_zero, vpos, vang)
                if localPos.x < mn.x then mn.x = localPos.x end
                if localPos.y < mn.y then mn.y = localPos.y end
                if localPos.z < mn.z then mn.z = localPos.z end
                if localPos.x > mx.x then mx.x = localPos.x end
                if localPos.y > mx.y then mx.y = localPos.y end
                if localPos.z > mx.z then mx.z = localPos.z end
            end
        end
    end
    if mn.x > mx.x then return nil, "mesh" end

    local wmMn, wmMx = self.wmResult.gunMin, self.wmResult.gunMax
    local wLong, wSide, wUp = GunAxes(wmMn, wmMx)
    local vLong, vSide, vUp = GunAxes(mn, mx)
    local posedPos = self.wmResult.posedPos
    local posedNormal = self.wmResult.posedNormal or Vector(0, 0, 1)
    local fractions = {
        long = AxisFrac(AxisGet(posedPos, wLong), AxisGet(wmMn, wLong), AxisGet(wmMx, wLong)),
        side = AxisFrac(AxisGet(posedPos, wSide), AxisGet(wmMn, wSide), AxisGet(wmMx, wSide)),
        up = AxisFrac(AxisGet(posedPos, wUp), AxisGet(wmMn, wUp), AxisGet(wmMx, wUp))
    }
    local vmAxes = { long = vLong, side = vSide, up = vUp }
    local wmAxes = { long = wLong, side = wSide, up = wUp }
    local oriented = {}

    local _, _, _, referenceAttachment = self:GetWeaponModels(weaponKey)
    local worldReference = self.wmResult.reference
    local vmReference = AttachmentFrame(vm, referenceAttachment)
    if worldReference and vmReference then
        local vmOriginLocal = WorldToLocal(vpos, angle_zero, vpos, vang)
        local sourceBasis = { forward = worldReference.forward, right = worldReference.right, up = worldReference.up }
        local targetBasis = { forward = vmReference.forward, right = vmReference.right, up = vmReference.up }
        for role, wmAxis in pairs(wmAxes) do
            local bestName, sourceComponent
            for basisName, direction in pairs(sourceBasis) do
                local component = AxisGet(direction, wmAxis)
                if not sourceComponent or math.abs(component) > math.abs(sourceComponent) then
                    bestName, sourceComponent = basisName, component
                end
            end
            local vmDirection = WorldToLocal(vpos + targetBasis[bestName], angle_zero, vpos, vang) - vmOriginLocal
            local targetComponent = AxisGet(vmDirection, vmAxes[role])
            if math.abs(sourceComponent) >= 0.35 and math.abs(targetComponent) >= 0.35 then
                oriented[role] = true
                if sourceComponent * targetComponent < 0 then fractions[role] = 1 - fractions[role] end
            end
        end
    end

    local orientationCalib = calib
    if orientationCalib then
        local baseLocal = BRS_CHARMS.CalibMap(orientationCalib, posedPos, posedNormal)
        local baseWorld = BRS_CHARMS.ResolveCharmWorld(vm, orientationCalib.bone, baseLocal, posedNormal)
        if baseWorld then
            local vmOriginLocal = WorldToLocal(vpos, angle_zero, vpos, vang)
            for role, wmAxis in pairs(wmAxes) do
                if not oriented[role] then
                    local offsetLocal = BRS_CHARMS.CalibMap(orientationCalib, posedPos + AxisVector(wmAxis, 1), posedNormal)
                    local offsetWorld = BRS_CHARMS.ResolveCharmWorld(vm, orientationCalib.bone, offsetLocal, posedNormal)
                    if offsetWorld then
                        local worldDirection = offsetWorld - baseWorld
                        local vmDirection = WorldToLocal(vpos + worldDirection, angle_zero, vpos, vang) - vmOriginLocal
                        local component = AxisGet(vmDirection, vmAxes[role])
                        if math.abs(component) >= 0.35 then
                            oriented[role] = true
                            if component < 0 then fractions[role] = 1 - fractions[role] end
                        end
                    end
                end
            end
        end
    end

    if not oriented.long and FALLBACK_LONG_FLIP[wepClass] then
        fractions.long = 1 - fractions.long
    end

    local target = Vector(0, 0, 0)
    for role, axis in pairs(vmAxes) do
        AxisSet(target, axis, AxisGet(mn, axis) + fractions[role] * (AxisGet(mx, axis) - AxisGet(mn, axis)))
    end

    local faceRole = "side"
    local faceAmount = math.abs(AxisGet(posedNormal, wSide))
    local longAmount = math.abs(AxisGet(posedNormal, wLong))
    local upAmount = math.abs(AxisGet(posedNormal, wUp))
    if longAmount > faceAmount and longAmount >= upAmount then
        faceRole = "long"
    elseif upAmount > faceAmount and upAmount > longAmount then
        faceRole = "up"
    end

    local faceAxis = vmAxes[faceRole]
    local function CastFace(sign)
        local origin = Vector(target.x, target.y, target.z)
        AxisSet(origin, faceAxis, sign > 0 and AxisGet(mx, faceAxis) + 8 or AxisGet(mn, faceAxis) - 8)
        local localDir = AxisVector(faceAxis, -sign)
        local worldOrigin = LocalToWorld(origin, angle_zero, vpos, vang)
        local worldDir = LocalToWorld(origin + localDir, angle_zero, vpos, vang) - worldOrigin
        if worldDir:LengthSqr() < 1e-9 then return nil end
        worldDir:Normalize()
        return BRS_CHARMS.SessionRaycast(session, worldOrigin, worldDir, true)
    end

    local hit, normal, boneId
    if faceRole == "side" then
        local eye = vm:LocalToWorld(Vector(0, 60, 15))
        local bestScore = -math.huge
        for _, sign in ipairs({ -1, 1 }) do
            local candidate, candidateNormal, candidateBone = CastFace(sign)
            if candidate then
                local toEye = eye - candidate
                if toEye:LengthSqr() > 1e-9 then toEye:Normalize() end
                local score = candidateNormal:Dot(toEye)
                if score > bestScore then
                    bestScore = score
                    hit, normal, boneId = candidate, candidateNormal, candidateBone
                end
            end
        end
    else
        local sign = fractions[faceRole] >= 0.5 and 1 or -1
        hit, normal, boneId = CastFace(sign)
        if not hit then hit, normal, boneId = CastFace(-sign) end
    end

    if not hit then
        local worldTarget = LocalToWorld(target, angle_zero, vpos, vang)
        hit, normal, boneId = BRS_CHARMS.SessionClosestPoint(session, worldTarget, true)
        if hit then
            local core = (session.gunMin + session.gunMax) * 0.5
            if normal:Dot(hit - core) < 0 then normal = -normal end
        end
    end

    local result = Finalize(hit, normal, boneId)
    if not result then return nil, "surface" end

    return result
end

function PANEL:OpenFirstPersonEditor(weaponKey)
    local _, model = self:GetWeaponModels(weaponKey)
    if not model then self:ConfirmCharm() return end
    local pnl = self
    self:BuildPlacementStage({
        model = model,
        filterHands = true,
        preferIdle = true,
        applyLabel = "Apply Charm",
        applyGreen = true,
        hint = "First-person view: drag to adjust | Right drag: orbit | Scroll: zoom | Shift + scroll: rotate charm",
        seed = function(session, ent)
            local result = pnl.vmResult or pnl:DeriveViewmodelPlacement(weaponKey, ent, session)
            if not result then return end
            local pos, normal = BRS_CHARMS.ResolveCharmWorld(ent, result.bone, result.pos, result.normal)
            return pos, normal, ent:LookupBone(result.bone), result.roll or pnl.wmResult.roll
        end,
        onBack = function() pnl:OpenPlacementEditor(weaponKey, true) end,
        onApply = function(result)
            pnl.vmResult = result
            pnl:ConfirmCharm()
        end
    })
end

function PANEL:ConfirmCharm()
    if self.applyPending then return end
    local data = (BRS_UNBOXING_INVENTORYDATA or {})[self.targetWeaponKey]
    local replacing = data and data.Charm
    local message = replacing
        and "Replace the existing charm? This uses 1 charm; the old charm will not be returned."
        or "Apply this placement? This uses 1 charm."
    local pnl = self
    XeninUI:SimpleQuery("Apply " .. self.charmName, message, "Apply", function()
        if IsValid(pnl) then pnl:SendCharmData() end
    end, "Keep editing", function() end)
end

function PANEL:OpenPlacementEditor(weaponKey, keepPlacement)
    self.editorMode = true
    self.targetWeaponKey = weaponKey
    if not keepPlacement then
        self.wmResult = nil
        self.vmResult = nil
    end

    local worldModel, _, _, referenceAttachment = self:GetWeaponModels(weaponKey)
    local pnl = self

    self:BuildPlacementStage({
        model = worldModel,
        filterHands = true,
        preferIdle = false,
        referenceAttachment = referenceAttachment,
        applyLabel = "Next: first-person view",
        applyGreen = false,
        hint = "World view: drag to place | Right drag: orbit | Scroll: zoom | Shift + scroll: rotate charm",
        seed = function(session, ent)
            local result = pnl.wmResult
            if not result then return end
            local pos, normal = BRS_CHARMS.ResolveCharmWorld(ent, result.bone, result.pos, result.normal)
            return pos, normal, result.bone == "$entity" and -1 or ent:LookupBone(result.bone), result.roll
        end,
        onBack = function()
            pnl:OpenWeaponPicker()
        end,
        onApply = function(result)
            local previous = pnl.wmResult
            local unchanged = previous and previous.bone == result.bone and previous.roll == result.roll
                and previous.pos:DistToSqr(result.pos) < 0.000001 and previous.normal:DistToSqr(result.normal) < 0.000001
            if not unchanged then pnl.vmResult = nil end
            pnl.wmResult = result
            pnl:OpenFirstPersonEditor(weaponKey)
        end
    })
end

local function WritePlacement(result)
    net.WriteBool(result ~= nil)
    if not result then return end
    net.WriteString(result.bone or "")
    net.WriteFloat(result.pos.x)
    net.WriteFloat(result.pos.y)
    net.WriteFloat(result.pos.z)
    net.WriteFloat(result.normal.x)
    net.WriteFloat(result.normal.y)
    net.WriteFloat(result.normal.z)
    net.WriteFloat(result.roll or BRS_CHARMS.DefaultRoll)
end

function PANEL:SendCharmData()
    local _, viewModel = self:GetWeaponModels(self.targetWeaponKey)
    if not self.wmResult or (viewModel and not self.vmResult) or self.applyPending then return end
    BRS_CUSTOMISATION.Request(self, "charm", self.targetWeaponKey, function()
        net.WriteString(self.charmItemKey)
        net.WriteString(self.targetWeaponKey)
        WritePlacement(self.wmResult)
        WritePlacement(self.vmResult)
    end)
end

function PANEL:OnRemove()
    self:DestroyEditorRig()
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_charm_popup_x", PANEL, "DPanel")

