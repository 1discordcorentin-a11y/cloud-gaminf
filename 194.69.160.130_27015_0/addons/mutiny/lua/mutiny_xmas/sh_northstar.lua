-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_northstar.lua
local X = MutinyXmas

local gear = {
    globe = {
        id = 806150, class = "weapon_mutiny_snowglobe", name = "Snowglobe Launcher", asset = "snowglobe",
        fallback = "models/mutiny/christmas_accessories/snow_globe_pack.mdl", hold = "pistol",
        primary = "Launch globe", secondary = "Sight / airburst", recharge = 3,
        tip = "Right click to sight a bank shot. Fire, then right click again to burst the globe and freeze approaching minions."
    },
    reel = {
        id = 806151, class = "weapon_mutiny_tinselreel", name = "Tinsel Winch", asset = "tinsel",
        fallback = "models/props_junk/wood_spool01.mdl", hold = "pistol",
        primary = "Hook", secondary = "Tow player", recharge = 4,
        tip = "Hook a landed present to collect it, or a low wall to pull yourself forward. Right click a player holding USE to pull them to you."
    },
    hearth = {
        id = 806152, class = "weapon_mutiny_hearth", name = "Hearthfire Lantern", asset = "hearthfire",
        fallback = "models/props_unique/spawn_apartment/lantern.mdl", hold = "slam",
        primary = "Place hearth", secondary = "Kindle ward", recharge = 45,
        tip = "Place it on the ground to heal and thaw players nearby. While it burns, right click to shield everyone in its light from the next Giant hit."
    }
}
local function resolveModel(def)
    def.published = file.Exists(def.path, "WORKSHOP")
    def.model = def.published and def.path or def.fallback
end
for _, def in pairs(gear) do
    def.path = "models/mutiny/christmas/gear/" .. def.asset .. ".mdl"
    resolveModel(def)
end
X.FestiveGear = gear

local globeStep, globeSteps = .04, 60
local globeMins, globeMaxs = Vector(-5,-5,-5), Vector(5,5,5)
function X.GlobeFlight(eye,dir,owner)
    local trace={start=eye,endpos=eye+dir*34,mins=globeMins,maxs=globeMaxs,filter=owner,mask=MASK_SOLID}
    local muzzle=util.TraceHull(trace)
    if muzzle.StartSolid or muzzle.Hit then return end
    return {pos=muzzle.HitPos,velocity=dir*760+Vector(0,0,85),gravity=physenv.GetGravity(),trace=trace,steps=0}
end

function X.StepGlobe(flight)
    local dt=globeStep
    flight.steps=flight.steps+1
    while dt>0 do
        local v=flight.velocity
        local trace=flight.trace
        trace.start=flight.pos
        trace.endpos=flight.pos+(v+flight.gravity*(dt*.5))*dt
        local hit=util.TraceHull(trace)
        local elapsed=dt*hit.Fraction
        flight.pos=hit.HitPos
        flight.velocity=v+flight.gravity*elapsed
        if not hit.Hit then break end
        if hit.StartSolid or hit.HitSky or not hit.HitWorld or flight.bank then
            flight.done=true
            break
        end
        flight.bank=hit.HitPos
        local normal=hit.HitNormal
        local into=flight.velocity:Dot(normal)
        flight.velocity=(flight.velocity-normal*into)*.83-normal*into*.68
        flight.pos=flight.bank+normal*.5
        dt=dt-elapsed
    end
    if flight.steps>=globeSteps then flight.done=true end
end

