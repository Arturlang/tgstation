// OD SHUTTLES: hearing across the hull of a flying shuttle (SHUTTLE-7). OpenDream's view() and hearers() see across
// the hull in world space, but get_hearers_in_view() first asks SSspatial_grid, whose cells are per z-level: a
// shuttle's own level and the station level it flies over never met. Near a flying shuttle get_hearers_in_view() and
// get_hearers_in_range() use view() and range() alone (slower, only there).
#ifdef OPENDREAM_SHUTTLES

/// A flying shuttle's level is T's level, or a flying shuttle is over T's level near T
/proc/od_ship_near(turf/T, radius)
	if(!length(GLOB.od_ship_levels))
		return FALSE
	for(var/z in GLOB.od_ship_levels)
		var/datum/od_ship/ship = GLOB.od_ship_levels[z]
		if(!ship?.flying || !ship.grid)
			continue
		if(T.z == ship.grid.ship_z)
			return TRUE
		if(T.z == ship.grid.host_z && abs(ship.grid.x - T.x) <= radius + 32 && abs(ship.grid.y - T.y) <= radius + 32)
			return TRUE
	return FALSE

/// get_hearers_in_view() by view(): what the movables in view hold of contents_type
/proc/od_hearers_in_view(view_radius, turf/center_turf, contents_type)
	. = list()
	for(var/atom/movable/target in view(view_radius, center_turf))
		var/list/recursive_contents = target.important_recursive_contents?[contents_type]
		if(recursive_contents)
			. += recursive_contents

/// get_hearers_in_range() by range()
/proc/od_hearers_in_range(range, turf/center_turf, contents_type)
	. = list()
	for(var/atom/movable/target in range(range, center_turf))
		var/list/recursive_contents = target.important_recursive_contents?[contents_type]
		if(recursive_contents)
			. += recursive_contents

#endif
