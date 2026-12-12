// OD SHUTTLES (OpenDream only, define OPENDREAM_SHUTTLES): a mobile docking port flown by hand in real time.
// The shuttle's turfs become a /datum/od_grid: OpenDream moves the same turf objects (with all on them) to a level of
// their own that flies over the station level, and docks them back into the station level at a stationary port.
// The turf-copy shuttle move (onShuttleMove, CopyOnTop, ScrapeAway) does not run for this. What the game still needs is
// done here: the before/after/late shuttle move hooks of areas and atoms (doors close and dock, cables, pipes, cameras,
// lights), the shuttle's port state, air links at the hull, lighting corners at the hull, area turf lists by z.
// The normal jump (console, timers) still works while nobody flies the shuttle by hand.
#ifdef OPENDREAM_SHUTTLES

/obj/docking_port/mobile/var/datum/od_ship/od_ship

/// The od_ship of a mobile port, made when asked
/obj/docking_port/mobile/proc/get_od_ship()
	if(!od_ship)
		od_ship = new(src)
	return od_ship

// A normal jump may not start while the shuttle flies by hand. Docked by hand, the grid is ended first: the turf copy
// then takes the turfs from where they are.
/obj/docking_port/mobile/canMove()
	. = ..()
	if(od_ship?.flying)
		return FALSE

/obj/docking_port/mobile/initiate_docking(obj/docking_port/stationary/new_dock, movement_direction, force = FALSE)
	if(od_ship?.flying)
		return DOCKING_IMMOBILIZED
	od_ship?.end_grid()
	return ..()

/obj/docking_port/mobile/check()
	if(mode == SHUTTLE_OD_MANUAL)
		return
	return ..()

/obj/docking_port/mobile/getModeStr()
	if(mode == SHUTTLE_OD_MANUAL)
		return "MAN"
	return ..()

/obj/docking_port/mobile/get_status_text_tgui()
	if(mode == SHUTTLE_OD_MANUAL)
		return "In flight (manual)"
	return ..()

/datum/od_grid/tg
	thrust = 2.5
	turn_thrust = 60
	max_speed = 8
	max_turn = 45
	damping = 0.1
	dock_time = 1
	turn_atoms = 0 // tg's shuttleRotate() does it, in on_rotate()
#ifndef OPENDREAM_NO_HOLD_ON_GRID
	hold_on_grid = TRUE // A hold puts the mob on the ship's grid beside the hull (turned and carried with it)
#endif
	var/datum/od_ship/ship

// May a flying hull be over a turf: the turf's od_ship_block (OpenDream SHUTTLE-16; the user: "fly over should mainly
// prevent you from flying above the station itself, but allow you flying on a planet", "ensure shuttle fly-over
// possibility is a var or flag on the turf"). 1: built floors (plating included) and walls, as the station is made of.
// 0: all other turfs: space, open space and any planet ground (/turf/open/misc, lava, chasm, water, cliff); dense rock
// still stops it as a wall. Set it per turf in a map or at run time; ChangeTurf gives the new type's value.
/turf
	od_ship_block = 0
/turf/open/floor
	od_ship_block = 1
/turf/open/indestructible
	od_ship_block = 1
/turf/closed/wall
	od_ship_block = 1
/turf/closed/indestructible
	od_ship_block = 1

/datum/od_grid/tg/on_rotate(quarter_turns)
	ship?.rotate_atoms(quarter_turns)

/datum/od_grid/tg/on_dock()
	ship?.after_dock()

/datum/od_grid/tg/on_out_of_bounds()
	ship?.tell_pilot("The shuttle is at the edge of the sector.")

// What may not be under a shuttle that docks: only space, with no dense thing and no living thing on it
/datum/od_grid/tg/dock_blocked(turf/T)
	if(!isspaceturf(T))
		return T
	var/list/found
	for(var/atom/movable/thing as anything in T)
		if(thing.density || isliving(thing))
			LAZYADD(found, thing)
	return found

/datum/od_ship
	var/obj/docking_port/mobile/port
	var/datum/od_grid/tg/grid
	/// z of the shuttle's own level (made with SSmapping at the first launch)
	var/ship_z
	/// TRUE while it is undocked and flies
	var/flying = FALSE
	/// TRUE from the undock order until it flies
	var/launching = FALSE
	/// The port it docks at by hand now (final approach)
	var/obj/docking_port/stationary/docking_at
	/// The station turfs it covers at that port (they wait on the shuttle's level while it is docked)
	var/list/covered_turfs
	/// Host things the shuttle covers while docked, given back to the host at the undock: thing -> list(x, y)
	var/list/host_things = list()
	/// The pilot's controller, if one flies it
	var/datum/od_pilot/pilot

