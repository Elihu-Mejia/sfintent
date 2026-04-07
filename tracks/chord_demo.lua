-- Example track using the new chord helper
return function(synth, sched)
    local progression = {
        {root = 50, type = "major"}, -- C Major
        {root = 67, type = "minor"},  -- G7
        {root = 62, type = "major"}, -- F Major
        {root = 70, type = "major"}  -- C Major
    }
    
    while true do
        for _, chord in ipairs(progression) do
            local notes = sched:get_chord(chord.root, chord.type)
            
            -- Play the chord
            for _, note in ipairs(notes) do synth:note_on(0, note, 80) end
            coroutine.yield(sched:note_duration(2)) -- 2 beats
            
            -- Stop the chord
            for _, note in ipairs(notes) do synth:note_off(0, note) end
            coroutine.yield(sched:note_duration(0.2)) -- 0.2 beats gap
        end
    end
end