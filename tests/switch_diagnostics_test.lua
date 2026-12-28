local source = assert(io.open("scripts/switch_diagnostics.lua", "r")):read("*a")
local originalPrint, originalClock = print, os.clock
local lines, now = {}, 0
print = function(line) lines[#lines + 1] = line end
os.clock = function() return now end
local trace = assert(loadstring(source .. "\nreturn SwitchTrace"))()
local config = { enabled = true, activeProfile = "custom", opacityNative = 100, opacityDot = 100,
    general = { single = "byType", dual = "dotAds", throwing = "dotAds" },
    weaponType = { smart = "vanilla", pistol = "none", unknown = "none" } }
local state = { active = true, drawn = true, ads = false, dual = false, crosshairState = 1,
    right = { name = "Smart Pistol", id = "1", itemType = "Wea_Handgun", weaponType = "pistol",
        evolution = "smart", metadataReady = true } }
trace.start()
assert(lines[1]:find("START diagnostic build", 1, true))
trace.snapshot(state, "vanilla", "weaponType.smart", "native HUD: Smart", config, false)
assert(lines[2]:find("rightSetting=vanilla", 1, true) and lines[2]:find("ads=false", 1, true))
assert(lines[2]:find("Smart Pistol/1/Wea_Handgun/pistol/smart/true |", 1, true), "Weapon metadata has the documented fields")
trace.snapshot(state, "vanilla", "weaponType.smart", "native HUD: Smart", config, true)
assert(#lines == 2, "Unchanged snapshots should not be logged every refresh")
state.right = { name = "Power Pistol", id = "2", itemType = "Wea_Handgun", weaponType = "pistol",
    evolution = "power", metadataReady = true }
now = 1
trace.snapshot(state, "none", "weaponType.pistol", "waiting for active reticle", config, true)
assert(#lines == 3 and lines[3]:find("rightSetting=none", 1, true) and lines[3]:find("waiting for active reticle", 1, true))
trace.controller("CrosshairGameController_Simple", "1", "2", nil, true)
trace.controller("CrosshairGameController_Simple", "1", "2", nil, true)
assert(#lines == 4 and lines[4]:find("controllerWeapon=1 | expected=2", 1, true))
trace.event("gameuiCrosshairContainerController", "OnWeaponSwap")
trace.event("gameuiCrosshairContainerController", "OnWeaponSwap")
trace.event("CrosshairGameController_Simple", "OnBulletSpreadChanged")
assert(#lines == 5, "Repeated events are throttled and noisy hooks ignored")
now = 1.3
trace.event("gameuiCrosshairContainerController", "OnWeaponSwap")
assert(#lines == 6 and lines[6]:find("+1.300s", 1, true))
local originalIsDefined = IsDefined
IsDefined = function(value) return value ~= nil end
local parts = { { widget = { shown = false } }, { widget = { shown = true } } }
trace.marks("after", "Simple", parts, { shown = true }, {}, function(widget) return widget.shown end)
assert(lines[7]:find("visible=1/2", 1, true), "Record actual mark visibility")
trace.marks("after", "Simple", parts, { shown = true }, {}, function(widget) return widget.shown end)
assert(#lines == 7, "Unchanged mark visibility is not logged again")
local inspected, controller = 0, {}
local function inspect(item, stage)
    assert(item == controller)
    inspected = inspected + 1
    trace.watched(stage, "Smart", { { shown = true } }, { shown = true }, false, function(widget) return widget.shown end, "deadeye")
    trace.watched(stage, "Smart", { { shown = true } }, { shown = true }, false, function(widget) return widget.shown end)
end
trace.watch(controller, inspect)
trace.poll(inspect)
trace.poll(inspect)
assert(inspected == 2, "Outro inspection is throttled")
now = now + 0.06
trace.poll(inspect)
assert(inspected == 3 and #lines == 11, "Stable watched groups are not repeatedly logged")
assert(lines[8]:find("group=deadeye", 1, true) and lines[9]:find("group=reticle", 1, true), "Log each widget group separately")
now = now + 1
trace.poll(inspect)
assert(inspected == 3, "Outro inspection expires")
IsDefined = originalIsDefined
trace.snapshot(nil, nil, nil, nil, config, false)
assert(lines[12]:find("diagnostic error=", 1, true), "Diagnostic errors do not propagate")
trace.target("Simple", { value = "Hostile" })
trace.target("Simple", { value = "Hostile" })
assert(#lines == 13 and lines[13]:find("targetState=Hostile", 1, true), "Target diagnostics are change-based")
print, os.clock = originalPrint, originalClock
print("Weapon-switch diagnostic checks passed")
