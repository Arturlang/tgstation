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

/// To a floor turf of the first area whose type path has this text (e.g. "holodeck", "bar")
/mob/verb/od_light_area(part as text)
	set name = "OD Light Area"
	set category = "OD Light"
	for(var/area/A in GLOB.areas)
		if(!findtext("[A.type]", part))
			continue
		for(var/level in 1 to world.maxz)
			var/list/turfs = A.get_turfs_by_zlevel(level)
			// The middle of the area, not its edge
			for(var/i in 0 to length(turfs) - 1)
				var/turf/open/floor/spot = turfs[(i + round(length(turfs) / 2)) % length(turfs) + 1]
				if(!istype(spot) || spot.is_blocked_turf())
					continue
				forceMove(spot)
				log_world("OD LIGHT AREA [A.type] [spot.x],[spot.y],[spot.z] static [A.static_lighting] base [A.base_lighting_alpha]")
				return
	to_chat(src, span_warning("No such area."))

/// To a space turf by the station's hull, a wall east of it (starlight, the hull's lit edge)
/mob/verb/od_light_space_edge(n as num)
	set name = "OD Light Space Edge"
	set category = "OD Light"
	var/turf/here = get_turf(src)
	var/count = 0
	for(var/turf/open/space/spot in block(locate(1, 1, here.z), locate(world.maxx, world.maxy, here.z)))
		var/turf/east = get_step(spot, EAST)
		if(!iswallturf(east) || !istype(get_area(east), /area/station))
			continue
		if(++count >= n)
			forceMove(spot)
			log_world("OD LIGHT SPACE [spot.x],[spot.y],[spot.z]")
			return

/// The power of this area off (its lights go to emergency mode) or on
/mob/verb/od_light_power(on as num)
	set name = "OD Light Power"
	set category = "OD Light"
	var/area/A = get_area(src)
	var/obj/machinery/power/apc/apc = A?.apc
	if(!apc)
		to_chat(src, span_warning("No APC."))
		return
	apc.lighting = on ? APC_CHANNEL_AUTO_ON : APC_CHANNEL_OFF
	apc.update()
	log_world("OD LIGHT POWER [A.type] [on]")

/// A light of negative power (takes light away) on this turf, n: power
/mob/verb/od_light_negative(power as num)
	set name = "OD Light Negative"
	set category = "OD Light"
	var/obj/effect/od_light_probe/probe = new(get_turf(src))
	probe.set_light(4, power, COLOR_WHITE)
	GLOB.od_demo_probes += probe

/// Three coloured lights round you (red, green, blue), 0: away
/mob/verb/od_light_colours(on as num)
	set name = "OD Light Colours"
	set category = "OD Light"
	for(var/obj/effect/od_light_probe/old in GLOB.od_demo_probes)
		qdel(old)
	GLOB.od_demo_probes = list()
	if(!on)
		return
	var/turf/here = get_turf(src)
	var/list/colours = list(COLOR_RED, COLOR_GREEN, COLOR_BLUE)
	var/list/offsets = list(list(-2, 1), list(2, 1), list(0, -2))
	for(var/i in 1 to 3)
		var/turf/spot = locate(here.x + offsets[i][1], here.y + offsets[i][2], here.z)
		if(!spot)
			continue
		var/obj/effect/od_light_probe/probe = new(spot)
		probe.set_light(4, 1.5, colours[i])
		GLOB.od_demo_probes += probe

GLOBAL_LIST_EMPTY(od_demo_probes)

/obj/effect/od_light_probe
	name = "light probe"
	anchored = TRUE
	invisibility = INVISIBILITY_ABSTRACT
	light_system = COMPLEX_LIGHT

