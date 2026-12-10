// OD SHUTTLES: reach across the hull of a flying shuttle (SHUTTLE-6). A flying shuttle's turfs are on its own
// z-level, so tg's Adjacent() said no to every station thing next to the hull. Now two turfs on different levels
// are tested as the station turfs under them. Border things of the shuttle's own turfs are not seen in that test.
// get_dist() and get_dir() of OpenDream count in station tiles for such pairs already.
#ifdef OPENDREAM_SHUTTLES

/// The station turf under T if T is on a flying shuttle, else T. Null if T is off the station.
/proc/od_world_turf(turf/T)
	var/datum/od_ship/ship = GLOB.od_ship_levels["[T.z]"]
	if(!ship?.flying || !ship.grid)
		return T
	return ship.grid.get_host_turf(T)

/turf/Adjacent(atom/neighbor, atom/target, atom/movable/mover)
	. = ..()
	if(. || !neighbor || !length(GLOB.od_ship_levels))
		return
	var/turf/T0 = get_turf(neighbor)
	if(!T0 || T0.z == z)
		return
	var/turf/here = od_world_turf(src)
	var/turf/there = od_world_turf(T0)
	if(!here || !there || here.z != there.z || (here == src && there == T0))
		return FALSE
	return here.Adjacent(there, target, mover)

#endif