/datum/od_ship/New(obj/docking_port/mobile/port)
	src.port = port

/datum/od_ship/Destroy(force)
	pilot?.stop()
	end_grid()
	port = null
	return ..()

/datum/od_ship/proc/tell_pilot(text)
	if(pilot?.pilot)
		to_chat(pilot.pilot, span_notice(text))

/// The shuttle's turfs now: the port's box (a full rectangle of shuttle areas)
/datum/od_ship/proc/ship_turfs()
	return grid ? grid.turfs : port.return_turfs()

/// Makes the grid from the port's box where it is docked. Null and a reason if it cannot.
/datum/od_ship/proc/make_grid()
	if(grid)
		return
	var/list/coords = port.return_coords()
	var/turf/corner1 = locate(coords[1], coords[2], port.z)
	var/turf/corner2 = locate(coords[3], coords[4], port.z)
	if(!corner1 || !corner2)
		return "The shuttle is not on the map."
	for(var/turf/T as anything in block(corner1, corner2))
		if(!port.shuttle_areas[T.loc])
			return "Only a shuttle that fills its whole box can fly by hand ([T.x],[T.y] is not part of it)."
	grid = new(corner1, corner2)
	grid.ship = src
	return null

/// Ends the grid (docked: the turfs stay where they are, as tg's turf copy expects)
/datum/od_ship/proc/end_grid()
	if(!grid)
		return
	if(flying)
		return
	grid.ship = null
	grid.release()
	grid = null
	host_things.Cut()

/// The shuttle's own level, made once
/datum/od_ship/proc/get_ship_level()
	if(!ship_z)
		var/datum/space_level/level = SSmapping.add_new_zlevel("OD shuttle [port.shuttle_id]", list(ZTRAIT_LINKAGE = UNAFFECTED))
		ship_z = level.z_value
	return ship_z

/// Undock by hand: doors close, then the shuttle flies from where it sat, at rest
/datum/od_ship/proc/launch(mob/user)
	if(flying || launching)
		return "Already in flight."
	if(port.mode != SHUTTLE_IDLE)
		return "The shuttle is busy ([port.mode])."
	if(!port.canMove())
		return "The shuttle cannot move."
	var/obj/docking_port/stationary/old_dock = port.get_docked()
	var/reason = make_grid()
	if(reason)
		return reason
	if(!grid.docked)
		return "The shuttle is not docked."
	if(grid.ship_z == 0 || grid.ship_z == grid.host_z) // Never flown: give it its own level
		grid.use_level(get_ship_level())
	launching = TRUE
	log_shuttle("[key_name(user)] launched [port] by hand from [old_dock || "no dock"].")
	port.say_departure()
	var/list/turfs = ship_turfs()
	before_move(turfs)
	addtimer(CALLBACK(src, PROC_REF(launch_now), old_dock), OD_SHIP_LAUNCH_DELAY)
	return null

/datum/od_ship/proc/launch_now(obj/docking_port/stationary/old_dock)
	launching = FALSE
	if(QDELETED(port) || !grid?.docked)
		return
	var/list/turfs = ship_turfs()
	// What is not the shuttle's stays on the host: the ports it sat on (a shuttle made where the map put it)
	for(var/turf/T as anything in turfs)
		for(var/atom/movable/thing as anything in T)
			if((istype(thing, /obj/docking_port/stationary) && !istype(thing, /obj/docking_port/stationary/movable)) || istype(thing, /obj/effect/abstract/z_holder))
				host_things[thing] = list(T.x, T.y)
	block_air(turfs)
	drop_corners(turfs)
	var/host_z = grid.host_z
	var/list/old_z = list()
	for(var/turf/T as anything in turfs)
		old_z[T] = T.z
	if(!grid.undock())
		unblock_air(turfs)
		return
	GLOB.od_ship_levels["[grid.ship_z]"] = src
	flying = TRUE
	od_parallax_loop()
	port.mode = SHUTTLE_OD_MANUAL
	port.timer = 0
	port.destination = null
	port.previous = old_dock
	rezone(turfs, old_z)
	// The host under it: its things back; the new space: air links and area lists
	var/list/vacated = list()
	for(var/turf/T as anything in turfs)
		var/turf/H = locate(T.x, T.y, host_z)
		if(H)
			vacated += H
	give_back_host_things(host_z)
	regrid(turfs, host_z, port.x, port.y, port.x, port.y, 0)
	for(var/turf/H as anything in vacated)
		var/area/A = H.loc
		LISTASSERTLEN(A.turfs_by_zlevel, H.z, list())
		A.turfs_by_zlevel[H.z] |= H
		var/area/under = port.underlying_areas_by_turf[locate(H.x, H.y, grid.ship_z)]
		if(under && under != A)
			H.change_area(A, under)
	for(var/turf/T as anything in turfs)
		port.underlying_areas_by_turf -= T
	unblock_air(turfs)
	for(var/turf/H as anything in vacated)
		H.air_update_turf(TRUE, FALSE)
	after_move(turfs)
	relight(turfs + vacated)
	tell_pilot("Undocked.")