/// A lit flashlight on a floor turf by a wall (south of it), you in the dark room behind the wall (north of it): tg's
/// overlay light shines through the wall into your room, the engine's does not. n: the n-th such place
/mob/verb/od_light_wall_spot(n as num)
	set name = "OD Light Wall Spot"
	set category = "OD Light"
	var/turf/here = get_turf(src)
	var/count = 0
	for(var/turf/open/floor/one in block(locate(1, 1, here.z), locate(world.maxx, world.maxy, here.z)))
		if(!istype(get_area(one), /area/station) || one.is_blocked_turf())
			continue
		var/turf/two = get_step(one, NORTH)
		var/turf/three = get_step(two, NORTH)
		if(!iswallturf(two) || !isfloorturf(three) || three.is_blocked_turf() || three.get_lumcount() > 0.2)
			continue
		if(++count >= n)
			for(var/obj/item/flashlight/old in GLOB.od_demo_lights)
				qdel(old)
			var/obj/item/flashlight/light = new(one)
			light.toggle_light()
			GLOB.od_demo_lights = list(light)
			forceMove(three)
			setDir(SOUTH)
			log_world("OD LIGHT WALL [one.x],[one.y],[one.z]")
			return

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

/// A shuttle that flies for light checks (PERF-11 A): the first mobile port whose id has id_part. Docked: it launches
/// (call again once it flies). Flying: it moves at vx, vy tiles a second and turns w degrees a second (0 0 0 stops), through
/// everything (collide off).
/mob/verb/od_light_ship(id_part as text, vx as num, vy as num, w as num)
	set name = "OD Light Ship"
	set category = "OD Light"
	var/obj/docking_port/mobile/port
	for(var/obj/docking_port/mobile/candidate as anything in SSshuttle.mobile_docking_ports)
		if(findtext(candidate.shuttle_id, id_part))
			port = candidate
			break
	if(!port)
		to_chat(src, span_warning("No shuttle with [id_part] in its id."))
		return
	var/datum/od_ship/ship = port.get_od_ship()
	if(!ship.flying)
		var/reason = ship.launch(src)
		log_world("OD LIGHT SHIP [port.shuttle_id] launch: [reason || "ok"]")
		return
	// For light checks only: it flies through the station (it starts against its dock)
	ship.grid.collide = FALSE
	ship.grid.set_velocity(vx, vy, w)
	log_world("OD LIGHT SHIP [port.shuttle_id] at [ship.grid.x],[ship.grid.y] angle [ship.grid.angle] ship z [ship.grid.ship_z] host z [ship.grid.host_z]")

/// Onto the floor of the shuttle (id has id_part) nearest the middle of its turfs
/mob/verb/od_light_board(id_part as text)
	set name = "OD Light Board"
	set category = "OD Light"
	for(var/obj/docking_port/mobile/port as anything in SSshuttle.mobile_docking_ports)
		if(!findtext(port.shuttle_id, id_part))
			continue
		var/list/turfs = port.get_od_ship().ship_turfs()
		if(!length(turfs))
			return
		var/sx = 0
		var/sy = 0
		for(var/turf/T as anything in turfs)
			sx += T.x
			sy += T.y
		sx /= length(turfs)
		sy /= length(turfs)
		var/turf/best
		var/best_d = INFINITY
		for(var/turf/open/floor/T in turfs)
			if(T.is_blocked_turf())
				continue
			var/d = (T.x - sx) ** 2 + (T.y - sy) ** 2
			if(d < best_d)
				best_d = d
				best = T
		if(best)
			forceMove(best)
			log_world("OD LIGHT BOARD [best.x],[best.y],[best.z]")
		return

/// The cost of sight where you stand: n calls of view() and of hearers(), the ms a call (world.timeofday steps of
/// 100 ms: take n so each takes a second or more)
/mob/verb/od_light_view_cost(n as num)
	set name = "OD Light View Cost"
	set category = "OD Light"
	var/count = 0
	var/start = REALTIMEOFDAY
	for(var/i in 1 to n)
		count += length(view(src))
	var/view_ms = (REALTIMEOFDAY - start) * 100 / n
	start = REALTIMEOFDAY
	for(var/i in 1 to n)
		count += length(hearers(src))
	var/hear_ms = (REALTIMEOFDAY - start) * 100 / n
	log_world("OD LIGHT VIEW COST view [view_ms] ms hearers [hear_ms] ms ([n] calls, [count] atoms)")

