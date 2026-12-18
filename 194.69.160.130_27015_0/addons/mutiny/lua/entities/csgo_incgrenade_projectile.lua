-- oink.industries
-- lua source: addons/mutiny/lua/entities/csgo_incgrenade_projectile.lua
AddCSLuaFile()
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.Spawnable = false

function ENT:Draw()
self.Entity:DrawModel()
end

function ENT:Initialize()
if SERVER then
self.Entity:SetModel( "models/csgo/weapons/w_eq_incendiarygrenade_thrown.mdl" )
self.Entity:SetMoveType( MOVETYPE_VPHYSICS )
self.Entity:SetSolid( SOLID_VPHYSICS )
self.Entity:PhysicsInit( SOLID_VPHYSICS )
self.Entity:SetCollisionGroup( COLLISION_GROUP_WEAPON )
self.Entity:DrawShadow( true )
end
self.ActiveTimer = CurTime() + 1.5
self.IgniteEnd = 0
self.IgniteEndTimer = CurTime()
self.IgniteStage = 0
self.IgniteStageTimer = CurTime()
self.ImpactPos = nil
self.ImpactNormal = nil
end

function ENT:FindFirePosition( basePos, offsetX, offsetY )
local startPos = basePos + Vector( offsetX, offsetY, 32 )
local endPos = basePos + Vector( offsetX, offsetY, -128 )
local tr = util.TraceLine( {
start = startPos,
endpos = endPos,
mask = MASK_SOLID_BRUSHONLY
} )
if tr.Hit and not tr.HitSky then
return tr.HitPos + Vector( 0, 0, 1 )
end
tr = util.TraceLine( {
start = startPos,
endpos = endPos,
mask = MASK_SOLID
} )
if tr.Hit and not tr.HitSky then
return tr.HitPos + Vector( 0, 0, 1 )
end
tr = util.TraceLine( {
start = basePos,
endpos = basePos + Vector( offsetX, offsetY, 0 ),
mask = MASK_SOLID
} )
if tr.Hit then
return tr.HitPos + tr.HitNormal * 2
end
return basePos + Vector( offsetX * 0.5, offsetY * 0.5, 1 )
end

function ENT:SpawnFireAtPosition( pos, firesize, damagescale, spawnflags )
if not pos then return end

local fire = ents.Create( "env_fire" )
if IsValid(fire) then
    fire:SetPos( pos )
    fire:SetKeyValue( "firesize", tostring(firesize or 64) )
    fire:SetKeyValue( "damagescale", "0" )
    if spawnflags then
        fire:SetKeyValue( "spawnflags", tostring(spawnflags) )
    end
    fire:SetOwner( self.Owner )
    fire:Spawn()
    fire:Fire( "StartFire", "", 0 )
    timer.Simple( 7, function()
        if IsValid( fire ) then
            fire:Remove()
        end
    end )
end
end

function ENT:SpawnFireParticles()
if not self.ImpactPos then return end

local basePos = self.ImpactPos

local fireEffects = {
    "burning_gib_01",
    "env_fire_medium",
    "env_fire_small"
}

