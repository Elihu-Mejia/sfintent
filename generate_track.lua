-- Track template generator for the sfintent sequencer
local name = arg[1]
if not name then
    print("Usage: lua generate_track.lua <track_name>")
    print("Example: lua generate_track.lua bassline")
    return
end

local track_dir = "tracks"
local path = track_dir .. "/" .. name .. ".lua"

-- Ensure directory exists
os.execute("mkdir -p " .. track_dir)

local file = io.open(path, "r")
if file then
    file:close()
    print("!! Error: Track '" .. name .. "' already exists at " .. path)
    os.exit(1)
end

file = io.open(path, "w")
local template = [[
-- Track: %s
-- Documentation:
--   sched:get_note(root, scale_name, index) -> MIDI note
--   sched:get_chord(root, chord_type) -> {midi_notes...}
--   sched:get_arp_note(root, chord_type, index, pattern, octaves) -> MIDI note
--   sched:note_duration(beats, index) -> seconds (with swing)
--   sched:set_effect(channel, effect_name_or_cc, value_0_127)
--   sched:set_adsr(channel, attack, decay, release)

return function(synth, sched)
    local step = 1
    while true do
        local note = sched:get_note(48, "pentatonic", step)
        synth:note_on(0, note, 90)
        coroutine.yield(sched:note_duration(0.25, step)) -- 16th note
        synth:note_off(0, note)
        step = (step %% 16) + 1
    end
end]]

file:write(string.format(template, name))
file:close()
print(">> Successfully generated track: " .. path)