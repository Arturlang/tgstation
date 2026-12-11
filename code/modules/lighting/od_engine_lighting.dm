// OD engine lighting (OpenDream only, PERF-11): the round's lighting mode.
// Default: tg's lighting as always, the engine gets every source too; each player picks in the menu OpenDream > Engine
// lighting. Config OD_ENGINE_LIGHTING_ONLY (read once when SSlighting starts): this round has the engine's light only:
// no lighting objects, no corners, get_lumcount from od_lumcount, every player sees the engine's light.
#ifdef OPENDREAM_ENGINE_LIGHTING
/// Engine lighting only for the round (no tg lighting objects); every player sees the engine's light
/datum/config_entry/flag/od_engine_lighting_only

/// Set once by SSlighting's Initialize, from the config; FALSE before
GLOBAL_VAR_INIT(od_light_only_state, FALSE)

/proc/od_light_only()
	return GLOB.od_light_only_state

/// Reads the round's mode (SSlighting Initialize, before any lighting object is made)
/proc/od_light_read_mode()
	GLOB.od_light_only_state = !!CONFIG_GET(flag/od_engine_lighting_only)
	// Every client draws the engine's light; the menu entry shows it fixed on
	od_light_force(GLOB.od_light_only_state)
	if(GLOB.od_light_only_state)
		log_world("OD engine lighting only this round (config OD_ENGINE_LIGHTING_ONLY)")
#endif