/// The things the shuttle covered go back to the host, at their places (the shuttle's frame is the host's now)
/datum/od_ship/proc/give_back_host_things(host_z)
	for(var/atom/movable/thing as anything in host_things)
		var/list/place = host_things[thing]
		if(QDELETED(thing) || !isturf(thing.loc) || thing.z != grid.ship_z)
			continue
		var/turf/H = locate(place[1], place[2], host_z)
		if(H)
			thing.abstract_move(H)
	host_things.Cut()

/// Each stationary port on the station level that this shuttle fits (tg's own size rule) and is free
/datum/od_ship/proc/fitting_ports()
	. = list()
	for(var/obj/docking_port/stationary/S as anything in SSshuttle.stationary_docking_ports)
		if(S.z != grid.host_z || istype(S, /obj/docking_port/stationary/transit))
			continue
		if(port.canDock(S) != SHUTTLE_CAN_DOCK)
			continue
		. += S

/// The host turf next to stationary port S that od_grid docks to: the shuttle's port turf lands on S's turf, facing S.dir
/datum/od_ship/proc/host_port_turf(obj/docking_port/stationary/S)
	// From S's turf: get_step() of a movable goes onto a flying hull over that place (SHUTTLE-4), so with the shuttle
	// hovering at its own dock it gave a shuttle turf and can_dock() said "bad port"
	return get_step(get_turf(S), S.dir)

/// The best port to dock at now: list(port or null, text for the pilot)
/datum/od_ship/proc/dock_choice()
	if(!flying || !grid)
		return list(null, "-")
	var/turf/ship_port = get_turf(port)
	var/turf/here = grid.get_host_turf(ship_port)
	var/obj/docking_port/stationary/nearest
	var/nearest_dist = INFINITY
	var/nearest_reason
	for(var/obj/docking_port/stationary/S as anything in fitting_ports())
		var/turf/H = host_port_turf(S)
		if(!H)
			continue
		var/dist = here ? get_dist(here, S) : INFINITY
		if(dist > 15)
			continue
		if(grid.can_dock(ship_port, port.dir, H, REVERSE_DIR(S.dir)))
			return list(S, "[S.name]: ready")
		if(dist < nearest_dist)
			nearest = S
			nearest_dist = dist
			nearest_reason = grid.dock_reason
	if(!nearest)
		return list(null, "no free port near")
	return list(null, "[nearest.name]: [nearest_reason], [nearest_dist] tiles")

/// Docks at S by hand (final approach, then after_dock())
/datum/od_ship/proc/dock_at(obj/docking_port/stationary/S, mob/user)
	if(!flying || docking_at)
		return "Not in flight."
	var/turf/ship_port = get_turf(port)
	var/turf/host_port = host_port_turf(S)
	if(!host_port || !grid.can_dock(ship_port, port.dir, host_port, REVERSE_DIR(S.dir)))
		return "Cannot dock: [grid.dock_reason]."
	// Where each shuttle turf lands: the port turf on S's turf, turned so port.dir becomes S.dir
	var/list/footprint = footprint_at(S)
	host_things.Cut()
	for(var/turf/H as anything in footprint)
		for(var/atom/movable/thing as anything in H)
			host_things[thing] = list(H.x, H.y)
	// The host turfs that go under the shuttle lose their air links now (they wait off the map while it is docked)
	block_air(footprint)
	if(!grid.dock(ship_port, port.dir, host_port, REVERSE_DIR(S.dir)))
		unblock_air(footprint)
		host_things.Cut()
		return "Cannot dock: [grid.dock_reason]."
	docking_at = S
	covered_turfs = footprint
	dock_from = list(port.x, port.y, (((dir2angle(port.dir) - dir2angle(S.dir)) / 90) % 4 + 4) % 4)
	log_shuttle("[key_name(user)] docked [port] by hand at [S].")
	return null

