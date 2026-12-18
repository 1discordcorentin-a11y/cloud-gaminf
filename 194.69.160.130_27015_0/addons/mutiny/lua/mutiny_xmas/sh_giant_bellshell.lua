-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_giant_bellshell.lua
local G = MutinyXmas.Giant
local up = Vector(0,0,1)
local shell = {
    Type = "anim", Base = "base_anim", PrintName = "Clockwork parcel", Spawnable = false,
    PhysgunDisabled = true, DoNotDuplicate = true, RenderGroup = RENDERGROUP_BOTH
}

function shell:SetupDataTables()
    self:NetworkVar("Float",0,"FuseEnd")
    self:NetworkVar("Float",1,"ReturnAt")
    self:NetworkVar("Vector",0,"LaunchPoint")
    self:NetworkVar("Vector",1,"ReturnPoint")
end

if SERVER then
    function shell:Initialize()
        self:SetModel(G.MinionRoles[4].model)
        self:SetModelScale(1.5,0)
        self:SetMoveType(MOVETYPE_NONE)
        self:SetSolid(SOLID_BBOX)
        self:SetCollisionBounds(Vector(-17,-17,-10),Vector(17,17,31))
        self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
        self:SetUseType(SIMPLE_USE)
        self:SetLaunchPoint(self:GetPos())
        self:SetFuseEnd(CurTime()+G.BellRound.fuse)
        self:EmitSound("physics/metal/metal_box_impact_soft1.wav",79,87)
        self.Beats = 0
    end

    function shell:ReturnToSender(ply)
        if self:GetReturnAt() > 0 or CurTime() >= self:GetFuseEnd() or not G.active or G.phase ~= "fight" then return end
        if not IsValid(self.Gunner) or not IsValid(ply) or not ply:IsPlayer() or not G.CanStrike(ply) then return end
        self:SetReturnPoint(self.Gunner:GetPos() + up * 19)
        self:SetReturnAt(CurTime())
        self:SetNotSolid(true)
        self:EmitSound("ambient/levels/canals/windchime4.wav",83,148)
    end

    function shell:OnTakeDamage(dmg)
        if dmg:GetDamage() > 0 then self:ReturnToSender(dmg:GetAttacker()) end
    end

    function shell:Use(ply)
        if not IsValid(ply) or not ply:IsPlayer() then return end
        local eye = ply:EyePos()
        if eye:DistToSqr(self:GetPos()) <= 110^2 then
            local tr = util.TraceLine({start = eye, endpos = self:GetPos(), mask = MASK_SHOT, filter = {self,ply}})
            if not tr.Hit and not tr.StartSolid then self:ReturnToSender(ply) end
        end
    end

    function shell:Burst(returned)
        local cfg, pos = G.BellRound, self:GetPos()
        self:SetNotSolid(true)
        if returned then
            G.ShatterPack(self.Boss,pos,cfg.recoilRadius,cfg.stagger)
        else
            for _, ply in ipairs(player.GetHumans()) do
                local delta = ply:GetPos() - self:GetLaunchPoint()
                if delta.z > -58 and delta.z < 78 and delta.x^2 + delta.y^2 <= cfg.radius^2
                    and G.Targetable(ply) and G.CombatSight(pos + up*8, ply:WorldSpaceCenter()) then
                    G.Hurt(ply,cfg.damage,DMG_CLUB,pos,178,90,0,self.Gunner)
                end
            end
        end
        self:EmitSound(returned and "physics/glass/glass_largesheet_break2.wav" or "physics/metal/metal_box_break2.wav",86,returned and 108 or 75)
        G.SendPos(G.FX.Burst,pos,returned and cfg.recoilRadius or cfg.radius)
        self:Remove()
    end

    function shell:Think()
        local now = CurTime()
        if not G.active or G.phase ~= "fight" or G.ent ~= self.Boss or not IsValid(self.Gunner) then self:Remove() return end
        local release = self:GetReturnAt()
        if release > 0 then
            local u = math.Clamp((now-release)/G.BellRound.flight,0,1)
            local pos = G.MinionLob(self:GetLaunchPoint(),self:GetReturnPoint(),u)
            local tr = util.TraceLine({start=self:GetPos(),endpos=pos,mask=MASK_SOLID,filter=G.BlocksTrack})
            if tr.Hit or tr.StartSolid then
                self:SetPos(tr.StartSolid and self:GetPos() or tr.HitPos + tr.HitNormal*4)
                self:Burst(true)
                return
            end
            self:SetPos(pos)
            if u >= 1 then self:Burst(true) return end
        else
            local left = self:GetFuseEnd()-now
            if left <= 0 then self:Burst(false) return end
            local beat = left < .4 and 3 or left < 1 and 2 or left < 1.85 and 1 or 0
            if beat > self.Beats then
                self.Beats=beat
                self:EmitSound("physics/metal/metal_canister_impact_soft2.wav",73,74+beat*19,.78)
            end
        end
        self:NextThink(now + (release > 0 and .05 or .13))
        return true
    end
