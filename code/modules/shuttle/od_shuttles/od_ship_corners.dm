// OD SHUTTLES (OpenDream only): diagonal hull walls (titanium, plastitanium) in flight.
// Docked, the open half of such a corner shows its underlay: space (or the turf next to it), as on BYOND. In flight
// that underlay would be a space tile that flies with the ship. So in flight it is taken off, and OpenDream draws the
// host under the open half (the place the ship flies over). At the dock it is put back as it was.
#ifdef OPENDREAM_SHUTTLES

/// Underlays taken off while the ship flies (null when docked)
/turf/closed/var/list/od_flight_underlays

/datum/od_ship/after_move(list/turfs)
	. = ..()
	for(var/turf/closed/wall in turfs)
		if(flying)
			wall.od_open_corner()
		else
			wall.od_close_corner()

/// TRUE if this is a diagonal corner whose open half shows space
/turf/closed/proc/od_corner_over_space()
	if(!(smoothing_flags & SMOOTH_DIAGONAL_CORNERS) || !findtext(icon_state, "-diagonal"))
		return FALSE
	if(fixed_underlay)
		return !!fixed_underlay["space"]
	// The turf that gave the underlay, as set_smoothed_icon_state() picks it
	var/turned = REVERSE_DIR(reverse_ndir(smoothing_junction))
	for(var/d in list(turned & (NORTH|SOUTH), turned & (EAST|WEST), turned))
		var/turf/neighbor = get_step(src, d)
		if(!neighbor || isclosedturf(neighbor))
			continue
		return isspaceturf(neighbor)
	return FALSE

/turf/closed/proc/od_open_corner()
	if(od_flight_underlays || !length(underlays) || !od_corner_over_space())
		return
	od_flight_underlays = underlays.Copy()
	underlays.Cut()
	od_mask_light()

/turf/closed/proc/od_close_corner()
	if(!od_flight_underlays)
		return
	underlays += od_flight_underlays
	od_flight_underlays = null
#ifndef OPENDREAM_ENGINE_LIGHTING // engine lighting: no lighting object to filter (half lit corners: with ships, step 6)
	lighting_object?.remove_filter("od_corner")
#endif

/// The tile's own light covers only the wall half: the open half keeps the light of the place under the ship
/turf/closed/proc/od_mask_light()
#ifndef OPENDREAM_ENGINE_LIGHTING
	lighting_object?.add_filter("od_corner", 1, alpha_mask_filter(icon = icon(icon, icon_state)))
#endif

// A corner smoothed again in flight (a new junction) gets a new underlay: off again, the old one is kept
/turf/closed/set_smoothed_icon_state(new_junction)
	. = ..()
	if(!GLOB.od_ship_levels["[z]"] || !length(underlays) || !od_corner_over_space())
		return
	if(!od_flight_underlays)
		od_flight_underlays = underlays.Copy()
	underlays.Cut()
	od_mask_light()

#endif
