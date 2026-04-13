local sf = require("sfintent")

-- High-precision scheduler
local Scheduler = { 
    tasks = {}, -- name -> {co, next_run, mtime}
    synth = nil,
    tempo = 120, -- Global tempo in BPM (beats per minute)
    running = false,
    swing = 0,   -- Swing amount (0.0 to 1.0)
    track_dir = "tracks",
    -- Add custom scales here (semitone offsets from root)
    scales = {
        major         = {0, 2, 4, 5, 7, 9, 11},
        natural_minor = {0, 2, 3, 5, 7, 8, 10},
        pentatonic    = {0, 2, 4, 7, 9},
        blues         = {0, 3, 5, 6, 7, 10},
        dorian        = {0, 2, 3, 5, 7, 9, 10},
        chromatic     = {0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11}
    },
    -- Add custom chords here (semitone offsets from root)
    chords = {
        major = {0, 4, 7},
        minor = {0, 3, 7},
        dim   = {0, 3, 6},
        aug   = {0, 4, 8},
        maj7  = {0, 4, 7, 11},
        min7  = {0, 3, 7, 10},
        dom7  = {0, 4, 7, 10}
    },
    is_not_macos = (function ()
        local p = assert(io.popen("uname"), "Can not read OS name")
        local out = p:read("*l")
        p:close()
        return out ~= "Darwin"
    end)(),
}