else
    function shell:Initialize()
        self:SetRenderBounds(Vector(-195,-195,-35),Vector(195,195,145))
    end

    function shell:Draw()
        local now, release = CurTime(), self:GetReturnAt()
        local left = math.Clamp((self:GetFuseEnd()-now)/G.BellRound.fuse,0,1)
        local r,g,b = render.GetColorModulation()
        if release > 0 then
            self:SetRenderAngles(Angle((now-release)*370,(now-release)*440,0))
            render.SetColorModulation(.8,.92,1)
        else
            self:SetRenderAngles(Angle(0,0,math.sin(left*35)*5*(1-left)))
            render.SetColorModulation(1,1,1)
        end
        self:DrawModel()
        self:SetRenderAngles(nil)
        render.SetColorModulation(r,g,b)
    end

    local rope = Material("cable/rope")
    local cord = Color(214, 188, 148, 255)

    local function emitter(self, key, pos)
        local em = self[key]
        if not em then
            em = ParticleEmitter(pos)
            if not em then return end
            self[key] = em
        end
        em:SetPos(pos)
        return em
    end

    function shell:OnRemove()
        for _, key in ipairs({"TrailEmitter", "FuseEmitter"}) do
            if self[key] then self[key]:Finish() self[key] = nil end
        end
    end

    local function sparks(self, tip)
        local em = emitter(self, "FuseEmitter", tip)
        if not em then return end
        for _ = 1, 2 do
            local p = em:Add("effects/spark", tip)
            if p then
                p:SetVelocity(up * math.Rand(10, 50) + VectorRand() * 26)
                p:SetDieTime(math.Rand(0.18, 0.42))
                p:SetStartAlpha(255)
                p:SetEndAlpha(0)
                p:SetStartSize(math.Rand(1, 2.2))
                p:SetEndSize(0)
                p:SetStartLength(math.Rand(3, 8))
                p:SetEndLength(0)
                p:SetColor(255, 196, 92)
                p:SetGravity(Vector(0, 0, -260))
            end
        end
    end

    function shell:DrawFuse(left, now)
        local _, hi = self:GetModelBounds()
        local top = self:GetPos() + up * ((hi and hi.z or 20) * self:GetModelScale() - 3)
        local lean = self:GetRight()
        local length = 16 * left + 1.5
        local tip = top
        render.SetMaterial(rope)
        render.StartBeam(5)
        for n = 0, 4 do
            local k = n / 4
            tip = top + up * (length * k) + lean * (math.sin(k * 2.6 + now * 5) * 4 * k)
            render.AddBeam(tip, 1.8, k * 1.4, cord)
        end
        render.EndBeam()
        if now >= (self.NextSpark or 0) then
            self.NextSpark = now + 0.035
            sparks(self, tip)
        end
    end

    local function trail(self, pos)
        local em = emitter(self, "TrailEmitter", pos)
        if not em then return end
        for _ = 1, 2 do
            local p = em:Add("particle/snow", pos + VectorRand() * 5)
            if p then
                p:SetVelocity(VectorRand() * 20)
                p:SetDieTime(math.Rand(0.4, 0.8))
                p:SetStartAlpha(230)
                p:SetEndAlpha(0)
                p:SetStartSize(2.8)
                p:SetEndSize(0.4)
                p:SetColor(246, 251, 255)
                p:SetGravity(Vector(0, 0, -200))
            end
        end
    end

    function shell:DrawTranslucent()
        local pos, now, release = self:GetPos(), CurTime(), self:GetReturnAt()
        if pos:DistToSqr(EyePos()) > 2600^2 then return end
        if release > 0 then
            if now >= (self.NextTrail or 0) then
                self.NextTrail = now + 0.03
                trail(self, pos)
            end
            return
        end
        local t = 1 - math.Clamp((self:GetFuseEnd()-now)/G.BellRound.fuse,0,1)
        if t < 1 and pos:DistToSqr(EyePos()) < 2400^2 then self:DrawFuse(1 - t, now) end
        if not G.FrostMark then return end
        G.FrostMark(self, "a", self:GetLaunchPoint()-up*10, G.BellRound.radius, t, math.min(1, t * 8))
    end
end

scripted_ents.Register(shell,"mutiny_xmas_bell_shell")

