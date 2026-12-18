-- oink.industries
-- lua source: addons/mutiny/lua/entities/titlestore_corenpc/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local pl
local tonumber = tonumber

hook.Add("HUDPaint", "ts_cache_localplayer2", function()
    if not pl then
        pl = LocalPlayer()
        hook.Remove("HUDPaint","ts_cache_localplayer2")
    end

end)

function ENT:Initialize()
    self.animation = TitleStore.Config.NPCAnimation

    if self.animation == "Random" then
        local randomanim = {}

        for k, v in pairs(TitleStore.Config.Animations) do
            table.insert(randomanim, k)
        end

        randomanim = table.Random(randomanim)
        self.animation = randomanim
    end
end
local iconMaterial = Material("icons/titlestore.png")
function ENT:Draw(flags)
    if not pl then return end
    if pl.titleIsPreview then return end
    self:DrawModel(flags)

    UnifiedNPCOverhead.DrawOverhead(self, TitleStore.Config.NPCText, MutinyNPCIcons.Get("npc_titles", iconMaterial))

end


