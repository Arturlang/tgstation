// OD SHUTTLES (OpenDream only): radio across the hull. A flying shuttle's turfs are on a level of its own, which
// SSmapping does not connect to the station: a headset on board would reach no telecomms receiver and hear none.
// For radio, a flying shuttle's level counts as part of the station level it flies over.
#ifdef OPENDREAM_SHUTTLES

/// The levels with each flying shuttle level's host levels added (a new list), or the same list
/proc/od_ship_radio_levels(list/levels)
	if(!islist(levels) || !length(GLOB.od_ship_levels))
		return levels
	. = levels
	for(var/z in levels)
		var/datum/od_ship/ship = GLOB.od_ship_levels["[z]"]
		if(ship?.grid)
			. = (. == levels ? levels.Copy() : .) | SSmapping.get_connected_levels(ship.grid.host_z)

/datum/signal/subspace/vocal/New()
	..()
	levels = od_ship_radio_levels(levels)

/obj/item/radio/can_receive(input_frequency, list/levels)
	var/turf/position = get_turf(src)
	var/datum/od_ship/ship = position ? GLOB.od_ship_levels["[position.z]"] : null
	if(ship?.grid && islist(levels) && (ship.grid.host_z in levels))
		levels = levels | position.z
	return ..(input_frequency, levels)

#endif
