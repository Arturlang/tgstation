// OD SHUTTLES (OpenDream only): explosions across the hull of a flying shuttle (SHUTTLE-15). tg's blast collects
// turfs by coordinates on the epicentre's z-level, and a flying shuttle is a level of its own: a bomb on board hurt
// nothing outside, a bomb outside nothing on board. Near a flying shuttle each place of the blast is the turf at that
// place in the world (OpenDream locate_world(): the shuttle's hull there, else the station turf), its distance stays
// that of the place in the epicentre's frame, and the blocking walls are walked in the world
// (get_step_towards_world()). Light is not crossed (the user: no tg lighting on shuttles).
#ifdef OPENDREAM_SHUTTLES

/// While a blast near a flying shuttle is worked out: turf -> list(x, y) of its place in the epicentre's frame
GLOBAL_LIST_EMPTY(od_explosion_places)
/// TRUE while such a blast is worked out
GLOBAL_VAR_INIT(od_explosion_world, FALSE)

/// A and B are places of one world now (the same level, or a flying shuttle's level and the level under it)
/proc/od_one_world(atom/A, atom/B)
	if(A.z == B.z)
		return TRUE
	return length(GLOB.od_ship_levels) && !isnull(get_offset_world(A, B))

/// The blast's turfs (of the epicentre's level, nearest first) as the turfs at those places in the world
/proc/od_world_explosion_turfs(list/turfs, turf/epicenter, range)
	GLOB.od_explosion_places = list()
	GLOB.od_explosion_world = od_ship_near(epicenter, range)
	if(!GLOB.od_explosion_world)
		return turfs
	var/list/out = list()
	for(var/turf/T as anything in turfs)
		var/turf/W = locate_world(T.x, T.y, T.z) || T
		if(GLOB.od_explosion_places[W])
			continue // Two places on one turf of a turned frame: the nearer counts
		GLOB.od_explosion_places[W] = list(T.x, T.y)
		out += W
	return out

#endif
