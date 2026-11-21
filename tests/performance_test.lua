local file = assert(io.open("scripts/performance.lua", "r"))
local source = file:read("*a")
file:close()
local originalPrint, originalCollect = print, collectgarbage
local lines, requests = {}, {}
print = function(line) lines[#lines + 1] = line end
collectgarbage = function(action)
    requests[#requests + 1] = action
    return 1234
end
local perf = assert(loadstring(source .. "\nreturn Perf"))()
for _ = 1, 100 do perf.frame(1 / 60, "active", false) end
assert(#lines == 0, "No reports without an attached HUD")
for _ = 1, 1801 do perf.frame(1 / 60, "active", true) end
assert(#lines == 4 and lines[1]:find("mode=active", 1, true), "Report the active frame window")
assert(lines[1]:find("shared_lua_kib=1234.0", 1, true), "Report the shared Lua heap")
local start = perf.start()
perf.stop("refresh", start)
for _ = 1, 600 do perf.frame(1 / 60, "disabled", true) end
perf.frame(1 / 60, "active", true)
assert(#lines == 8 and lines[5]:find("mode=disabled", 1, true), "Report the disabled comparison window")
for _, action in ipairs(requests) do assert(action == "count", "Diagnostics must not force garbage collection") end
print, collectgarbage = originalPrint, originalCollect
print("Performance diagnostic checks passed")