for i = 1, 20 do
    local offsetX = math.Rand(-140, 140)
    local offsetY = math.Rand(-140, 140)
    local firePos = basePos + Vector(offsetX, offsetY, 5)
    local effectName = fireEffects[math.random(#fireEffects)]

    local particle = ents.Create("info_particle_system")
    if IsValid(particle) then
        particle:SetPos(firePos)
        particle:SetKeyValue("effect_name", effectName)
        particle:Spawn()
        particle:Activate()
        particle:Fire("Start", "", 0)
        timer.Simple(7, function()
            if IsValid(particle) then
                particle:Remove()
            end
        end)
    end
end

for i = 1, 12 do
    local offsetX = math.Rand(-100, 100)
    local offsetY = math.Rand(-100, 100)
    local smokePos = basePos + Vector(offsetX, offsetY, 20)

    local particle = ents.Create("info_particle_system")
    if IsValid(particle) then
        particle:SetPos(smokePos)
        particle:SetKeyValue("effect_name", "smoke_burning_engine_01")
        particle:Spawn()
        particle:Activate()
        particle:Fire("Start", "", 0)
        timer.Simple(7, function()
            if IsValid(particle) then
                particle:Remove()
            end
        end)
    end
end

for i = 1, 6 do
    local offsetX = math.Rand(-80, 80)
    local offsetY = math.Rand(-80, 80)
    local emberPos = basePos + Vector(offsetX, offsetY, 10)

    local particle = ents.Create("info_particle_system")
    if IsValid(particle) then
        particle:SetPos(emberPos)
        particle:SetKeyValue("effect_name", "fire_medium_01")
        particle:Spawn()
        particle:Activate()
        particle:Fire("Start", "", 0)
        timer.Simple(7, function()
            if IsValid(particle) then
                particle:Remove()
            end
        end)
    end
end
end

function ENT:StartFireDamage()
if self.FireDamageStarted then return end
self.FireDamageStarted = true

self:SpawnFireParticles()

local firePos = self.ImpactPos
local fireRadius = 200
local damagePerTick = 12
local tickInterval = 0.25
local fireOwner = self.Owner

local timerName = "IncGrenadeFire_" .. self:EntIndex()
timer.Create(timerName, tickInterval, 28, function()
    if not firePos then return end
    if not MutinyComp or not MutinyComp.MatchActive then return end

    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply) and ply:Alive() and MutinyComp.IsInTeam and MutinyComp.IsInTeam(ply) then
            local team = MutinyComp.GetPlayerTeam(ply)
            if team == "attackers" or team == "defenders" then
                local dist = ply:GetPos():Distance(firePos)
                if dist <= fireRadius then
                    local damageMult = 1 - (dist / fireRadius) * 0.5
                    local dmg = DamageInfo()
                    dmg:SetDamage(damagePerTick * damageMult)
                    dmg:SetDamageType(DMG_BURN)
                    dmg:SetAttacker(IsValid(fireOwner) and fireOwner or game.GetWorld())
                    dmg:SetInflictor(game.GetWorld())
                    dmg:SetDamagePosition(firePos)
                    ply:TakeDamageInfo(dmg)
                    if not ply:IsOnFire() then
                        ply:Ignite(1.5)
                    end
                end
            end
        end
    end
end)

timer.Simple(7.5, function()
    timer.Remove(timerName)
end)
end

function ENT:Think()
if self.IgniteStage == 1 and self.IgniteStageTimer <= CurTime() then
if SERVER and self.ImpactPos then
for i = 1, 15 do
local firePos = self:FindFirePosition( self.ImpactPos, math.Rand( -88, 88 ), math.Rand( -88, 88 ) )
self:SpawnFireAtPosition( firePos, 64, 25 )
end
end
self.IgniteStage = 2
self.IgniteStageTimer = CurTime() + 0.1
end
if self.IgniteStage == 2 and self.IgniteStageTimer <= CurTime() then
if SERVER and self.ImpactPos then
for i = 1, 20 do
local firePos = self:FindFirePosition( self.ImpactPos, math.Rand( -131, 131 ), math.Rand( -131, 131 ) )
self:SpawnFireAtPosition( firePos, 64, 25 )
end
end
self.IgniteStage = 3
self.IgniteStageTimer = CurTime() + 0.1
end
if self.IgniteStage == 3 and self.IgniteStageTimer <= CurTime() then
if SERVER and self.ImpactPos then
for i = 1, 25 do
local firePos = self:FindFirePosition( self.ImpactPos, math.Rand( -175, 175 ), math.Rand( -175, 175 ) )
self:SpawnFireAtPosition( firePos, 64, 25, 2 )
end
end
self.IgniteStage = 4
self.IgniteStageTimer = CurTime() + 0.1
end
if SERVER and self.IgniteEnd == 1 and self.IgniteEndTimer <= CurTime() then
self.Entity:Remove()
end
end

function ENT:PhysicsCollide( data )
if SERVER and self.ActiveTimer > CurTime() || data.Speed >= 100 then
self.Entity:EmitSound( "CSGO_IncGrenade.Bounce" )
end
if self.ActiveTimer <= CurTime() || data.Speed < 100 then
if SERVER then
self.ImpactPos = self:GetPos()
self.ImpactNormal = data.HitNormal
for i = 1, 10 do
local firePos = self:FindFirePosition( self.ImpactPos, math.Rand( -64, 64 ), math.Rand( -64, 64 ) )
self:SpawnFireAtPosition( firePos, 64, 25 )
end
self:StartFireDamage()
self.Entity:SetMoveType( MOVETYPE_NONE )
self.Entity:SetSolid( SOLID_NONE )
self.Entity:PhysicsInit( SOLID_NONE )
self.Entity:SetCollisionGroup( COLLISION_GROUP_NONE )
self.Entity:SetRenderMode( RENDERMODE_TRANSALPHA )
self.Entity:SetColor( Color( 255, 255, 255, 0 ) )
self.Entity:DrawShadow( false )
self.Entity:EmitSound( "CSGO_Inferno.Start_IncGrenade" )
self.Entity:EmitSound( "CSGO_Inferno.Loop" )
end
self.IgniteEnd = 1
self.IgniteEndTimer = CurTime() + 7
self.IgniteStage = 1
self.IgniteStageTimer = CurTime() + 0.1
end
end

function ENT:OnRemove()
if SERVER then
self.Entity:StopSound( "CSGO_Inferno.Loop" )
self.Entity:EmitSound( "CSGO_Inferno.FadeOut" )
end
end

