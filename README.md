# sfintent: Live MIDI Sequencer

`sfintent` is a real-time, live-coding MIDI sequencer environment built with Lua and FluidSynth. It allows you to compose music dynamically by writing Lua scripts that are hot-reloaded as you save them.

## Features

*   **Real-time Synthesis**: High-quality audio generation using FluidSynth and SoundFont files.
*   **Live Reloading**: Automatically detects changes in the `tracks/` directory and reloads scripts without stopping the sequencer.
*   **Musical Logic**: Built-in support for musical scales, chords, and complex arpeggios.
*   **Modulation & FX**: Integrated LFOs for automating MIDI CC parameters (cutoff, resonance, pan) and ADSR envelope control.
*   **Rhythmic Variety**: Global tempo control and adjustable swing/shuffle timing.
*   **Track Generators**: Quick-start templates and randomized algorithmic composition tools.

## Prerequisites

*   **Lua 5.4 or 5.5** (including development headers).
*   **FluidSynth**: A software synthesizer based on the SoundFont 2 specifications.
*   **C Compiler** (e.g., `gcc` or `clang`).
*   **Audio Driver**: Works with PulseAudio/ALSA (Linux) or CoreAudio (macOS).

## Installation

1.  **Install dependencies (Ubuntu)**:

```bash
    sudo apt update
    sudo apt install build-essential libfluidsynth-dev liblua5.4-dev pkg-config
```

1.  **Compile the C module**:
    ```bash
    gcc -O2 -shared -undefined dynamic_lookup -o sfintent.so sfintent.c -lfluidsynth
    ```
2.  **Obtain a SoundFont**: Download a `.sf2` file (e.g., `GeneralUser GS`).

## Usage

### Running the Sequencer
Start the sequencer by pointing it to your SoundFont file:
```bash
lua sequencer.lua path/to/your/soundfont.sf2
```

### Generating Tracks
Use the helper scripts to create new compositions in the `tracks/` folder:

*   **Standard Template**: `lua generate_track.lua my_track`
*   **Randomized Melody**: `lua generate_random_track.lua funky_riff`
*   **Randomized Effects & LFOs**: `lua generate_random_fx_track.lua space_pad`

## Track API Documentation

Each track is a Lua function that receives two arguments: `synth` (the hardware interface) and `sched` (the musical scheduler).

### `synth` Methods
| Method | Description |
| :--- | :--- |
| `note_on(chan, key, vel)` | Triggers a MIDI note. |
| `note_off(chan, key)` | Stops a MIDI note. |
| `all_notes_off(chan)` | Silences all notes on a channel (use -1 for all). |
| `program_change(chan, prog)`| Changes the instrument patch. |
| `set_reverb(sz, dmp, w, l)` | Global reverb settings. |
| `set_chorus(n, l, s, d, t)` | Global chorus settings. |

### `sched` Musical Helpers

#### Navigation & Timing
*   **`sched:note_duration(beats, index)`**: Converts beats to seconds based on BPM. If `index` is provided, it applies global `swing`.
*   **`sched.tempo`**: Get/set global BPM.
*   **`sched.swing`**: Get/set swing amount (0.0 to 1.0).

#### Note Generation
*   **`sched:get_note(root, scale, index)`**: Returns a MIDI note from a scale.
    *   *Scales*: `major`, `natural_minor`, `pentatonic`, `blues`, `dorian`, `chromatic`.
*   **`sched:get_chord(root, type)`**: Returns a table of MIDI notes.
    *   *Chords*: `major`, `minor`, `dim`, `aug`, `maj7`, `min7`, `dom7`.
*   **`sched:get_arp_note(root, type, index, pattern, octaves)`**: Generates arpeggiated notes.
    *   *Patterns*: `up`, `down`, `updown`, `random`.

#### Modulation & Effects
*   **`sched:set_effect(chan, effect, value)`**: Sets MIDI CC values (0-127).
    *   *Aliases*: `reverb`, `chorus`, `pan`, `volume`, `attack`, `decay`, `release`, `cutoff`, `resonance`.
*   **`sched:set_adsr(chan, a, d, r)`**: Convienence method for envelope control.
*   **`sched:get_lfo_value(type, beats, min, max, phase)`**: Returns a tempo-synced oscillating value.
    *   *Types*: `sine`, `tri`, `saw`, `square`.

## Example Track

```lua
return function(synth, sched)
    local step = 1
    while true do
        -- Modulation
        local cutoff = sched:get_lfo_value("sine", 4, 40, 110)
        sched:set_effect(0, "cutoff", math.floor(cutoff))

        -- Melody
        local note = sched:get_note(48, "pentatonic", (step % 8) + 1)
        
        synth:note_on(0, note, 90)
        coroutine.yield(sched:note_duration(0.25, step))
        synth:note_off(0, note)
        
        step = step + 1
    end
end
```

## Project Structure

*   `sfintent.c`: C extension wrapping FluidSynth for Lua.
*   `sequencer.lua`: The heart of the project; manages the high-precision loop and hot-reloading.
*   `generate_*.lua`: CLI tools for track scaffolding.
*   `tracks/`: Directory where your compositions live.

## Customizing Scales and Chords

You can easily expand the musical vocabulary of the sequencer by modifying the `Scheduler` table in `sequencer.lua`.

### Adding a Scale
Locate the `scales` table and add a new entry. The values are semitone offsets from the root note (0).

```lua
scales = {
    -- ... existing scales ...
    phrygian = {0, 1, 3, 5, 7, 8, 10},
}
```

### Adding a Chord
Locate the `chords` table. Like scales, these are semitone offsets.

```lua
chords = {
    -- ... existing chords ...
    sus4 = {0, 5, 7},
    m9   = {0, 3, 7, 10, 14},
}
```

Once added, these can be used immediately in any track via `sched:get_note(60, "phrygian", 1)` or `sched:get_chord(60, "sus4")`.

## License
MIT