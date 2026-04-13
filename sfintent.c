#include <fluidsynth.h>
#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>
#include <stdlib.h>

#define SF_METATABLE "FluidSynth.Instance"

typedef struct {
    fluid_settings_t* settings;
    fluid_synth_t* synth;
    fluid_audio_driver_t* adriver;
} sf_instance_t;

static int l_sf_cleanup(lua_State *L) {
    sf_instance_t* inst = (sf_instance_t*)luaL_checkudata(L, 1, SF_METATABLE);
    if (inst->adriver) {
        delete_fluid_audio_driver(inst->adriver);
        inst->adriver = NULL;
    }
    if (inst->synth) {
        delete_fluid_synth(inst->synth);
        inst->synth = NULL;
    }
    if (inst->settings) {
        delete_fluid_settings(inst->settings);
        inst->settings = NULL;
    }
    return 0;
}

static int l_sf_init(lua_State *L) {
    // Use lua_newuserdatauv for Lua 5.4/5.5 compatibility (0 user values)
    sf_instance_t* inst = (sf_instance_t*)lua_newuserdatauv(L, sizeof(sf_instance_t), 0);
    inst->settings = NULL;
    inst->synth = NULL;
    inst->adriver = NULL;

    luaL_getmetatable(L, SF_METATABLE);
    lua_setmetatable(L, -2);

    inst->settings = new_fluid_settings();
    if (!inst->settings) return luaL_error(L, "Failed to create FluidSynth settings");

#ifdef __APPLE__
    fluid_settings_setstr(inst->settings, "audio.driver", "coreaudio");
#endif

    inst->synth = new_fluid_synth(inst->settings);
    if (!inst->synth) return luaL_error(L, "Failed to create FluidSynth synthesizer");

    inst->adriver = new_fluid_audio_driver(inst->settings, inst->synth);

    if (!inst->adriver) {
        return luaL_error(L, "Failed to initialize FluidSynth audio driver");
    }

    return 1;
}

static int l_sf_load_soundfont(lua_State *L) {
    sf_instance_t* inst = (sf_instance_t*)luaL_checkudata(L, 1, SF_METATABLE);
    const char* sf2_path = luaL_checkstring(L, 2);
    
    int sfid = fluid_synth_sfload(inst->synth, sf2_path, 1);
    if (sfid == -1) {
        lua_pushnil(L);
        lua_pushstring(L, "Could not load SoundFont");
        return 2;
    }
    
    lua_pushinteger(L, sfid);
    return 1;
}

static int l_sf_note_on(lua_State *L) {
    sf_instance_t* inst = (sf_instance_t*)luaL_checkudata(L, 1, SF_METATABLE);
    int channel = (int)luaL_checkinteger(L, 2);
    int key = (int)luaL_checkinteger(L, 3);
    int velocity = (int)luaL_checkinteger(L, 4);
    
    fluid_synth_noteon(inst->synth, channel, key, velocity);
    return 0;
}

static int l_sf_note_off(lua_State *L) {
    sf_instance_t* inst = (sf_instance_t*)luaL_checkudata(L, 1, SF_METATABLE);
    int channel = (int)luaL_checkinteger(L, 2);
    int key = (int)luaL_checkinteger(L, 3);
    
    fluid_synth_noteoff(inst->synth, channel, key);
    return 0;
}

static int l_sf_all_notes_off(lua_State *L) {
    sf_instance_t* inst = (sf_instance_t*)luaL_checkudata(L, 1, SF_METATABLE);
    int channel = (int)luaL_optinteger(L, 2, -1); // Default to -1 (all channels)
    
    fluid_synth_all_notes_off(inst->synth, channel);
    return 0;
}

static int l_sf_set_reverb(lua_State *L) {
    sf_instance_t* inst = (sf_instance_t*)luaL_checkudata(L, 1, SF_METATABLE);
    double roomsize = luaL_checknumber(L, 2); // 0.0-1.0
    double damping = luaL_checknumber(L, 3);  // 0.0-1.0
    double width = luaL_checknumber(L, 4);    // 0.0-100.0
    double level = luaL_checknumber(L, 5);    // 0.0-1.0
    
    fluid_synth_set_reverb(inst->synth, roomsize, damping, width, level);
    return 0;
}

static int l_sf_set_chorus(lua_State *L) {
    sf_instance_t* inst = (sf_instance_t*)luaL_checkudata(L, 1, SF_METATABLE);
    int nr = (int)luaL_checkinteger(L, 2);      // Number of voices 0-99
    double level = luaL_checknumber(L, 3);      // 0.0-10.0
    double speed = luaL_checknumber(L, 4);      // 0.1-10.0 (Hz)
    double depth = luaL_checknumber(L, 5);      // 0.0-256.0 (ms)
    int type = (int)luaL_checkinteger(L, 6);    // 0=Sine, 1=Triangle
    
    fluid_synth_set_chorus(inst->synth, nr, level, speed, depth, type);
    return 0;
}

static int l_sf_control_change(lua_State *L) {
    sf_instance_t* inst = (sf_instance_t*)luaL_checkudata(L, 1, SF_METATABLE);
    int channel = (int)luaL_checkinteger(L, 2);
    int control = (int)luaL_checkinteger(L, 3);
    int value = (int)luaL_checkinteger(L, 4);
    
    fluid_synth_cc(inst->synth, channel, control, value);
    return 0;
}

static int l_sf_program_change(lua_State *L) {
    sf_instance_t* inst = (sf_instance_t*)luaL_checkudata(L, 1, SF_METATABLE);
    int channel = (int)luaL_checkinteger(L, 2);
    int program = (int)luaL_checkinteger(L, 3);
    
    fluid_synth_program_change(inst->synth, channel, program);
    return 0;
}

static const struct luaL_Reg sf_methods[] = {
    {"load", l_sf_load_soundfont},
    {"note_on", l_sf_note_on},
    {"note_off", l_sf_note_off},
    {"all_notes_off", l_sf_all_notes_off},
    {"set_reverb", l_sf_set_reverb},
    {"set_chorus", l_sf_set_chorus},
    {"program_change", l_sf_program_change},
    {"control_change", l_sf_control_change},
    {"close", l_sf_cleanup},
    {"__close", l_sf_cleanup}, // Support for <close> variables in Lua 5.4+
    {"__gc", l_sf_cleanup},
    {NULL, NULL}
};

static const struct luaL_Reg sf_functions[] = {
    {"init", l_sf_init},
    {NULL, NULL}
};

int luaopen_sfintent(lua_State *L) {
    // Create metatable for the userdata
    luaL_newmetatable(L, SF_METATABLE);
    lua_pushvalue(L, -1);
    lua_setfield(L, -2, "__index");
    luaL_setfuncs(L, sf_methods, 0);
    lua_pop(L, 1);

    // Create the module table
    luaL_newlib(L, sf_functions);
    return 1;
}
