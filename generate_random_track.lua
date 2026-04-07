-- Randomized Track Template Generator
local name = arg[1]
if not name then
    print("Usage: lua generate_random_track.lua <track_name>")
    return
end

math.randomseed(os.time())

local scales = {"major", "natural_minor", "pentatonic", "blues", "dorian", "chromatic"}
local selected_scale = scales[math.random(#scales)]
local root_note = math.random(40, 60)
local tempo = math.random(90, 150)
local swing = math.random() * 0.7

-- Generate a 16-step melody pattern with occasional rests (0)
local melody = {}
for i = 1, 16 do
    if math.random() > 0.25 then -- 75% chance of a note
        table.insert(melody, math.random(1, 10))
    else
        table.insert(melody, 0)
    end
end
local melody_str = table.concat(melody, ", ")

local track_dir = "tracks"
local path = track_dir .. "/" .. name .. ".lua"

-- Create directory if it doesn't exist
os.execute("mkdir -p " .. track_dir)

local file = io.open(path, "w")
local template = [[
-- Track: %s (Randomly Generated)
-- Scale: %s | Root: %d | Tempo: %d | Swing: %.2f

return function(synth, sched)
    -- Note: Updating sched.tempo/swing affects the whole sequencer
    sched.tempo = %d
    sched.swing = %.2f

    local pattern = {%s}
    local step = 1

    while true do
        local degree = pattern[step]
        if degree > 0 then
            local note = sched:get_note(%d, "%s", degree)
            -- Humanize velocity slightly
            local velocity = math.random(70, 110)
            synth:note_on(0, note, velocity)
            coroutine.yield(sched:note_duration(0.25, step)) -- 16th notes
            synth:note_off(0, note)
        else
            -- Rest: maintain the rhythm without playing a note
            coroutine.yield(sched:note_duration(0.25, step))
        end

        step = (step %% #pattern) + 1
    end
end]]

file:write(string.format(template, name, selected_scale, root_note, tempo, swing, tempo, swing, melody_str, root_note, selected_scale))
file:close()
print(">> Created randomized track: " .. path)