local projectile = {Type="anim", Base="base_anim", PrintName="Snow globe", Spawnable=false, RenderGroup=RENDERGROUP_BOTH}
if SERVER then
    function projectile:Initialize()
        self:SetModel("models/hunter/misc/sphere025x025.mdl")
        self:SetModelScale(.65,0)
        self:SetMaterial("models/shiny")
        self:SetColor(Color(165,217,239))
        self:SetMoveType(MOVETYPE_NONE)
        self:SetSolid(SOLID_NONE)
        self:SetCollisionBounds(globeMins,globeMaxs)
        self.LaunchTime=CurTime()
        self:SetNW2Float("Expires",self.LaunchTime+globeSteps*globeStep)
    end

    function projectile:AdvanceFlight(now)
        local flight=self.Flight
        if not flight then return true end
        local target=math.floor((now-self.LaunchTime)/globeStep+.0001)
        local bank=flight.bank
        while not flight.done and flight.steps<target do
            X.StepGlobe(flight)
        end
        if flight.bank and not bank then sound.Play("physics/glass/glass_impact_bullet1.wav",flight.bank,60,140) end
        self:SetPos(flight.pos)
        return flight.done
    end

    function projectile:Think()
        if not self.Flight or not IsValid(self:GetOwner()) then self:Remove() return end
        if self:AdvanceFlight(CurTime()) then X.ShatterGlobe(self) return end
        self:NextThink(self.LaunchTime+(self.Flight.steps+1)*globeStep)
        return true
    end
else
    function projectile:Draw() end
    function projectile:DrawTranslucent()
        if X.DrawThrownGlobe then X.DrawThrownGlobe(self) else self:DrawModel() end
    end
end
scripted_ents.Register(projectile,"mutiny_xmas_globe")

local hearth = {Type="anim", Base="base_anim", PrintName="Hearthfire Lantern", Spawnable=false, RenderGroup=RENDERGROUP_BOTH, PhysgunDisabled=true}
if SERVER then
    function hearth:Initialize()
        self:SetModel(gear.hearth.model)
        self:SetMoveType(MOVETYPE_NONE)
        self:SetSolid(SOLID_NONE)
    end
else
    function hearth:Draw() X.DrawFestivePlaced(self,"hearth") end
    function hearth:DrawTranslucent()
        if X.DrawHearthLight then X.DrawHearthLight(self) end
    end
end
scripted_ents.Register(hearth,"mutiny_xmas_hearth")

for key, def in pairs(gear) do
    local w = {Base="weapon_base", Category="MUTINY", PrintName=def.name, WorldModel=def.model,
        ViewModel="models/weapons/c_grenade.mdl", ViewModelFOV=54, UseHands=true, Spawnable=false, AdminSpawnable=false,
        HoldType=def.hold, Slot=4, DrawAmmo=false, DrawCrosshair=false, AutoSwitchTo=false, AutoSwitchFrom=false, Instructions=def.tip,
        Primary={ClipSize=-1,DefaultClip=-1,Automatic=false,Ammo="none"}, Secondary={ClipSize=-1,DefaultClip=-1,Automatic=false,Ammo="none"}}
    function w:Initialize() self:SetHoldType(def.hold) end
    function w:ShouldDropOnDie() return false end
    function w:Deploy()
        self:SendWeaponAnim(ACT_VM_DRAW)
        return true
    end
    function w:PrimaryAttack()
        self:SetNextPrimaryFire(CurTime()+.35)
        if SERVER then X.UseFestiveGear(self,key,false) end
    end
    function w:SecondaryAttack()
        self:SetNextSecondaryFire(CurTime()+.35)
        if SERVER then X.UseFestiveGear(self,key,true) end
    end
    if CLIENT then
        function w:DrawHUD() X.DrawGearHUD(self,key) end
        function w:DrawWorldModel() X.DrawFestiveWorld(self,key) end
        function w:DrawWorldModelTranslucent() end
        function w:PreDrawViewModel(vm) X.GearHand(vm,true) end
        function w:PostDrawViewModel(vm)
            X.GearHand(vm,false)
            X.DrawFestiveView(self,key,vm)
        end
        function w:Holster()
            local p=self:GetOwner()
            if IsValid(p) then X.GearHand(p:GetViewModel(),false) end
            return true
        end
    end
    weapons.Register(w,def.class)
end

hook.Add("SetupMove","MutinyXmas.TinselPull",function(p,mv)
    if p:GetNW2Float("MutinyXmas.TowEnd") <= CurTime() then return end
    if not p:Alive() or p:GetMoveType() ~= MOVETYPE_WALK or p:InVehicle() then return end
    local vel=mv:GetVelocity()
    local delta=p:GetNW2Vector("MutinyXmas.TowPoint")-mv:GetOrigin()
    delta.z=0
    local speed=math.min(500,delta:Length()*5)
    local line=delta:GetNormalized()*speed
    mv:SetVelocity(Vector(line.x,line.y,vel.z))
end)

