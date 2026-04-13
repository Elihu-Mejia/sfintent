-- Example track demonstrating the arpeggiator helper
return function(synth, sched)
    local step = 1
    local chords = {
        {root = 62, type = "maj7"}, -- Cmaj7
        {root = 62, type = "min7"}, -- Dmin7
        {root = 67, type = "dom7"}, -- G7
        {root = 60, type = "major"}  -- C
    }
    
    while true do
        local chord = chords[math.floor((step - 1) / 16) % #chords + 1]
        
        -- Get note from arpeggiator spanning 2 octaves in 'updown' pattern
        local note = sched:get_arp_note(chord.root, chord.type, step, "random", 2)
        
        synth:note_on(0, note, 90)
        coroutine.yield(sched:note_duration(0.125, step)) -- Fast 32nd notes
        synth:note_off(0, note)
        
        step = step + 1
    end
end