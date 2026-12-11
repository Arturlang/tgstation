// OD engine lighting (PERF-11): verbs to try and compare the light in a round, with tg's lighting objects and with the
// engine's light: the same spots and numbers in both builds. Only with --define OPENDREAM_LIGHT_DEMO (every player
// gets them: for a test or demo server, never a real one).
#ifdef OPENDREAM_LIGHT_DEMO
/mob/verb/od_light_flashlight()
	set name = "OD Light Flashlight"
	set category = "OD Light"
	var/mob/living/carbon/human/holder = src
	if(!istype(holder))
		return
	var/obj/item/flashlight/light = new(get_turf(holder))
	holder.put_in_hands(light)
	light.toggle_light(holder)

/// n lit flashlights on the floor round you (moving lights in view, for costs), 0 takes them away
/mob/verb/od_light_spawn(n as num)
	set name = "OD Light Spawn"
	set category = "OD Light"
	for(var/obj/item/flashlight/old in GLOB.od_demo_lights)
		qdel(old)
	GLOB.od_demo_lights = list()
	var/turf/here = get_turf(src)
	var/list/spots = list()
	for(var/turf/open/floor/spot in range(4, here))
		spots += spot
	for(var/i in 1 to min(n, length(spots)))
		var/obj/item/flashlight/light = new(pick_n_take(spots))
		light.toggle_light()
		GLOB.od_demo_lights += light

GLOBAL_LIST_EMPTY(od_demo_lights)

/mob/verb/od_light_dark_spot()
	set name = "OD Light Dark Spot"
	set category = "OD Light"
	var/turf/here = get_turf(src)
	if(!here)
		return
	var/list/spots = list()
	for(var/area/station/maintenance/maint in GLOB.areas)
		for(var/turf/open/floor/spot in maint.get_turfs_by_zlevel(here.z))
			if(spot.get_lumcount() < 0.05 && !spot.is_blocked_turf())
				spots += spot
	if(!length(spots))
		to_chat(src, span_warning("No dark maintenance turf on this level."))
		return
	forceMove(pick(spots))
	log_world("OD LIGHT AT [x],[y],[z]")

/// Multi-z: to a lit turf of a level under an open turf of the level above (n: the n-th such spot, by x then y)
/mob/verb/od_light_hole(n as num)
	set name = "OD Light Hole"
	set category = "OD Light"
	var/list/spots = list()
	for(var/z in 1 to world.maxz)
		if(!GET_LOWEST_STACK_OFFSET(z))
			continue
		var/turf/corner = locate(1, 1, z)
		var/turf/up_corner = GET_TURF_ABOVE(corner)
		if(!up_corner)
			continue
		for(var/turf/open/floor/spot in block(locate(1, 1, z), locate(world.maxx, world.maxy, z)))
			var/turf/up = locate(spot.x, spot.y, up_corner.z)
			if(up && istransparentturf(up) && spot.get_lumcount() > 0.1)
				spots += spot
	if(!length(spots))
		to_chat(src, span_warning("No lit turf under an open turf."))
		return
	var/turf/spot = spots[clamp(n, 1, length(spots))]
	forceMove(spot)
	log_world("OD LIGHT HOLE [spot.x],[spot.y],[spot.z] of [length(spots)]")

/// Multi-z: to the n-th stairs
/mob/verb/od_light_stairs(n as num)
	set name = "OD Light Stairs"
	set category = "OD Light"
	var/list/stairs = list()
	for(var/obj/structure/stairs/S in world)
		stairs += S
	if(!length(stairs))
		to_chat(src, span_warning("No stairs."))
		return
	var/obj/structure/stairs/S = stairs[clamp(n, 1, length(stairs))]
	forceMove(get_turf(S))
	log_world("OD LIGHT STAIRS [S.x],[S.y],[S.z] of [length(stairs)]")

/mob/verb/od_light_goto(tx as num, ty as num, tz as num)
	set name = "OD Light Goto"
	set category = "OD Light"
	var/turf/spot = locate(tx, ty, tz)
	if(spot)
		forceMove(spot)

/mob/verb/od_light_cutoff(cutoff as num, red as num, green as num, blue as num)
	set name = "OD Light Cutoff"
	set category = "OD Light"
	lighting_cutoff = cutoff
	lighting_color_cutoffs = list(red, green, blue)
	sync_lighting_plane_cutoff()

/mob/verb/od_light_lumcount()
	set name = "OD Light Lumcount"
	set category = "OD Light"
	var/turf/here = get_turf(src)
	if(!here)
		return
	var/count = 0
	for(var/turf/open/floor/spot in block(locate(1, 1, here.z), locate(world.maxx, world.maxy, here.z)))
		if((spot.x + spot.y * 3) % 5)
			continue
		log_world("OD LUMCOUNT [spot.x],[spot.y],[spot.z] [round(spot.get_lumcount(), 0.0001)] [round(spot.get_static_lumcount(), 0.0001)] [round(od_lumcount(spot), 0.0001)]")
		count++
	to_chat(src, span_notice("Logged [count] turfs."))
#endif
