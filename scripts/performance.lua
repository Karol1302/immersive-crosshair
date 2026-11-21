-- Included only in the explicitly requested diagnostic package.
local Perf = (function()
    local mode, seconds, frames, bins, timings

    local function reset(nextMode)
        mode, seconds, frames = nextMode, 0, 0
        bins = {}
        timings = {
            refresh = { count = 0, total = 0, max = 0 },
            color = { count = 0, total = 0, max = 0 },
            spread = { count = 0, total = 0, max = 0 },
        }
    end

    local function percentile(fraction)
        local threshold, count = math.ceil(frames * fraction), 0
        for index = 1, 101 do
            count = count + (bins[index] or 0)
            if count >= threshold then return index == 101 and "100+" or tostring(index - 1) end
        end
        return "n/a"
    end

    local function report()
        if not mode or seconds < 5 or frames == 0 then return end
        local ok, memory = pcall(collectgarbage, "count")
        local memoryText = ok and string.format("%.1f", memory) or "unavailable"
        print(string.format("[Immersive Crosshair PERF] mode=%s window_s=%.1f frames=%d fps_est=%.1f frame_p95_ms_bin=%s frame_p99_ms_bin=%s shared_lua_kib=%s",
            mode, seconds, frames, frames / seconds, percentile(0.95), percentile(0.99), memoryText))
        for _, name in ipairs({ "refresh", "color", "spread" }) do
            local value = timings[name]
            print(string.format("[Immersive Crosshair PERF] mode=%s %s calls=%d coarse_elapsed_ms=%.0f coarse_max_ms=%.0f",
                mode, name, value.count, value.total * 1000, value.max * 1000))
        end
    end

    local function frame(delta, nextMode, attached)
        if not attached then
            report()
            mode = nil
            return
        end
        if mode ~= nextMode then
            report()
            reset(nextMode)
        end
        if type(delta) ~= "number" or delta <= 0 or delta > 5 then return end
        seconds, frames = seconds + delta, frames + 1
        local bucket = math.min(101, math.floor(delta * 1000) + 1)
        bins[bucket] = (bins[bucket] or 0) + 1
        if seconds >= 30 then
            report()
            reset(nextMode)
        end
    end

    local function stop(name, start)
        if not timings then return end
        local elapsed = math.max(0, os.clock() - start)
        local value = timings[name]
        value.count = value.count + 1
        value.total = value.total + elapsed
        value.max = math.max(value.max, elapsed)
    end

    return { frame = frame, start = os.clock, stop = stop, report = report }
end)()
