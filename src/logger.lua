local Logger = {}
local prefix = "[Immersive Crosshair] "

function Logger.new()
    local seen = {}

    local function warn(message)
        if seen[message] then return end
        seen[message] = true
        print(prefix .. message)
    end

    return { warn = warn }
end

return Logger
