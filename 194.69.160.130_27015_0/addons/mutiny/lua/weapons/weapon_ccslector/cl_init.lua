-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_ccslector/cl_init.lua

include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local PlyTeam = PlyMeta.Team
local PlyGetModel = EntMeta.GetModel
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local pairs = pairs
local draw_RoundedBox = draw.RoundedBox

local previewHint = Color(150, 150, 150, 160)

if CLIENT then

   local function WriteCompressedTable(tbl)
      local json = util.TableToJSON(tbl)
      local compressed = util.Compress(json)
      net.WriteUInt(#compressed, 32)
      net.WriteData(compressed, #compressed)
   end

   local function ReadCompressedTable()
      local len = net.ReadUInt(32)
      local data = net.ReadData(len)
      local decompressed = util.Decompress(data)
      return util.JSONToTable(decompressed)
   end

   local SyncedBodygroups = {}

   local function ApplyGroups(ent, tbl)
      for k, v in pairs(tbl) do
         local g = tonumber(k)
         if g then
            ent:SetBodygroup(g, tonumber(v) or 0)
         end
      end
   end

   local function GroupsMatch(ent, tbl)
      for k, v in pairs(tbl) do
         local g = tonumber(k)
         if g and ent:GetBodygroup(g) ~= (tonumber(v) or 0) then
            return false
         end
      end
      return true
   end

   local function PackBodygroups(ent, changes)
      local body, base = 0, 1
      for i = 0, ent:GetNumBodyGroups() - 1 do
         local count = math.max(ent:GetBodygroupCount(i), 1)
         local val = tonumber(changes[i]) or tonumber(changes[tostring(i)]) or 0
         if val < 0 or val >= count then val = 0 end
         body = body + val * base
         base = base * count
      end
      return body
   end

   local function LazyModel(panel, model)
      local paint = panel.Paint
      function panel:Paint(w, h)
         self.Paint = paint
         self:SetModel(model)
         return paint(self, w, h)
      end
   end

   net.Receive("FullSyncBodygroups", function()
      SyncedBodygroups = ReadCompressedTable() or {}
      for entIndex, data in pairs(SyncedBodygroups) do
         local ply = Entity(entIndex)
         if IsValid(ply) and ply:IsPlayer() and ply:GetModel() == data.model then
            ApplyGroups(ply, data.bodygroups)
         end
      end
   end)

   net.Receive("OpenModelSelectorMenu", function()
      local defaultModels = acceptableModels or {}
      local jobModels = {}
      local jobData = RPExtraTeams and RPExtraTeams[PlyTeam(LocalPlayer())] or nil
      if jobData and jobData.model then
         if type(jobData.model) == "string" then
            jobModels = { jobData.model }
         elseif type(jobData.model) == "table" then
            jobModels = jobData.model
         end
      end

      local frame = vgui.Create("XeninUI.Frame")
      frame:SetSize(485,650)
      frame:SetTitle("Model Selector")
      frame:Center()
      frame:MakePopup()

      frame.BodygroupEditor = nil

      local function CloseBodygroupEditor()
         if IsValid(frame.BodygroupEditor) then
            frame.BodygroupEditor:Remove()
            frame.BodygroupEditor = nil
         end
      end

      function frame:OnRemove()
         CloseBodygroupEditor()
      end

      local contentPanel = vgui.Create("DPanel", frame)
      contentPanel:Dock(FILL)
      contentPanel:DockMargin(10,10,10,10)
      contentPanel.Paint = function() end

      local function ClearContent()
         if IsValid(contentPanel) then contentPanel:Clear() end
      end

      local function PopulateDefaultModels()
         ClearContent()

         local scroll = vgui.Create("XeninUI.ScrollPanel", contentPanel)
         scroll:Dock(FILL)

         for _, model in ipairs(defaultModels) do
            local entry = scroll:Add("XeninUI.Panel")
            entry:Dock(TOP)
            entry:SetTall(150)

            local modelPanel = entry:Add("DModelPanel")
            modelPanel:Dock(LEFT)
            modelPanel:SetWide(180)
            LazyModel(modelPanel, model)

            local button = entry:Add("XeninUI.ButtonV2")
            button:Dock(FILL)
            button:DockMargin(10,5,5,5)
            button:SetText("Select")
            button:SetRoundness(6)
            button:SetSolidColor(XeninUI.Theme.Accent)
            button.DoClick = function()
               net.Start("SetPlayerModel")
                  net.WriteString(model)
               net.SendToServer()
               frame:Remove()
            end
         end
      end

      local function PopulateJobModels()
         ClearContent()

         local scroll = vgui.Create("XeninUI.ScrollPanel", contentPanel)
         scroll:Dock(FILL)

         if #jobModels == 0 then
            local label = vgui.Create("DLabel", scroll)
            label:Dock(TOP)
            label:SetText("No job models available!")
            label:SetContentAlignment(5)
            label:DockMargin(10,10,10,10)
            return
         end

         for _, model in ipairs(jobModels) do
            local entry = scroll:Add("XeninUI.Panel")
            entry:Dock(TOP)
            entry:SetTall(150)

            local modelPanel = entry:Add("DModelPanel")
            modelPanel:Dock(LEFT)
            modelPanel:SetWide(180)
            LazyModel(modelPanel, model)

            local button = entry:Add("XeninUI.ButtonV2")
            button:Dock(FILL)
            button:DockMargin(10,5,5,5)
            button:SetText("Select")
            button:SetRoundness(6)
            button:SetSolidColor(XeninUI.Theme.Accent)
            button.DoClick = function()
               net.Start("SetPlayerModel")
                  net.WriteString(model)
               net.SendToServer()
               frame:Remove()
            end
         end
      end

      local function OpenBodygroupEditor()
         CloseBodygroupEditor()
         local currentModel = PlyGetModel(LocalPlayer())
         ClearContent()

         local modelPreview = vgui.Create("DModelPanel", contentPanel)
         modelPreview:Dock(FILL)
         modelPreview:SetModel(currentModel)
         modelPreview:SetAnimSpeed(1)
         modelPreview:SetFOV(45)
         modelPreview:SetCursor("sizeall")

         local mnB, mxB = Vector(-13, -13, 0), Vector(13, 13, 72)
         if IsValid(modelPreview.Entity) then
            mnB, mxB = modelPreview.Entity:GetRenderBounds()
            local seq = modelPreview.Entity:LookupSequence("idle_all_01")
            if seq and seq > 0 then
               modelPreview.Entity:SetSequence(seq)
            end
         end
         local pSize = math.max(math.abs(mnB.x) + math.abs(mxB.x), math.abs(mnB.y) + math.abs(mxB.y), math.abs(mnB.z) + math.abs(mxB.z))
         local lookZ0 = (mnB.z + mxB.z) * 0.5

         modelPreview._yaw = 30
         modelPreview._dist = pSize * 1.2
         modelPreview._lookZ = lookZ0
         modelPreview._sYaw = modelPreview._yaw
         modelPreview._sDist = modelPreview._dist
         modelPreview._sLookZ = modelPreview._lookZ
         modelPreview._camVec = Vector(modelPreview._dist, 0, lookZ0 + pSize * 0.08)
         modelPreview._lookVec = Vector(0, 0, lookZ0)
         modelPreview:SetCamPos(modelPreview._camVec)
         modelPreview:SetLookAt(modelPreview._lookVec)

         modelPreview.OnMousePressed = function(pnl, code)
            if code == MOUSE_LEFT then
               pnl._drag = true
               pnl._lx, pnl._ly = pnl:CursorPos()
               pnl:MouseCapture(true)
            end
         end
         modelPreview.OnMouseReleased = function(pnl)
            pnl._drag = false
            pnl:MouseCapture(false)
         end
         modelPreview.OnCursorMoved = function(pnl, x, y)
            if not pnl._drag then return end
            local dx = x - (pnl._lx or x)
            local dy = y - (pnl._ly or y)
            pnl._lx, pnl._ly = x, y
            pnl._yaw = pnl._yaw + dx * 0.6
            pnl._lookZ = math.Clamp(pnl._lookZ + dy * (pnl._dist / 900), mnB.z, mxB.z)
         end
         modelPreview.OnMouseWheeled = function(pnl, delta)
            pnl._dist = math.Clamp(pnl._dist - delta * pSize * 0.09, pSize * 0.45, pSize * 2.3)
            return true
         end

         modelPreview.LayoutEntity = function(pnl, e)
            pnl:RunAnimation()
            local ft = math.min(FrameTime() * 12, 1)
            pnl._sYaw = Lerp(ft, pnl._sYaw, pnl._yaw)
            pnl._sDist = Lerp(ft, pnl._sDist, pnl._dist)
            pnl._sLookZ = Lerp(ft, pnl._sLookZ, pnl._lookZ)
            e:SetAngles(Angle(0, pnl._sYaw, 0))
            pnl._camVec:SetUnpacked(pnl._sDist, 0, pnl._sLookZ + pSize * 0.08)
            pnl._lookVec:SetUnpacked(0, 0, pnl._sLookZ)
         end

         modelPreview.PaintOver = function(pnl, w, h)
            draw.SimpleText("Drag to rotate - Scroll to zoom", "JobCreator:12", w / 2, h - 12, previewHint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
         end

         local bgFrame = vgui.Create("XeninUI.Frame")
         bgFrame:SetSize(350,650)
         bgFrame:ShowCloseButton(false)
         bgFrame:SetTitle("Bodygroup Editor")

         frame.BodygroupEditor = bgFrame

         local frameX, frameY = frame:GetPos()
         bgFrame:SetPos(frameX + frame:GetWide() + (frame:GetWide()*0.05), frameY)
         bgFrame:MakePopup()

         local panel = vgui.Create("XeninUI.Panel", bgFrame)
         panel:Dock(FILL)
         panel:DockPadding(10,10,10,10)

         local scroller = vgui.Create("XeninUI.ScrollPanel", panel)
         scroller:Dock(FILL)
         scroller:DockMargin(0,10,0,0)

         local pendingChanges = {}
         local requestAttempts, nextRequest = 0, 0
         local function RequestGroups()
            if requestAttempts >= 3 or not IsValid(bgFrame) or not IsValid(modelPreview) then return end
            if PlyGetModel(LocalPlayer()) ~= currentModel then return end
            requestAttempts = requestAttempts + 1
            nextRequest = CurTime() + 0.5
            net.Start("RequestSavedBodygroups")
               net.WriteString(currentModel)
            net.SendToServer()
         end
         bgFrame.Think = function()
            local ply = LocalPlayer()
            if not IsValid(ply) or not IsValid(frame) then return end
            if PlyGetModel(ply) ~= currentModel then OpenBodygroupEditor() return end
            if not bgFrame.SavedGroupsReceived and CurTime() >= nextRequest then RequestGroups() end
         end

         RequestGroups()

         net.Receive("ReceiveSavedBodygroups", function()
            local savedGroupsForModel = ReadCompressedTable() or {}
            if not IsValid(frame) or not IsValid(bgFrame) or not IsValid(modelPreview) then return end
            if savedGroupsForModel.__model ~= currentModel or PlyGetModel(LocalPlayer()) ~= currentModel then return end
            if bgFrame.SavedGroupsReceived then return end
            savedGroupsForModel.__model = nil
            if not IsValid(modelPreview.Entity) then return end
            bgFrame.SavedGroupsReceived = true
            scroller:Clear()
            pendingChanges = table.Copy(savedGroupsForModel)

            local ent = modelPreview.Entity
            if IsValid(ent) then
               ApplyGroups(ent, savedGroupsForModel)
            end

            local numBodyGroups = ent:GetNumBodyGroups()
            for bgIndex = 0, numBodyGroups - 1 do
               local maxVal = ent:GetBodygroupCount(bgIndex) - 1
               if maxVal <= 0 then continue end

               local bgName = ent:GetBodygroupName(bgIndex) or ("Group " .. bgIndex)
               local row = vgui.Create("DPanel", scroller)
               row:Dock(TOP)
               row:SetTall(40)
               row:DockMargin(10,0,10,5)

               row.Paint = function(self, w, h)
                  draw.RoundedBox(4, 0, 0, w, h, Color(60,60,60,100))
               end

               local nameLabel = vgui.Create("DLabel", row)
               nameLabel:Dock(LEFT)
               nameLabel:SetText(bgName .. ": ")
               nameLabel:SetFont("JobCreator:15")
               nameLabel:SetTextColor(Color(255,255,255))
               nameLabel:DockMargin(5,5,5,5)
               nameLabel:SizeToContents()

               local slider = vgui.Create("DNumSlider", row)
               slider:Dock(FILL)
               slider:SetMin(0)
               slider:SetMax(maxVal)
               slider:SetDecimals(0)
               slider:SetValue(tonumber(savedGroupsForModel[bgIndex] or savedGroupsForModel[tostring(bgIndex)]) or 0)
               slider:SetDark(true)
               slider.Label:Hide()

               slider.OnValueChanged = function(s, val)
                  local intVal = math.Round(val)
                  if IsValid(ent) then
                     ent:SetBodygroup(bgIndex, intVal)
                  end
                  pendingChanges[bgIndex] = intVal
               end
            end

            local applyBtn = vgui.Create("XeninUI.ButtonV2", panel)
            applyBtn:Dock(BOTTOM)
            applyBtn:SetTall(40)
            applyBtn:SetText("Apply Bodygroups")
            applyBtn:SetSolidColor(XeninUI.Theme.Accent)
            applyBtn:DockMargin(0,10,0,0)

            applyBtn.DoClick = function()
               local lp = LocalPlayer()
               if not IsValid(lp) or PlyGetModel(lp) ~= currentModel then OpenBodygroupEditor() return end
               local packed = 0
               if IsValid(lp) and PlyGetModel(lp) == currentModel then
                  packed = PackBodygroups(lp, pendingChanges)
               elseif IsValid(ent) then
                  packed = PackBodygroups(ent, pendingChanges)
               end

               net.Start("SetPlayerBodygroups")
                  net.WriteString(currentModel)
                  WriteCompressedTable(pendingChanges)
                  net.WriteUInt(packed, 32)
               net.SendToServer()

               if IsValid(lp) and PlyGetModel(lp) == currentModel then
                  ApplyGroups(lp, pendingChanges)
               end

               if XeninUI and XeninUI.PushNotify then
                  XeninUI:PushNotify("Bodygroups applied and saved for this model.", "success", 4)
               end

               bgFrame:Remove()
               frame:Remove()
            end
         end)
      end

      local dropdown = vgui.Create("XeninUI.ButtonV2", frame)
      dropdown:SetSize(200,40)
      dropdown:SetPos(10,45)
      dropdown:SetText("Select Mode")
      dropdown:Dock(TOP)
      dropdown:SetRoundness(6)
      dropdown:SetSolidColor(Color(100,100,100))
      dropdown.DoClick = function(self)
         local dd = XeninUI:DropdownPopup(self:LocalToScreen(475,-50))

         dd:AddChoice("Default Models", function()
            if not IsValid(contentPanel) then return end
            CloseBodygroupEditor()
            ClearContent()
            PopulateDefaultModels()
         end, color_white, XeninUI.Theme.Accent)

         dd:AddChoice("Job Models", function()
            if not IsValid(contentPanel) then return end
            CloseBodygroupEditor()
            ClearContent()
            PopulateJobModels()
         end, color_white, XeninUI.Theme.Accent)

         dd:AddChoice("Bodygroups", function()
            if not IsValid(contentPanel) then return end
            ClearContent()
            OpenBodygroupEditor()
         end, color_white, XeninUI.Theme.Accent)

         dd:AddChoice("Reset Model", function()
            if not IsValid(frame) then return end
            CloseBodygroupEditor()
            net.Start("ResetPlayerModel")
            net.SendToServer()
            frame:Remove()
         end, color_white, Color(255,50,50))
      end

      ClearContent()
      PopulateDefaultModels()
   end)

   net.Receive("UpdateBodygroups", function()
      local entIndex = net.ReadUInt(16)
      local model = net.ReadString()
      local bodygroupsTbl = ReadCompressedTable() or {}

      SyncedBodygroups[entIndex] = { model = model, bodygroups = bodygroupsTbl }

      local ply = Entity(entIndex)
      if IsValid(ply) and ply:IsPlayer() and ply:GetModel() == model then
         ApplyGroups(ply, bodygroupsTbl)
      end
   end)

   timer.Create("BodygroupSyncTimer", 10, 0, function()
      for entIndex, data in pairs(SyncedBodygroups) do
         local ply = Entity(entIndex)
         if IsValid(ply) and ply:IsPlayer() and ply:GetModel() == data.model then
            if not GroupsMatch(ply, data.bodygroups) then
               ApplyGroups(ply, data.bodygroups)
            end
         end
      end
   end)

   hook.Add("PrePlayerDraw", "CCSBodygroupAssert", function(ply)
      local data = SyncedBodygroups[ply:EntIndex()]
      if not data then return end
      local now = RealTime()
      if (data.nextAssert or 0) > now then return end
      data.nextAssert = now + 0.2
      if PlyGetModel(ply) ~= data.model then return end
      if not GroupsMatch(ply, data.bodygroups) then
         ApplyGroups(ply, data.bodygroups)
      end
   end)

   hook.Add("Think", "CCSBodygroupSelf", function()
      local lp = LocalPlayer()
      if not IsValid(lp) then return end
      local data = SyncedBodygroups[lp:EntIndex()]
      if not data then return end
      if PlyGetModel(lp) ~= data.model then return end
      if not GroupsMatch(lp, data.bodygroups) then
         ApplyGroups(lp, data.bodygroups)
      end
   end)

   concommand.Add("ccs_bg_debug", function()
      local lp = LocalPlayer()
      if not IsValid(lp) then return end
      print("[CCS] client model: " .. lp:GetModel())
      local data = SyncedBodygroups[lp:EntIndex()]
      if data then
         print("[CCS] synced entry model: " .. tostring(data.model) .. " (match: " .. tostring(data.model == lp:GetModel()) .. ")")
         for k, v in pairs(data.bodygroups) do
            print("[CCS] synced wants group " .. tostring(k) .. " (" .. type(k) .. ") = " .. tostring(v))
         end
      else
         print("[CCS] synced entry: NONE for entindex " .. lp:EntIndex())
      end
      for i = 0, lp:GetNumBodyGroups() - 1 do
         if lp:GetBodygroupCount(i) > 1 then
            print("[CCS] client sees group " .. i .. " '" .. (lp:GetBodygroupName(i) or "?") .. "' = " .. lp:GetBodygroup(i))
         end
      end
   end)

end