/// The SS14 vision mode for everyone (OD's od_sight_rays): on 1, off 0
/mob/verb/od_light_rays(on as num)
	set name = "OD Light Rays"
	set category = "OD Light"
	var/before = od_sight_rays(on)
	log_world("OD LIGHT RAYS [on] (was [before])")

/// To the nth station airlock with open floor on both sides along one axis: 3 tiles from it on one side, facing it
/mob/verb/od_light_door(n as num)
	set name = "OD Light Door"
	set category = "OD Light"
	var/turf/here = get_turf(src)
	var/count = 0
	for(var/obj/machinery/door/airlock/door as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/door/airlock))
		var/turf/at = get_turf(door)
		if(!at || at.z != here.z || !istype(get_area(at), /area/station))
			continue
		for(var/dir in list(NORTH, EAST))
			var/turf/a = get_step(at, dir)
			var/turf/b = get_step(at, REVERSE_DIR(dir))
			if(!isfloorturf(a) || !isfloorturf(b) || a.density || b.density)
				continue
			var/turf/spot = get_ranged_target_turf(at, REVERSE_DIR(dir), 3)
			if(!isfloorturf(spot) || spot.is_blocked_turf())
				continue
			if(++count < n)
				continue
			forceMove(spot)
			setDir(dir)
			log_world("OD LIGHT DOOR [at.x],[at.y],[at.z] from [spot.x],[spot.y] dir [dir]")
			return
	to_chat(src, span_warning("No such door."))

/// Engine light effects, wave 1, round you: a bright lamp (bloom), a pulsing, a failing and a fire lamp (animated,
/// run on the client), a lit flashlight in your hand (its shadow moves with you each frame). Turns this client's
/// Engine lighting, Bloom and Animated lights on for the session. 0 takes the lamps away.
/mob/verb/od_light_effects(on as num)
	set name = "OD Light Effects"
	set category = "OD Light"
	for(var/obj/effect/od_demo_lamp/old in GLOB.od_demo_lamps)
		qdel(old)
	GLOB.od_demo_lamps = list()
	if(!on)
		return
	var/turf/here = get_turf(src)
	var/list/lamps = list(
		list(-3, 2, 3, 3, "#FFFFFF", null),
		list(3, 2, 3, 1.2, "#FF3020", "pulse"),
		list(-3, -2, 3, 1, "#C0E0FF", "failing"),
		list(3, -2, 4, 1.5, "#FF9030", "fire"))
	for(var/list/spec in lamps)
		var/turf/at = locate(here.x + spec[1], here.y + spec[2], here.z)
		if(!at)
			continue
		var/obj/effect/od_demo_lamp/lamp = new(at)
		lamp.set_light(spec[3], spec[4], spec[5])
		if(spec[6])
			od_light_anim(lamp, spec[6], 1, spec[6] == "fire" ? 0.35 : 0.8)
		GLOB.od_demo_lamps += lamp
	if(ishuman(src))
		od_light_flashlight()
	if(client)
		winset(client, "opendream_enginelight", "is-checked=true")
		winset(client, "opendream_lightfx_bloom", "is-checked=true")
		winset(client, "opendream_lightfx_anim", "is-checked=true")
	to_chat(src, span_notice("Light effects: bright lamp NW (bloom), pulse NE, failing SW, fire SE. Walk with the flashlight past a wall corner. Menu OpenDream > Light effects switches them."))

GLOBAL_LIST_EMPTY(od_demo_lamps)

/obj/effect/od_demo_lamp
	name = "demo lamp"
	icon = 'icons/obj/lighting.dmi'
	icon_state = "lantern"
	anchored = TRUE
	light_system = COMPLEX_LIGHT
#endif
