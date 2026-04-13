-- Track: aaaa (Random FX Generator)
-- Scale: major | Root: 50 | Tempo: 119

return function(synth, sched)
    -- Setup initial effects values
    sched:set_effect(0, "reverb", math.random(40, 90))
    sched:set_effect(0, "chorus", math.random(20, 70))
    sched:set_adsr(0, math.random(0, 10), math.random(20, 50), math.random(30, 90))

    local pattern = {12, 14, 12, 10, 7, 5, 2, 1, 7, 8, 0, 6, 4, 0, 0, 10}
    local step = 1

    while true do
        -- Use LFOs to automate filter and pan for a dynamic sound
        sched:set_effect(0, "cutoff", math.floor(sched:get_lfo_value("sine", 8, 40, 115)))
        sched:set_effect(0, "resonance", math.floor(sched:get_lfo_value("tri", 4, 20, 80)))
        sched:set_effect(0, "pan", math.floor(sched:get_lfo_value("sine", 2, 10, 117)))

        local degree = pattern[step]
        if degree > 0 then
            local note = sched:get_note(50, "major", degree)
            synth:note_on(0, note, math.random(80, 110))
            coroutine.yield(sched:note_duration(0.25)) -- No swing applied
            synth:note_off(0, note)
        else
            coroutine.yield(sched:note_duration(0.25))
        end
        step = (step % #pattern) + 1
    end
end