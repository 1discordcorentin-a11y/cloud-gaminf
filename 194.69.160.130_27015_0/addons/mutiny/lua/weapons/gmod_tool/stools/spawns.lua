-- oink.industries
-- lua source: addons/mutiny/lua/weapons/gmod_tool/stools/spawns.lua
TOOL.Category = "[MUTINY] Spawns"
TOOL.Name = "Spawns Tool"

TOOL.ClientConVar["input"] = ""

if CLIENT then
    language.Add("tool.spawns.name", "Spawns Tool")
    language.Add("tool.spawns.desc", "Spawns Tool made by Nicolas.")
end

if SERVER then
    local COL_1 = Color(255,255,255)

    local function SendNotification(ply, msg)
        RDV.LIBRARY.AddText(ply, MutinyChat.Parts("Spawns",  RDV.SPAWNS.CFG.Prefix.Color, "["..RDV.SPAWNS.CFG.Prefix.Appension.."] ", COL_1, msg))
    end

    function TOOL:LeftClick(t)
        CAMI.PlayerHasAccess(self:GetOwner(), "[RDV Spawns] - Admin", function(ACCESS)
            if !ACCESS then return end

            local I = self:GetClientInfo("input")

            RDV.SPAWNS.LIST[I] = RDV.SPAWNS.LIST[I] or {}

            local key = table.insert(RDV.SPAWNS.LIST[I], t.HitPos)

            hook.Run("RDV_SPAWNS_SpawnAdded", I, key)

            SendNotification(self:GetOwner(), RDV.SPAWNS.GetLanguage("addedSpawn", {
                {
                    Name = "{id}",
                    Replacement = key,
                },
                {
                    Name = "{team}",
                    Replacement = I,
                },
            }))

        end)

        return true
    end
else
    function TOOL:LeftClick(t)

        return true
    end
end

function TOOL.BuildCPanel(CPanel)
    CPanel:SetName("Spawns Tool")

    CPanel:Help("")

    local eType = CPanel:ComboBox("Restriction")
    local INPUT
    eType:AddChoice("Team")

    if DarkRP then
        eType:AddChoice("Category")
    end

    eType.OnSelect = function(self, ind, str, val)
        INPUT:Clear()

        if str == "Team" then
            for k, v in ipairs(team.GetAllTeams()) do
                INPUT:AddChoice(v.Name)
            end

            INPUT:AddChoice("All Teams")
        elseif str == "Category" then
            local CATS = {}

            for k, v in ipairs(RPExtraTeams) do
                if CATS[v.category] then
                    continue
                end

                INPUT:AddChoice(v.category)

                CATS[v.category] = true
            end
        end
    end

    INPUT = CPanel:ComboBox("Input", "spawns_input")
end

if CLIENT then
    TOOL.AddToMenu = false

    local BuildCPanel = TOOL.BuildCPanel

    hook.Add("AddToolMenuCategories", "MutinySpawnsToolCategory", function()
        spawnmenu.AddToolCategory("Admin", "[MUTINY] Spawns", "[MUTINY] Spawns")
    end)

    hook.Add("PopulateToolMenu", "MutinySpawnsToolMenu", function()
        if not IsValid(LocalPlayer()) or not LocalPlayer():IsSuperAdmin() then return end
        spawnmenu.AddToolMenuOption("Admin", "[MUTINY] Spawns", "spawns", "Spawns Tool", "gmod_tool spawns", "", BuildCPanel)
    end)
end

