local Weapon = {}

local types = {
    Wea_Handgun = "pistol", Wea_Revolver = "revolver", Wea_SubmachineGun = "smg",
    Wea_AssaultRifle = "assaultRifle", Wea_Rifle = "assaultRifle", Wea_Shotgun = "shotgun",
    Wea_ShotgunDual = "shotgun", Wea_LightMachineGun = "lmg", Wea_PrecisionRifle = "precisionRifle",
    Wea_SniperRifle = "sniperRifle", Wea_Knife = "throwing", Wea_Axe = "throwing",
    Wea_Melee = "melee", Wea_Fists = "fists", Wea_Hammer = "melee", Wea_Katana = "melee",
    Wea_Chainsword = "melee", Wea_LongBlade = "melee", Wea_Machete = "melee", Wea_ShortBlade = "melee",
    Wea_Sword = "melee", Wea_OneHandedClub = "melee", Wea_TwoHandedClub = "melee",
    Cyb_StrongArms = "gorillaArms", Cyb_MantisBlades = "mantisBlades", Cyb_NanoWires = "monowire", Cyb_Launcher = "launcher",
}
local evolutions = { Power = "power", Tech = "tech", Smart = "smart" }

function Weapon.classify(itemType, evolution)
    local kind = types[itemType] or "unknown"
    if evolution == "Throwable" then kind = "throwing" end
    return kind, evolutions[evolution]
end

function Weapon.describe(weapon, id)
    local typeOk, itemType = pcall(function() return weapon:GetWeaponRecord():ItemType():Type().value end)
    local evolutionOk, evolution = pcall(function() return weapon:GetWeaponRecord():Evolution():Type().value end)
    if not typeOk then itemType = nil end
    if not evolutionOk then evolution = nil end
    local kind, category = Weapon.classify(itemType, evolution)
    local nameOk, name = pcall(function() return weapon:GetItemData():GetNameAsString() end)
    return {
        id = id, name = nameOk and name or nil, itemType = itemType, weaponType = kind, evolution = category,
        metadataReady = itemType ~= nil and (evolution ~= nil or kind == "fists" or kind == "gorillaArms"
            or kind == "mantisBlades" or kind == "monowire" or kind == "launcher"),
    }
end

return Weapon