/// The host turfs the shuttle covers when docked at S
/datum/od_ship/proc/footprint_at(obj/docking_port/stationary/S)
	. = list()
	var/quarter = (((dir2angle(port.dir) - dir2angle(S.dir)) / 90) % 4 + 4) % 4 // counterclockwise quarter turns
	for(var/turf/T as anything in ship_turfs())
		var/dx = T.x - port.x
		var/dy = T.y - port.y
		for(var/i in 1 to quarter)
			var/old_dx = dx
			dx = -dy
			dy = old_dx
		var/turf/H = locate(S.x + dx, S.y + dy, S.z)
		if(H)
			. += H

/// on_rotate(): a dock at a quarter turn. tg turns its atoms itself (shuttleRotate: dir, offsets, pipes, smoothing).
/datum/od_ship/proc/rotate_atoms(quarter_turns)
	var/rotation = SIMPLIFY_DEGREES(-90 * quarter_turns) // tg degrees are clockwise
	for(var/turf/T as anything in ship_turfs())
		T.shuttleRotate(rotation, ALL)
		for(var/atom/movable/thing as anything in T)
			if(thing.loc == T)
				thing.shuttleRotate(rotation, ALL)

/// on_dock(): the port state and hooks as after a normal arrival
/datum/od_ship/proc/after_dock()
	var/obj/docking_port/stationary/S = docking_at
	docking_at = null
	flying = FALSE
	GLOB.od_ship_levels -= "[ship_z]"
	var/list/turfs = ship_turfs()
	var/list/old_z = list()
	for(var/turf/T as anything in turfs)
		old_z[T] = ship_z // grid.ship_z is the host's now
	rezone(turfs, old_z)
	if(dock_from)
		regrid(turfs, ship_z, dock_from[1], dock_from[2], port.x, port.y, dock_from[3])
		dock_from = null
	port.mode = SHUTTLE_IDLE
	port.timer = 0
	port.destination = null
	if(S)
		port.setDir(S.dir)
		S.last_dock_time = world.time
		var/area/under = GLOB.areas_by_type[S.area_type]
		if(under)
			for(var/turf/T as anything in turfs)
				port.underlying_areas_by_turf[T] = under
	unblock_air(turfs)
	after_move(turfs)
	var/list/ring = list()
	for(var/turf/T as anything in turfs)
		for(var/turf/N as anything in RANGE_TURFS(1, T))
			ring[N] = TRUE
	// The covered turfs keep lighting corners with the station's place and z; their own lights (starlight) would use
	// them on the shuttle's level (a corner on another z: tg's multi-z light path, list index out of bounds)
	if(covered_turfs)
		drop_corners(covered_turfs)
		covered_turfs = null
	relight(ring)
	port.check_poddoors()
	tell_pilot("Docked at [S || "the station"].")

/// tg's preflight hooks for each area and atom of the shuttle (doors close and unlink, cables leave the powernet,
/// cameras leave their chunks)
/datum/od_ship/proc/before_move(list/turfs)
	var/move_mode = MOVE_AREA | MOVE_TURF | MOVE_CONTENTS
	for(var/area/A as anything in port.shuttle_areas)
		A.beforeShuttleMove(port.shuttle_areas)
	for(var/turf/T as anything in turfs)
		for(var/atom/movable/thing as anything in T)
			if(thing.loc == T)
				thing.beforeShuttleMove(T, 0, move_mode, port)

/// tg's after and late hooks, with no rotation and no knockdown (the shuttle moves gently)
/datum/od_ship/proc/after_move(list/turfs)
	var/static/list/no_force = list("KNOCKDOWN" = 0, "THROW" = 0)
	var/list/things = list()
	for(var/turf/T as anything in turfs)
		for(var/atom/movable/thing as anything in T)
			if(thing.loc == T)
				things[thing] = T
	for(var/area/A as anything in port.shuttle_areas)
		A.afterShuttleMove(NONE)
	for(var/atom/movable/thing as anything in things)
		if(!QDELETED(thing))
			thing.afterShuttleMove(things[thing], no_force, port.dir, port.preferred_direction, port.dir, 0)
	for(var/area/A as anything in port.shuttle_areas)
		A.lateShuttleMove()
	for(var/atom/movable/thing as anything in things)
		if(!QDELETED(thing))
			thing.lateShuttleMove(things[thing], no_force, port.dir)
	for(var/turf/T as anything in turfs)
		QUEUE_SMOOTH(T)

