-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/cosmetics/cl_stattrak.lua
matproxy.Add({
    name = "StatTrakDigit",

    init = function(self, mat, values)
        self.Digit = values.displaydigit
        self.Number = values.resultvar
    end,

    bind = function(self, mat, ent)
        if not IsValid(ent) then return end
        mat:SetInt(self.Number, 0)

        local killcount = currentStatTrakKey and playerStatTrakData[currentStatTrakKey] or 0
        local digitValue = tonumber(string.Replace(string.format("%6d", killcount)[6 - self.Digit], " ", "10"))
        mat:SetInt(self.Number, digitValue)
    end
})