local function install()
    local cfg=BRICKS_SERVER and BRICKS_SERVER.CONFIG and BRICKS_SERVER.CONFIG.UNBOXING
    if not cfg or not cfg.Items then return false end
    for _,def in pairs(gear) do
        local id = cfg.Items[tostring(def.id)] and tostring(def.id) or def.id
        if not cfg.Items[id] and isstring(next(cfg.Items)) then id=tostring(def.id) end
        local old=cfg.Items[id]
        local function compatible(item)
            local cls=item and item.ReqInfo and item.ReqInfo[1]
            return not item or cls==def.class or (def.id==806150 and cls=="weapon_mutiny_northstar")
        end
        if compatible(old) then
            local item=old or {}
            item.Name,item.Type,item.Rarity,item.Model,item.GiveawayOnly=def.name,"PermWeapon","Festive",def.model,true
            item.ReqInfo={def.class}
            cfg.Items[id]=item
            local get=BRICKS_SERVER.UNBOXING and BRICKS_SERVER.UNBOXING.Func and BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey
            local cached=get and get("ITEM_"..def.id)
            if cached and cached~=item and compatible(cached) then table.Merge(cached,item) end
        else
            ErrorNoHalt("[Advent] Occupied festive gear item "..def.id.."\n")
        end
        local inv=XeninInventory and XeninInventory.Config
        if inv and inv.Blacklist then inv.Blacklist[def.class]=true end
    end
    local dev=BRICKS_SERVER.DEVCONFIG
    local perm=dev and dev.UnboxingItemTypes and dev.UnboxingItemTypes.PermWeapon
    if CLIENT and perm and (not X.FestiveModelDisplay or perm.ModelDisplay~=X.FestiveModelDisplay) then
        local previous=perm.ModelDisplay
        X.FestiveModelDisplay=function(panel,info)
            if previous then previous(panel,info) end
            if not info or not X.GearPreview then return end
            for _,def in pairs(X.FestiveGear) do
                if info[1]==def.class then X.GearPreview(panel,"ITEM_"..def.id) return end
            end
        end
        perm.ModelDisplay=X.FestiveModelDisplay
    end
    return true
end
local function queue()
    timer.Create("MutinyXmas.FestiveCatalog",1,120,function() if install() then timer.Remove("MutinyXmas.FestiveCatalog") end end)
end
for _,event in ipairs({"InitPostEntity","OnReloaded","BRS.Hooks.ConfigLoad","BRS.Hooks.DevConfigLoad","BRS.Hooks.ConfigReceived"}) do
    hook.Add(event,"MutinyXmas.FestiveCatalog",queue)
end
if not install() then queue() end

local function refreshModels()
    local changed,complete=false,true
    for key,def in pairs(gear) do
        local old=def.model
        resolveModel(def)
        if not def.published then complete=false end
        if old~=def.model then
            changed=true
            local stored=weapons.GetStored(def.class)
            if stored then stored.WorldModel=def.model end
            if SERVER then
                util.PrecacheModel(def.model)
                for _,w in ipairs(ents.FindByClass(def.class)) do
                    w.WorldModel=def.model
                    w:SetModel(def.model)
                end
                if key=="hearth" then
                    for _,lamp in ipairs(ents.FindByClass("mutiny_xmas_hearth")) do lamp:SetModel(def.model) end
                end
            end
        end
    end
    if changed then
        if not install() then queue() end
        if CLIENT then hook.Run("MutinyXmas.FestiveModels") end
    end
    return complete
end
hook.Add("GameContentChanged","MutinyXmas.FestiveModels",function() refreshModels() end)
if not (gear.globe.published and gear.reel.published and gear.hearth.published) then
    timer.Create("MutinyXmas.FestiveModels",5,120,function()
        if refreshModels() then timer.Remove("MutinyXmas.FestiveModels") end
    end)
end