/// As tg's onShuttleMove: the turfs block air while they move, so no turf keeps an air link to a turf that is no
/// longer next to it
/datum/od_ship/proc/block_air(list/turfs)
	for(var/turf/T as anything in turfs)
		T.blocks_air = TRUE
		T.air_update_turf(TRUE, TRUE)

/// As tg's lateShuttleMove: air links with the turfs next to them now
/datum/od_ship/proc/unblock_air(list/turfs)
	for(var/turf/T as anything in turfs)
		T.blocks_air = initial(T.blocks_air)
		T.air_update_turf(TRUE, T.blocks_air)

/// Lighting corners are shared with the turfs next to them and hold their place: the hull's corners are made again
/datum/od_ship/proc/drop_corners(list/turfs)
	for(var/turf/T as anything in turfs)
		for(var/datum/lighting_corner/corner as anything in list(T.lighting_corner_NE, T.lighting_corner_SE, T.lighting_corner_SW, T.lighting_corner_NW))
			if(corner && !QDELETED(corner))
				for(var/datum/light_source/source as anything in corner.affecting)
					corner_sources[source] = TRUE
				qdel(corner, force = TRUE)

/// Light sources that lit the dropped corners
/datum/od_ship/var/list/corner_sources = list()

/// After a move: new corners for the hull and its neighbours, and each light that lit them or is on the shuttle
/// lights again
/datum/od_ship/proc/relight(list/turfs)
	drop_corners(turfs)
	for(var/turf/T as anything in turfs)
		if(T.light)
			corner_sources[T.light] = TRUE
		for(var/atom/movable/thing as anything in T)
			if(thing.light)
				corner_sources[thing.light] = TRUE
			for(var/datum/light_source/source as anything in thing.light_sources)
				corner_sources[source] = TRUE
	for(var/datum/light_source/source as anything in corner_sources)
		if(!QDELETED(source))
			source.force_update()
	corner_sources.Cut()
	if(OD_LIGHT_ONLY) // engine lighting only: no lighting objects to update
		return
	for(var/turf/T as anything in turfs)
		var/atom/movable/lighting_object/lights = T.lighting_object
		if(lights && !lights.needs_update)
			lights.needs_update = TRUE
			SSlighting.objects_queue += lights

/// Where the port was before a hand dock: list(x, y, counterclockwise quarter turns of the dock)
/datum/od_ship/var/list/dock_from

/// Movables changed place with no Moved(): the spatial grid (hearing, clients) and the z change hooks (SSmobs lists,
/// planes) are told as Moved() would. The old place of each is found from the port: old port (ox, oy) on old_z, new
/// port (nx, ny), the dock turned the layout quarter times counterclockwise. Host things are left out.
/datum/od_ship/proc/regrid(list/turfs, old_z, ox, oy, nx, ny, quarter)
	for(var/turf/T as anything in turfs)
		for(var/atom/movable/thing as anything in T)
			if(thing.loc != T || host_things[thing])
				continue
			var/rx = thing.x - nx
			var/ry = thing.y - ny
			for(var/i in 1 to quarter) // turn back, clockwise
				var/old_rx = rx
				rx = ry
				ry = -old_rx
			var/turf/old_turf = locate(ox + rx, oy + ry, old_z)
			if(!old_turf)
				continue
			if(HAS_SPATIAL_GRID_CONTENTS(thing))
				SSspatial_grid.exit_cell(thing, old_turf)
				SSspatial_grid.enter_cell(thing, T)
			if(old_turf.z != T.z)
				thing.on_changed_z_level(old_turf, T, GET_TURF_PLANE_OFFSET(old_turf) == GET_TURF_PLANE_OFFSET(T))

/// Areas keep their turfs in lists by z: the turfs that changed z go to the new list
/datum/od_ship/proc/rezone(list/turfs, list/old_z)
	for(var/turf/T as anything in turfs)
		var/from_z = old_z[T]
		if(!from_z || from_z == T.z)
			continue
		var/area/A = T.loc
		LISTASSERTLEN(A.turfs_to_uncontain_by_zlevel, from_z, list())
		A.turfs_to_uncontain_by_zlevel[from_z] += T
		LISTASSERTLEN(A.turfs_by_zlevel, T.z, list())
		A.turfs_by_zlevel[T.z] += T

/// The console says the departure line, as for a normal jump
/obj/docking_port/mobile/proc/say_departure()
	var/obj/machinery/computer/shuttle/console = get_control_console()
	console?.say("Shuttle departing. Please stand away from the doors.")

#endif
