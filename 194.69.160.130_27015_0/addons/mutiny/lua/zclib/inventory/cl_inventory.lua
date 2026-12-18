-- oink.industries
-- lua source: addons/mutiny/lua/zclib/inventory/cl_inventory.lua
if SERVER then return end

local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local EntHealth = EntMeta.Health
local EntGetClass = EntMeta.GetClass
local PlyGetEyeTrace = PlyMeta.GetEyeTrace
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zclib = zclib or {}
zclib.Inventory = zclib.Inventory or {}

net.Receive("zclib_player_open", function(len)
    zclib.Debug_Net("zclib_player_open",len)

    local entInv = net.ReadEntity()

    zclib.PointerSystem.Stop()

    zclib.vgui.Page("Your Inventory",function(main,top)

        main:SetWide(650 * zclib.wM)

        local close_btn = zclib.vgui.ImageButton(940 * zclib.wM,10 * zclib.hM,50 * zclib.wM, 50 * zclib.hM,top,zclib.Materials.Get("close"),function()
            main:Close()
        end,false)
        close_btn:Dock(RIGHT)
        close_btn:DockMargin(10 * zclib.wM,0 * zclib.hM,0 * zclib.wM,0 * zclib.hM)
        close_btn.IconColor = zclib.colors["red01"]

        local seperator = zclib.vgui.AddSeperator(top)
        seperator:SetSize(5 * zclib.wM, 50 * zclib.hM)
        seperator:Dock(RIGHT)
        seperator:DockMargin(10 * zclib.wM,0 * zclib.hM,0 * zclib.wM,0 * zclib.hM)

        local inv = zclib.Inventory.VGUI({
            parent = main,
            inv_ent = entInv,
            ExtraData = {
                SizeW = 80,
                SizeH = 80,
            },

            CanSelect = function(ItemData ,slot_data) return true end,

            OnDragDrop = function(DragPanel,ReceiverPanel) end
        })
        inv:SetSize(650 * zclib.wM, 370 * zclib.hM)

        main.OnInventoryChanged = function()

            if not IsValid(main.Inventory) then return end

            main.Inventory:Update(zclib.Inventory.Get(entInv))
        end
    end)
end)

net.Receive("zclib_Inventory_Sync", function(len)
    zclib.Debug_Net("zclib_Inventory_Sync", len)
    local dataLength = net.ReadUInt(16)
    local dataDecompressed = util.Decompress(net.ReadData(dataLength))
    local inv = util.JSONToTable(dataDecompressed)
    local ent = net.ReadEntity()
    local ent_index = net.ReadUInt(16)

    if inv then

        zclib.InventoryCache[ent_index] = table.Copy(inv)

        if IsValid(ent) then
            ent.zclib_inv = table.Copy(inv)

            hook.Run("zclib_OnInventorySynch",ent)
        end
        ent.InventoryChanged = true
    end

    if inv and IsValid(zclib_main_panel) and (ent == zclib.vgui.ActiveEntity or ent == LocalPlayer()) and zclib_main_panel.OnInventoryChanged then
        zclib_main_panel:OnInventoryChanged()
    end
end)

local function DrawPickupIndicator()
    local tr = PlyGetEyeTrace(LocalPlayer())
    if tr == nil then return end
    local ent = tr.Entity
    if not IsValid(ent) then return end
    if zclib.Inventory.CanPickup(EntGetClass(ent)) == false then return end

    local pos = EntGetPos(ent)
    pos = pos:ToScreen()

    local am = zclib.ItemDefinition.GetAmount(EntGetClass(ent),ent)
    if am > 1 then am = "x" .. am else am = nil end

    local he = EntHealth(ent)
    if he and he > 0 then he = (1 / ent:GetMaxHealth()) * EntHealth(ent) else he = nil end
    zclib.util.DrawInfoBox(pos,{
        txt01 = zclib.Inventory.GetEntityName(ent),
        txt02 = "[ALT + E]",
        txt03 = am,
        color = zclib.colors["green01"],
        bar_fract = he,
        bar_col01 = zclib.colors["red01"],
        bar_col02 = zclib.colors["green01"],
    })
end

zclib.Hook.Add("HUDPaint", "zclib_player_inventory", function() if zclib.config.Inventory.ShowItemPickup then DrawPickupIndicator() end end)

