local sf = require("sfintent")

local function main()
    local sf_path = arg[1]
    if not sf_path then
        print("Usage: lua example.lua <path_to_soundfont.sf2>")
        return
    end

    print("Initializing FluidSynth...")
    -- The <close> annotation ensures synth:close() (via __close) is called 
    -- automatically when 'synth' goes out of scope.
    local synth <close> = sf.init()

    print("Loading SoundFont: " .. sf_path)
    local sfid, err = synth:load(sf_path)
    if not sfid then
        print("Error: " .. tostring(err))
        return
    end

    -- Add some lush reverb and subtle chorus (delay modulation)
    -- Reverb: roomsize=0.8, damping=0.2, width=0.5, level=0.9
    synth:set_reverb(0.8, 1, 1, 1)
    
    -- Chorus: nr=3, level=2.0, speed=0.3, depth=8.0, type=0 (sine)
    synth:set_chorus(10, 9.0, 0.9, 8.0, 2)

    local scale = {60, 62, 64, 65, 67, 69, 71, 72}
    print("Playing C Major scale...")

    for _, note in ipairs(scale) do
        synth:note_on(0, note, 100)
        os.execute("sleep 0.25") -- macOS /bin/sleep supports floats
        synth:note_off(0, note)
    end

    print("Demo finished. Synthesizer resources released.")
end

main()