-- Helper to resolve a note in a scale (1-indexed)
function Scheduler:get_note(root, scale_name, index)
    local scale = self.scales[scale_name] or self.scales.major
    local octave = math.floor((index - 1) / #scale)
    local note_idx = ((index - 1) % #scale) + 1
    return root + (octave * 12) + scale[note_idx]
end

-- Helper to get notes for a chord (returns a table of MIDI notes)
function Scheduler:get_chord(root, chord_type)
    local intervals = self.chords[chord_type] or self.chords.major
    local notes = {}
    for i, interval in ipairs(intervals) do
        notes[i] = root + interval
    end
    return notes
end

-- Helper to get a note from an arpeggio
-- pattern: 'up', 'down', 'updown', 'random'
-- octaves: how many octaves to span (default 1)
function Scheduler:get_arp_note(root, chord_type, index, pattern, octaves)
    local base_notes = self:get_chord(root, chord_type)
    octaves = octaves or 1
    local notes = {}
    for o = 0, octaves - 1 do
        for _, note in ipairs(base_notes) do
            table.insert(notes, note + (o * 12))
        end
    end

    local n = #notes
    if n == 0 then return root end
    
    pattern = pattern or "up"
    local note_idx = 1

    if pattern == "up" then
        note_idx = ((index - 1) % n) + 1
    elseif pattern == "down" then
        note_idx = n - ((index - 1) % n)
    elseif pattern == "updown" then
        local cycle = (n * 2) - 2
        if cycle <= 0 then note_idx = 1
        else
            local pos = (index - 1) % cycle
            note_idx = pos < n and (pos + 1) or (cycle - pos + 1)
        end
    elseif pattern == "random" then
        note_idx = (math.floor(math.abs(math.sin(index)) * 10000) % n) + 1
    end

    return notes[note_idx]
end

-- Helper to convert beats to seconds based on current tempo and optional swing
-- index: optional step index to apply swing (odd = downbeat, even = upbeat)
function Scheduler:note_duration(beats, index)
    local base = beats * (60 / self.tempo)
    if not index or self.swing == 0 then return base end
    local offset = base * (self.swing / 3)
    return (index % 2 == 1) and (base + offset) or (base - offset)
end

-- Helper to set MIDI effects/controls
-- Effects: 'reverb' (91), 'chorus' (93), 'pan' (10), 'volume' (7)
function Scheduler:set_effect(channel, effect, value)
    local map = { 
        reverb = 91, chorus = 93, pan = 10, volume = 7,
        attack = 73, decay = 75, release = 72,
        cutoff = 74, resonance = 71
    }
    local cc = map[effect] or effect
    if self.synth and type(cc) == "number" then
        self.synth:control_change(channel, cc, value)
    end
end

-- Helper for ADSR envelope control (Values 0-127)
function Scheduler:set_adsr(channel, attack, decay, release)
    if attack then self:set_effect(channel, "attack", attack) end
    if decay then self:set_effect(channel, "decay", decay) end
    if release then self:set_effect(channel, "release", release) end
end

-- Helper to generate a value from an LFO (Low Frequency Oscillator)
-- type: 'sine', 'tri', 'saw', 'square'
-- beats: period of the LFO in beats
-- min_val, max_val: output range
-- phase: optional starting phase (0.0 to 1.0)
function Scheduler:get_lfo_value(type, beats, min_val, max_val, phase)
    local current_beat = os.clock() * (self.tempo / 60)
    local t = (current_beat / beats + (phase or 0)) % 1.0
    local raw = 0
    if type == "sine" then
        raw = (math.sin(t * 2 * math.pi) + 1) / 2
    elseif type == "tri" then
        raw = t < 0.5 and (t * 2) or (2 - (t * 2))
    elseif type == "saw" then
        raw = t
    elseif type == "square" then
        raw = t < 0.5 and 1 or 0
    end
    return min_val + (raw * (max_val - min_val))
end

-- Helper to get file modification time (Cross-platform)
function Scheduler:get_mtime(path)
    local cmd = self.is_not_macos and "stat -c %Y" or "stat -f %m"
    local p = io.popen(cmd .. " '" .. path .. "' 2>/dev/null")
    if not p then return 0 end
    local mtime = p:read("*a")
    p:close()
    return tonumber(mtime) or 0
end

function Scheduler:reload_tracks()
    local p = io.popen("ls " .. self.track_dir .. "/*.lua 2>/dev/null")
    if not p then return end
    
    for path in p:lines() do
        local name = path:match("([^/]+)%.lua$")
        local mtime = self:get_mtime(path)
        
        -- If file is new or modified, reload the coroutine
        if not self.tasks[name] or self.tasks[name].mtime < mtime then
            local chunk, err = loadfile(path)
            if chunk then
                local ok, func = pcall(chunk)
                if ok and type(func) == "function" then
                    print(">> Loaded track: " .. name)
                    self.tasks[name] = {
                    co = coroutine.create(function() func(self.synth, self) end),
                        next_run = os.clock(),
                        mtime = mtime
                    }
                else
                    print("!! Error in " .. name .. ": " .. tostring(func or "no function returned"))
                end
            else
                print("!! Syntax error in " .. name .. ": " .. err)
            end
        end
    end
    p:close()
end

function Scheduler:stop()
    self.running = false
end

function Scheduler:run()
    self.running = true
    local last_fs_check = 0
    
    while self.running do
        local now = os.clock()
        
        -- Check for file updates every 200ms
        if now - last_fs_check > 0.2 then
            self:reload_tracks()
            last_fs_check = now
        end

        for name, task in pairs(self.tasks) do
            if now >= task.next_run then
                local ok, delay = coroutine.resume(task.co)
                if not ok or coroutine.status(task.co) == "dead" then
                    if not ok then print("!! Runtime error in " .. name .. ": " .. tostring(delay)) end
                    self.tasks[name] = nil
                else
                    task.next_run = now + (delay or 0)
                end
            end
        end
    end
end

local function main()
    local sf_path = arg[1] or "default.sf2"
    local synth <close> = sf.init()
    if not synth:load(sf_path) then 
        print("Usage: lua sequencer.lua <soundfont.sf2>")
        return 
    end
    
    Scheduler.synth = synth
    os.execute("mkdir -p " .. Scheduler.track_dir)
    print("Live Sequencer active. Edit files in './tracks/' to play music.")
    print("Press Ctrl+C to stop.")

    -- Graceful shutdown on Ctrl+C or errors
    pcall(function() Scheduler:run() end)

    print("\n>> Shutting down...")
    synth:all_notes_off(-1)
end

main()