function zclib.Inventory.Slot(ItemData,GotSelected,CanSelect,OnSelect,PreDraw,PostDraw)
    local main_pnl = vgui.Create("zclib_inventory_slot")
    main_pnl:SetSize(200 * zclib.wM, 200 * zclib.hM)

    function main_pnl:PreDraw(w, h)
        if PreDraw then pcall(PreDraw,w,h,self,self.ItemData) end
    end

    function main_pnl:PostDraw(w, h)
        if PostDraw then pcall(PostDraw,w,h,self,self.ItemData) end
    end

    function main_pnl:CanSelect()
        local _,canselect = xpcall( CanSelect, function() end, self.ItemData )
        return canselect
    end

    function main_pnl:OnSelect()
        pcall(OnSelect,self.ItemData)
    end

    function main_pnl:GotSelected()
        local _,isselect = xpcall( GotSelected, function() end, self.ItemData )
        return isselect
    end

    return main_pnl
end

zclib.Inventory.SelectedSlot = nil

function zclib.Inventory.VGUI(data)
    zclib.Debug("zclib.Inventory.VGUI")

    if IsValid(data.parent.Inventory) then data.parent.Inventory:Remove() end

    local title = (data.ExtraData and data.ExtraData.title) and data.ExtraData.title
    local main = zclib.vgui.Panel(data.parent, title)
    main:SetSize(600 * zclib.wM, 300 * zclib.hM)

    main.Think = function() zclib.Inventory.ClickLogic(vgui.GetHoveredPanel()) end
    data.parent.Inventory = main

    main.inv_ent = data.inv_ent

    main.SlotOptions = data.SlotOptions

    local list,scroll = zclib.vgui.List(main)
    list:DockMargin(0 * zclib.wM,0 * zclib.hM,-15 * zclib.wM,0 * zclib.hM)
    scroll:DockMargin(10 * zclib.wM,10 * zclib.hM,0 * zclib.wM,0 * zclib.hM)
    scroll.Paint = function(s, w, h)

    end

    local itmW,itmH = 100, 100
    local ItemSize
    if data.ExtraData then
        if data.ExtraData.ItemSize then ItemSize = data.ExtraData.ItemSize end
        if data.ExtraData.SizeW then itmW = data.ExtraData.SizeW end
        if data.ExtraData.SizeH then itmH = data.ExtraData.SizeH end
    end

    main.Items = {}
    main.UpdateItem = function(self,slot_id,slot_data)
        if slot_data == nil then return end

        local item_pnl = main.Items[slot_id]

        if not IsValid(item_pnl) then

            local fitmW = (ItemSize or itmW) * zclib.wM
            local fitmH = (ItemSize or itmH) * zclib.hM

            item_pnl = vgui.Create("zclib_inventory_slot")
            item_pnl:SetSize(fitmW, fitmH)
            item_pnl:SetPos( fitmW * slot_id, fitmH )

            function item_pnl:PreDraw(w, h)
                if data.PreDraw then pcall(data.PreDraw,w,h,self,self.ItemData) end
            end

            function item_pnl:PostDraw(w, h)
                if data.PostDraw then pcall(data.PostDraw,w,h,self,self.ItemData) end
            end

            function item_pnl:CanSelect()
                if data.CanSelect == nil then return false end
                if zclib.Inventory.SlotIsEmpty(data.inv_ent,slot_id) == true then
                    return false
                else
                    local _,canselect = xpcall( data.CanSelect, function() end, itmDat ,slot_data)
                    return canselect
                end
            end

            function item_pnl:OnSelect()
                zclib.Inventory.SelectedSlot = self

                zclib.Inventory.RemoveSlotOptions()
                zclib.Inventory.SlotOptions(self,slot_id)

                if data.OnSelect then pcall(data.OnSelect,slot_id,item_pnl) end
            end

            function item_pnl:OnClick()
                if data.OnClick then pcall(data.OnClick,slot_id,item_pnl) end
            end

            function item_pnl:GotSelected()
                return zclib.Inventory.SelectedSlot == self
            end

            list:Add(item_pnl)

            if main.Items == nil then main.Items = {} end
            main.Items[slot_id] = item_pnl
        end

        item_pnl.Inventory = main

        item_pnl.inv_ent = data.inv_ent

        if slot_data and table.Count(slot_data) > 0 and slot_data.Price == nil then slot_data.Price = zclib.ItemDefinition.GetPrice(slot_data.Class,slot_data) end

        item_pnl.slot_id = slot_id
        item_pnl.slot_data = slot_data

        item_pnl:Update(slot_data)

        if data.OnItemUpdate then pcall(data.OnItemUpdate,slot_id,slot_data,item_pnl) end

        local DragBaseID = "zcLibDragBase_" .. data.inv_ent:EntIndex()

        if item_pnl.slot_data and table.IsEmpty(item_pnl.slot_data) == false then
            item_pnl:Droppable( DragBaseID )
        end

        item_pnl:Receiver(DragBaseID, function(s, panels, bDoDrop, Command, x, y)
            if bDoDrop and data.OnDragDrop then
                local rec = s
                for k, v in pairs(panels) do
                    local dra = v
                    if dra == nil then continue end
                    if dra == rec then continue end

                    dra:OnDrop()

                    if data.OnDragDrop(dra, rec) == true then break end

                    zclib.Inventory.Drag(dra.inv_ent,rec.inv_ent,dra.slot_id,rec.slot_id,dra,rec)
                    break
                end
            end
        end)

        local function OnDropToFloor()
            if not IsValid(zclib_main_panel) then return false end
            local mX,mY = input.GetCursorPos()

            local pX,pY = zclib_main_panel:GetPos()

            local maxX, maxY = pX - 10 * zclib.wM,pY + zclib_main_panel:GetTall()
            local minX, minY = pX - 110 * zclib.wM,pY

            if mX > minX and mX < maxX and mY > minY and mY < maxY then
                return true
            else
                return false
            end
        end

        item_pnl.OnStartDragging = function()
            zclib.Hook.Add("HUDPaint", "zclib_player_inventory_droptofloor", function()
                if IsValid(item_pnl) and IsValid(zclib_main_panel) then

                    local slotPnl = vgui.GetHoveredPanel()
                    if IsValid(slotPnl) then
                        slotPnl.LastHoveredByDragPanel = CurTime()
                    end

                    local x,y = zclib_main_panel:GetPos()
                    draw.RoundedBox(5, x - 110 * zclib.wM, y, 100 * zclib.hM, zclib_main_panel:GetTall(), zclib.colors["black_a200"])
                    if OnDropToFloor() then
                        zclib.util.DrawOutlinedBox(x - 110 * zclib.wM, y, 100 * zclib.hM, zclib_main_panel:GetTall(), 2, zclib.colors["green01"])
                    end
                    draw.SimpleText("DROP", zclib.GetFont("zclib_font_medium"), x - 60 * zclib.wM, y + (zclib_main_panel:GetTall() / 2), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                else
                    zclib.Hook.Remove("HUDPaint", "zclib_player_inventory_droptofloor")
                end
            end)
        end

        item_pnl.OnStopDragging = function()
            zclib.Hook.Remove("HUDPaint", "zclib_player_inventory_droptofloor")

            local pnl = vgui.GetHoveredPanel()
            if OnDropToFloor() and (pnl == nil or pnl:GetClassName() == "CGModBase") then
                zclib.Inventory.DropToFloor(data.inv_ent,item_pnl.slot_id)
            end
        end

    end

    main.Update = function(s,inv) for slot_id, slot_data in pairs(inv) do main:UpdateItem(slot_id,slot_data) end end
    main:Update(zclib.Inventory.Get(data.inv_ent))

    scroll:InvalidateLayout(true)
    scroll:SizeToChildren(false, true)

    list:InvalidateLayout(true)
    list:SizeToChildren(false, true)

    main:InvalidateLayout(true)
    main:SizeToChildren(false, true)

    return main
end

function zclib.Inventory.SlotOptions(pnl,slot)

    if pnl.Inventory.SlotOptions and table.Count(pnl.Inventory.SlotOptions) <= 0 then return end

    local SlotData = zclib.Inventory.GetSlotData(pnl.Inventory.inv_ent,slot)
    if SlotData == nil then return end
    if SlotData.Class == nil then return end

    local ItemDefinition = zclib.ItemDefinition.Get(SlotData.Class)

    local bg_pnl = vgui.Create("DPanel",pnl.Inventory)
    bg_pnl:Dock(FILL)
    bg_pnl.Paint = function(s, w, h)
        if input.IsKeyDown(KEY_ESCAPE) then s:Remove() end
        zclib.util.DrawBlur(s, 1, 5)
        draw.RoundedBox(5, 0, 0, w, h, zclib.colors["black_a100"])
    end
    zclib.vgui.SlotOptionPanel = bg_pnl
    bg_pnl:InvalidateLayout( true )
    bg_pnl:InvalidateParent(true)

    local main_pnl = vgui.Create("DPanel",bg_pnl)
    main_pnl:SetSize(300 * zclib.wM, 500 * zclib.hM)
    main_pnl:Center()
    main_pnl.Paint = function(s, w, h)

        draw.RoundedBox(5, 0,0, w, h , zclib.colors["ui00"])

        draw.SimpleText("Options", zclib.GetFont("zclib_font_medium"), w / 2, 5 * zclib.hM, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        draw.RoundedBox(0, 5 * zclib.wM,40 * zclib.hM, w - (10 * zclib.wM), 4 * zclib.hM , zclib.colors["ui02"])
    end

    main_pnl:DockPadding(5 * zclib.wM, 50 * zclib.hM, 5 * zclib.wM, 5 * zclib.hM)

    main_pnl.slot = slot

    local function OptionButton(color_overwrite,txt,tooltip,action)
        local bttn_pnl = vgui.Create("DButton", main_pnl)
        bttn_pnl:Dock(TOP)
        bttn_pnl:DockMargin( 0, 0, 0, 5  * zclib.hM )
        bttn_pnl:SetSize(main_pnl:GetWide(), 30 * zclib.hM)
        bttn_pnl:SetAutoDelete(true)
        bttn_pnl:SetText("")
        bttn_pnl.IsOptionBoxButton = true

        local desc = string.Replace(tooltip or txt,"$ItemName",pnl.slot_data.Name)
        if pnl.slot_data.Price then desc = string.Replace(desc,"$ItemPrice",zclib.Money.Display(pnl.slot_data.Price)) end

        bttn_pnl:SetTooltip(desc)
        bttn_pnl.Paint = function(s, w, h)
            draw.RoundedBox(0, 0, 0, w, h, zclib.colors["ui02"])
            draw.SimpleText(txt, zclib.GetFont("zclib_font_small"), w / 2, h / 2, color_overwrite, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            if s:IsHovered() then
                draw.RoundedBox(0, 0, 0, w, h, zclib.colors["white_a15"])
            end
        end
        bttn_pnl.DoClick = function()
            pcall(action)
        end
    end

    if pnl.Inventory.SlotOptions then
        for k,v in ipairs(pnl.Inventory.SlotOptions) do
            OptionButton(v.color,v.name,v.desc,function()
                v.func(slot,pnl)
                zclib.Inventory.RemoveSlotOptions()
            end)
        end
    else

        if ItemDefinition and ItemDefinition.OnUse then
            OptionButton(zclib.colors["blue01"],"Use","Uses $ItemName.",function()
                zclib.Inventory.UseItem(pnl.Inventory.inv_ent,slot)
            end)
        end

        if zclib.ItemDefinition.IsWeapon(SlotData.Class,SlotData) then
            OptionButton(zclib.colors["blue01"],"Equipt","Equipt $ItemName.",function()
                zclib.Inventory.EquiptItem(pnl.Inventory.inv_ent,slot)
                zclib.vgui.ForceClose()
            end)
        end

        if (ItemDefinition == nil or ItemDefinition.PreventDrop == nil) and pnl.Inventory.inv_ent ~= LocalPlayer() then
            OptionButton(zclib.colors["text01"],"Collect","Collects $ItemName and places it in your inventory.",function()
                zclib.Inventory.CollectItem(pnl.Inventory.inv_ent,slot)
            end)
        end

        if ItemDefinition == nil or ItemDefinition.PreventDrop == nil then
            OptionButton(zclib.colors["text01"],"Place","Places $ItemName in the world or send to some inventory.",function()
                zclib.Inventory.ThrowItem(pnl.Inventory.inv_ent,slot)
            end)
        end

        OptionButton(zclib.colors["red01"],"Destroy","Destroy $ItemName.",function()
            zclib.Inventory.DestroyItem(pnl.Inventory.inv_ent,slot)
        end)
    end

    main_pnl:InvalidateLayout( true )
    main_pnl:SizeToChildren( false, true )
    main_pnl:Center()
    return main_pnl
end

function zclib.Inventory.RemoveSlotOptions()
    zclib.Inventory.SelectedSlot = nil
    if IsValid(zclib.vgui.SlotOptionPanel) then
        zclib.vgui.SlotOptionPanel:Remove()
    end
end

local RightClickIsDown = false
local LefClickIsDown = false
function zclib.Inventory.ClickLogic(pnl)

    if (input.IsMouseDown(MOUSE_RIGHT) and not RightClickIsDown) or (input.IsMouseDown(MOUSE_LEFT) and not LefClickIsDown) then
        if not IsValid(pnl) then
            zclib.Inventory.RemoveSlotOptions()
        else
            if pnl.IsOptionBoxButton then return end

            zclib.Inventory.RemoveSlotOptions()
        end
    end

    LefClickIsDown = input.IsMouseDown(MOUSE_LEFT)
    RightClickIsDown = input.IsMouseDown(MOUSE_RIGHT)
end

function zclib.Inventory.DropToFloor(ent,SlotID)
    net.Start("zclib_Inventory_DropToFloor")
    net.WriteEntity(ent)
    net.WriteInt(SlotID,16)
    net.SendToServer()
end

function zclib.Inventory.Drag(DraggedEnt,ReceiverEnt,DraggedID,ReceiverID,DraggedPnl,ReceiverPnl)

    net.Start("zclib_Inventory_Drag")
    net.WriteEntity(DraggedEnt)
    net.WriteEntity(ReceiverEnt)
    net.WriteInt(DraggedID,10)
    net.WriteInt(ReceiverID,10)
    net.SendToServer()

    local ply = LocalPlayer()
    if not IsValid(DraggedEnt) then return end
    if not IsValid(ReceiverEnt) then return end
    if DraggedID == nil then return end
    if ReceiverID == nil then return end
    if zclib.util.InDistance(EntGetPos(DraggedEnt), EntGetPos(ply), 500) == false then return end

    local DraggedData = zclib.Inventory.GetSlotData(DraggedEnt,DraggedID)
    local ReceiverData = zclib.Inventory.GetSlotData(ReceiverEnt,ReceiverID)

    local result01 = hook.Run("zclib_Inventory_OnDragDrop",ply,DraggedEnt,DraggedData,ReceiverData,DraggedPnl,ReceiverPnl)
    if result01 then return end

    local ModifiedReceiverData = hook.Run("zclib_Inventory_DragDrop_CanUse",ply,DraggedEnt,DraggedData,ReceiverData,DraggedPnl,ReceiverPnl)
    if ModifiedReceiverData then return end

    local ResultData = hook.Run("zclib_Inventory_DragDrop_CanCombine",ply,DraggedEnt,DraggedData,ReceiverData,DraggedPnl,ReceiverPnl)
    if ResultData then return end
end

function zclib.Inventory.CollectItem(ent,slot)
    net.Start("zclib_Inventory_Collect")
    net.WriteEntity(ent)
    net.WriteUInt(slot,16)
    net.SendToServer()

    zclib.Inventory.RemoveSlotOptions()
end

function zclib.Inventory.UseItem(ent,slot)

    zclib.Inventory.RemoveSlotOptions()

    local Result
    local SlotData = zclib.Inventory.GetSlotData(ent,slot)
    if SlotData and SlotData.Class then
        local ItemDefinition = zclib.ItemDefinition.Get(SlotData.Class)
        if ItemDefinition and ItemDefinition.OnUse then
            Result = ItemDefinition.OnUse(LocalPlayer())
        end
    end
    if Result then return end

    net.Start("zclib_Inventory_Use")
    net.WriteEntity(ent)
    net.WriteInt(slot,10)
    net.SendToServer()
end

function zclib.Inventory.EquiptItem(ent,slot)

    zclib.Inventory.RemoveSlotOptions()

    net.Start("zclib_Inventory_Equipt")
    net.WriteEntity(ent)
    net.WriteInt(slot,10)
    net.SendToServer()
end

function zclib.Inventory.DestroyItem(ent,slot)
    net.Start("zclib_Inventory_Destroy")
    net.WriteEntity(ent)
    net.WriteInt(slot,10)
    net.SendToServer()

    zclib.Inventory.RemoveSlotOptions()
end

function zclib.Inventory.ThrowItem(from, SlotID)

    local SlotData = zclib.Inventory.GetSlotData(from,SlotID)
    if SlotData == nil or table.IsEmpty(SlotData) then
        return
    end

    zclib_main_panel:Close()

    zclib.PointerSystem.Start(from, function()

        zclib.PointerSystem.Data.MainColor = zclib.colors["green01"]
        zclib.PointerSystem.Data.ActionName = "Throw"
        zclib.PointerSystem.Data.CancelName = "Cancel"
    end, function()

        zclib.Inventory.SelectedSlot = nil

        SlotData = zclib.Inventory.GetSlotData(from,SlotID)
        if SlotData == nil or table.IsEmpty(SlotData) then
            zclib.PointerSystem.Stop()
            return
        end

        if SlotData.Model == nil and not IsValid(zclib.PointerSystem.Data.Target) then
            zclib.vgui.Notify("You cant place this on the floor!",NOTIFY_ERROR)
            return
        end

        if zclib.util.InDistance(zclib.PointerSystem.Data.Pos, EntGetPos(LocalPlayer()), 500) == false then
            zclib.vgui.Notify("Too far away!",NOTIFY_ERROR)
            return
        end

        net.Start("zclib_Inventory_Throw")
        net.WriteEntity(from)
        net.WriteEntity(zclib.PointerSystem.Data.Target or NULL)
        net.WriteVector(zclib.PointerSystem.Data.Pos)
        net.WriteUInt(SlotID,16)
        net.SendToServer()

        local toPos = zclib.PointerSystem.Data.Pos
        if IsValid(zclib.PointerSystem.Data.Target) then
            toPos = EntGetPos(zclib.PointerSystem.Data.Target)
        end

        local traveltime = zclib.Inventory.GetThrowTime(EntGetPos(from),toPos)
        zclib.ItemShooter.Add(EntGetPos(from) + Vector(0,0,25),toPos + Vector(0,0,25),traveltime,function(ent)

            zclib.Inventory.ApplyItemVisuals(ent,SlotData)

            hook.Run("zclib_Inventory_PreItemThrown",SlotID,ent,from,zclib.PointerSystem.Data.Target or toPos)
        end)

        zclib.PointerSystem.Stop()
    end, function()

        if IsValid(zclib.PointerSystem.Data.HitEntity) and zclib.Inventory.IsThrowTarget(zclib.PointerSystem.Data.HitEntity,from,SlotID) then
            zclib.PointerSystem.Data.Target = zclib.PointerSystem.Data.HitEntity
        else
            zclib.PointerSystem.Data.Target = nil
        end

        if zclib.util.InDistance(zclib.PointerSystem.Data.Pos, EntGetPos(LocalPlayer()), 500) then
            zclib.PointerSystem.Data.MainColor = zclib.colors["green01"]
        else
            zclib.PointerSystem.Data.MainColor = zclib.colors["red01"]
        end

        if IsValid(zclib.PointerSystem.Data.PreviewModel) then
            if IsValid(zclib.PointerSystem.Data.Target) then
                zclib.PointerSystem.Data.PreviewModel:SetColor(zclib.PointerSystem.Data.MainColor)
                zclib.PointerSystem.Data.PreviewModel:SetPos(EntGetPos(zclib.PointerSystem.Data.Target))
                zclib.PointerSystem.Data.PreviewModel:SetAngles(EntGetAngles(zclib.PointerSystem.Data.Target))
                zclib.PointerSystem.Data.PreviewModel:SetModel(zclib.PointerSystem.Data.Target:GetModel())
                zclib.PointerSystem.Data.PreviewModel:SetModelScale(zclib.PointerSystem.Data.Target:GetModelScale())
                zclib.PointerSystem.Data.PreviewModel:SetNoDraw(false)
            else
                zclib.PointerSystem.Data.PreviewModel:SetNoDraw(true)
            end
        end
    end,nil,function()
    end)
end

