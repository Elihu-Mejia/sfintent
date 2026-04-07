-- Randomized FX Track Template Generator
local name = arg[1]
if not name then
    print("Usage: lua generate_random_fx_track.lua <track_name>")
    return
end

math.randomseed(os.time())

local scales = {"major", "natural_minor", "pentatonic", "blues", "dorian", "chromatic"}
local selected_scale = scales[math.random(#scales)]
local root_note = math.random(36, 52)
local tempo = math.random(90, 140)

local function random_lfo_type()
    local types = {"sine", "tri", "saw", "square"}
    return types[math.random(#types)]
end

-- Generate a 16-step melody pattern with occasional rests
local melody = {}
for i = 1, 16 do
    table.insert(melody, math.random() > 0.25 and math.random(1, 10) or 0)
end
local melody_str = table.concat(melody, ", ")

local track_dir = "tracks"
local path = track_dir .. "/" .. name .. ".lua"
os.execute("mkdir -p " .. track_dir)

local file = io.open(path, "w")
local template = [[
-- Track: %s (Random FX Generator)
-- Scale: %s | Root: %d | Tempo: %d | LFOs: Cutoff=%s, Res=%s, Pan=%s

return function(synth, sched)
    sched.tempo = %d
    sched.swing = 0 -- Swing disabled

    -- Setup initial effects values
    sched:set_effect(0, "reverb", math.random(40, 90))
    sched:set_effect(0, "chorus", math.random(20, 70))
    sched:set_adsr(0, math.random(0, 10), math.random(20, 50), math.random(30, 90))

    local pattern = {%s}
    local lfo_types = {cutoff = "%s", resonance = "%s", pan = "%s"}
    local step = 1

    while true do
        -- Use LFOs to automate filter and pan for a dynamic sound
        sched:set_effect(0, "cutoff", math.floor(sched:get_lfo_value(lfo_types.cutoff, 8, 40, 115)))
        sched:set_effect(0, "resonance", math.floor(sched:get_lfo_value(lfo_types.resonance, 4, 20, 80)))
        sched:set_effect(0, "pan", math.floor(sched:get_lfo_value(lfo_types.pan, 2, 10, 117)))

        local degree = pattern[step]
        if degree > 0 then
            local note = sched:get_note(%d, "%s", degree)
            synth:note_on(0, note, math.random(80, 110))
            coroutine.yield(sched:note_duration(0.25)) -- No swing applied
            synth:note_off(0, note)
        else
            coroutine.yield(sched:note_duration(0.25))
        end
        step = (step %% #pattern) + 1
    end
end]]

local c_lfo, r_lfo, p_lfo = random_lfo_type(), random_lfo_type(), random_lfo_type()
file:write(string.format(template, 
    name, selected_scale, root_note, tempo, c_lfo, r_lfo, p_lfo,
    tempo,
    melody_str,
    c_lfo, r_lfo, p_lfo,
    root_note, selected_scale
))
file:close()
print(">> Created randomized FX track: " .. path)