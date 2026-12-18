-- oink.industries
-- lua source: addons/mutiny/lua/entities/unified_vault_display/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Vault Total Display"
ENT.Author = "MUTINY"
ENT.Category = "Unified Vault"
ENT.Spawnable = true
ENT.AdminSpawnable = true
ENT.RenderGroup = RENDERGROUP_BOTH

function ENT:SetupDataTables()
    self:NetworkVar("String", 0, "Mode")
end

