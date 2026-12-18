-- oink.industries
-- lua source: addons/mutiny/lua/s_printer/sh_sprinter.lua
sPrinter.loadDarkRPContent = function()
    DarkRP.createCategory{
        name = sPrinter.config["drp_category"],
        categorises = "entities",
        startExpanded = true,
        color = CLIENT and sPrinter.config["drp_category_color"] or Color(255,255,255),
        canSee = function(ply) return true end,
        sortOrder = sPrinter.config["drp_sortorder"]
    }

    DarkRP.createEntity(slib.getLang("sprinter", sPrinter.config["language"], "rack"), {
        ent = "sprinter_rack",
        model = "models/stromic/rack.mdl",
        price = sPrinter.config["rack"]["price"],
        max = sPrinter.config["rack"]["max"] or 1,
        category = sPrinter.config["drp_category"],
        allowed = (!table.IsEmpty(sPrinter.config["rack"]["allowed"]) and sPrinter.config["rack"]["allowed"] or nil),
        cmd = "buy_spprinter_rack",
        customCheck = sPrinter.config["rack"]["customCheck"],
        CustomCheckFailMsg = sPrinter.config["rack"]["CustomCheckFailMsg"]
    })

    for name, data in SortedPairsByMemberValue(sPrinter.config.printers, "sortorder") do
        local ENT = {}

        ENT.Base = "sprinter_base"
        ENT.Category = "sPrinter"
        ENT.PrintName = name
        ENT.Author = "Stromic"
        ENT.Spawnable = true
        ENT.name = name
        ENT.data = data

        local classstring = string.lower(string.gsub(name, " ", "_"))
        local classname = "sprinter_"..classstring
        scripted_ents.Register( ENT, classname)

        if SERVER then
            function ENT:PostInit()
                if data.bodycolor then
                    self:SetColor(data.bodycolor)
                end
            end
        end

        DarkRP.createEntity(name, {
            ent = classname,
            model = "models/stromic/money_printer.mdl",
            price = data.price,
            category = sPrinter.config["drp_category"],
            customCheck = data.customCheck and data.customCheck or data.usergroup and function(ply) return CLIENT or data.usergroup[ply:GetUserGroup()] end or nil,
            CustomCheckFailMsg = data.failmsg and data.failmsg or nil,
            max = data.max or 1,
            allowed = data.allowed and data.allowed or nil,
            cmd = "buy_sp"..classstring
        })
    end
end

local SWEP = {Primary = {}, Secondary = {}}

if CLIENT then
    SWEP.PrintName = slib.getLang("sprinter", sPrinter.config["language"], "swep-name")
    SWEP.Slot = 4
    SWEP.SlotPos = 1
    SWEP.DrawAmmo = false
    SWEP.DrawCrosshair = true
    SWEP.Instructions = slib.getLang("sprinter", sPrinter.config["language"], "swep-instructions")
end

SWEP.Author = "Stromic"
SWEP.Category = "sPrinter"
SWEP.WorldModel	= ""

SWEP.Spawnable = true
SWEP.AdminOnly = false

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = 0
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = ""

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = 0
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = ""

SWEP.PrimaryAttack = function() end
SWEP.SecondaryAttack = function() end

SWEP.PreDrawViewModel = function() return true end

function SWEP:Initialize()
    self:SetHoldType("normal")
end

if SERVER then
    local items = {}

   local function CanPlacePrinter(ply, printer)
    local pName = printer.name or printer.PrintName
    local cfg   = sPrinter.config.printers[pName]
    if not cfg then return true end

    local limit = tonumber(cfg.max or 0)
    if limit <= 0 then return false end

    local owned = 0
    for _, ent in ipairs(ents.GetAll()) do
        if ent.sPrinter_ent
        and (ent.name == pName or ent.PrintName == pName)
        and ent.CPPIGetOwner and ent:CPPIGetOwner() == ply then
            owned = owned + 1
            if owned >= limit then return false end
        end
    end
    return true
end

local function unholsterPrinter(swep, printer, key)
    local ply = IsValid(swep.Owner) and swep.Owner or swep
    if not IsValid(ply) then
        items[swep][key] = nil
        return
    end

    local printerOwner = printer.CPPIGetOwner and printer:CPPIGetOwner() or nil

    local posBase = ply
    if ply:IsPlayer() then
        local tr = util.TraceLine{
            start   = ply:EyePos(),
            endpos  = ply:EyePos() + ply:GetAimVector() * 85,
            filter  = ply
        }
        posBase = tr.HitPos
    else
        posBase = posBase:GetPos()
        posBase.z = posBase.z + (20 * key)
    end

    printer:SetCollisionGroup(COLLISION_GROUP_NONE)
    printer:SetNoDraw(false)
    printer:SetPos(posBase)

    local phys = printer:GetPhysicsObject()
    if IsValid(phys) then
        phys:EnableMotion(true)
        phys:Wake()
    end

    items[swep][key] = nil
end
    function SWEP:PrimaryAttack()
        self:SetNextPrimaryFire(CurTime() + 0.5)
        local owner = self.Owner

        if !IsValid(owner) then return end

        items[self] = items[self] or {}

        local printerCount = 0

        for k,v in ipairs(items[self]) do
            if !IsValid(v) then continue end
            printerCount = printerCount + 1
        end

        local max = isnumber(sPrinter.config["max_printer_bag"]) and sPrinter.config["max_printer_bag"] or sPrinter.config["max_printer_bag"][owner:GetUserGroup()] or sPrinter.config["max_printer_bag"]["default"]

        if printerCount >= max then
            slib.notify(sPrinter.config["prefix"]..slib.getLang("sprinter", sPrinter.config["language"], "full-printer-bag"), owner)
        return end

        local trace = owner:GetEyeTrace()
        local ent = trace.Entity

        if !IsValid(ent) or ent:GetPos():DistToSqr(owner:GetPos()) > 10000 or ent.Base ~= "sprinter_base" then return end
        if IsValid(ent:GetRack()) then ent:Eject() end

        items[self][#items[self] + 1] = ent

        ent:SetCollisionGroup(10)
        ent:SetNoDraw(true)
        ent:SetPos(Vector(0,0,999))
        ent:Power(false)

        local phys = ent:GetPhysicsObject()
        if IsValid(phys) then
            phys:EnableMotion(false)
        end
    end

    function SWEP:SecondaryAttack()
        self:SetNextSecondaryFire(CurTime() + 0.5)

        if !items[self] or table.IsEmpty(items[self]) then return end

        for i = table.Count(items[self]), 0, -1 do
            local printer = items[self][i]
            if !IsValid(printer) then continue end
            unholsterPrinter(self, printer, i)
            break
        end
    end

    function SWEP:OnRemove()
        if !items[self] or table.IsEmpty(items[self]) then return end
        for i = 1, table.Count(items[self]) do
            local printer = items[self][i]
            if !IsValid(printer) then continue end
            unholsterPrinter(self, printer, i)
        end
    end
end

weapons.Register( SWEP, "sprinter_bag" )
