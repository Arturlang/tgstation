// OD SPACE DRIFT (OpenDream only, PHYS-2). The user: "could we make space be pixel-based movement like in ss14, moreso
// tg-style velocity but not be tied down to tile-based"; "stop movement on where you are"; "stepping off non-drift
// surfaces is smooth and not stuttery or jumpy".
// tg's drift (/datum/drift_handler) keeps its rules: when a drift starts (newtonian_move), what an impulse does (it
// replaces the drift, as tg), when it stops (Process_Spacemove after each tile: gravity, a wall, a lattice or a dense
// thing in reach, pulled). Only the motion is the engine's: od_drift() at tg's speed (a tile each get_loop_delay, so
// 10 / delay tiles a second, any angle), drawn between tiles, smooth at any frame rate. A stop is where the body is
// (it may rest between tiles; a step eases it back onto the grid). A step by other code during a drift (a push-off,
// a jetpack key) glides in place of the drift, as tg's loop waits for a step's glide.
// Mobs and items; other movables (structures, effects) keep tg's move loop.
#ifdef OPENDREAM_SPACE_DRIFT

/// Things whose drift the engine moves
/proc/od_engine_drifts(atom/movable/A)
	return ismob(A) || isitem(A)

/datum/drift_handler
	/// The engine moves this drift (od_drift), not a move loop
	var/od_engine = FALSE
	/// tg's angle of the drift (0 north, clockwise)
	var/od_angle = 0
	/// od_drift() was called (a start delay holds it back till then)
	var/od_started = FALSE

/datum/drift_handler/proc/od_new(inertia_angle, instant, start_delay, drift_force)
	od_engine = TRUE
	src.drift_force = drift_force
	od_angle = inertia_angle
	RegisterSignal(parent, COMSIG_MOVABLE_MOVED, PROC_REF(od_handle_move))
	RegisterSignal(parent, COMSIG_ATOM_NO_LONGER_PULLING, PROC_REF(od_stopped_pulling))
	if(!instant && start_delay > 0)
		addtimer(CALLBACK(src, PROC_REF(od_push)), start_delay)
	else
		od_push()

/// tg's angle (0 north, clockwise) of a velocity x east, y north
/proc/od_vector_angle(vx, vy)
	return SIMPLIFY_DEGREES(arctan(vy, vx))

/// A drift with no speed of its own: the engine keeps the velocity of the hull it let go of (od_drift(M, 0, 0)). tg's
/// stop rules act on it as on any drift; an impulse gives it tg's speed.
/datum/drift_handler/od_carry
	od_carry_only = TRUE

/datum/drift_handler
	var/od_carry_only = FALSE

/// Tiles a second of tg's loop at this force: a tile each get_loop_delay, rounded to a tick as the loop does
/datum/drift_handler/proc/od_speed()
	var/delay = max(round(get_loop_delay(parent), world.tick_lag), world.tick_lag)
	return 10 / delay

/// Gives the engine the drift's velocity
/datum/drift_handler/proc/od_push()
	if(QDELETED(src) || QDELETED(parent))
		return
	var/speed = od_carry_only ? 0 : od_speed()
	od_started = TRUE
	if(!od_drift(parent, sin(od_angle) * speed, cos(od_angle) * speed))
		qdel(src)

/// tg's newtonian_impulse: a new impulse replaces the drift, unless it is weaker and the same way
/datum/drift_handler/proc/od_impulse(inertia_angle, additional_force, controlled_cap)
	var/new_force = clamp(additional_force / parent.inertia_force_weight, 0, controlled_cap)
	if(od_carry_only)
		od_carry_only = FALSE
	else if(new_force < drift_force && od_angle == inertia_angle)
		return TRUE
	drift_force = new_force
	if(drift_force < 0.1) // Rounding issues
		qdel(src)
		return TRUE
	od_angle = inertia_angle
	if(od_started)
		od_push()
	return TRUE

/// Moved by other code (not a drift step): the same check as tg's handle_move
/datum/drift_handler/proc/od_handle_move(datum/source, old_loc)
	SIGNAL_HANDLER
	if(QDELETED(src))
		return
	if(!isturf(parent.loc))
		qdel(src)
		return
	if(parent.inertia_moving)
		return
	if(!parent.Process_Spacemove(angle2dir(od_angle), continuous_move = TRUE))
		return
	qdel(src)

/// A thing let go of in a drift keeps it
/datum/drift_handler/proc/od_stopped_pulling(datum/source, atom/movable/was_pulling)
	SIGNAL_HANDLER
	was_pulling.newtonian_move(od_angle, drift_force = drift_force, controlled_cap = drift_force)

/// The engine's step to the next tile (its centre crossed the edge): what tg's loop did around its Move
/atom/movable/od_drift_step(turf/T, Dir)
	var/datum/drift_handler/handler = drift_handler
	var/speed = handler?.od_engine ? handler.od_speed() : 2
	var/old_dir = dir
	inertia_moving = TRUE
	// Pulled things follow at the drift's speed
	. = Move(T, Dir, DELAY_TO_GLIDE_SIZE(10 / speed))
	if(QDELETED(src))
		return
	inertia_moving = FALSE
	if(!handler)
		// A drift tg did not start (let go of a moving hull: its velocity): it ends in gravity
		if(. && has_gravity())
			od_drift_stop(src)
		return
	if(drift_handler != handler || QDELETED(handler))
		return
	setDir(old_dir)
	// A failed step: the engine puts it back and ends the drift (od_drift_ended)
	if(. && Process_Spacemove(angle2dir(handler.od_angle), continuous_move = TRUE))
		qdel(handler)

/// tg's turf/Enter() bumps what blocks it (Move() would bump twice)
/atom/movable/od_drift_blocked(turf/T, Dir)
	return !T.Enter(src)

/// The engine ended the drift (against a block, a failed step): tg's drift ends with it
/atom/movable/od_drift_ended()
	if(drift_handler?.od_engine && drift_handler.od_started)
		qdel(drift_handler)

// Zero-g walks (the user: "if you are nograv you should use pixel movement"). A mob with no gravity that tg lets move
// (Process_Spacemove: a wall, floor, lattice or hull in reach, a jetpack) does not step a tile a key: while the key is
// held the engine moves it at its walk speed between tiles. At each tile tg's checks run again, as for a step: gravity
// there: on to the tile's centre and tile steps from there; nothing to hold: tg's drift (newtonian_move, push-off
// speed), on at the walk speed to the tile's centre first. Key let go: tg's newtonian_move decides; something to hold
// (or stabilisers): it stops where it is; else it drifts. Walls stop it (od_drift_blocked, Bump as a step).
// Each player picks it (menu OpenDream > Zero-g pixel movement, saved per player, off by default). Off, or a mob with
// no client: tg's tile steps. The drift (nothing to hold) is the engine's for everyone.

#ifndef OPENDREAM_NO_ZEROG_WALK
GLOBAL_VAR_INIT(od_zerog_walk_offered, od_zerog_walk_choice(TRUE))
#endif

/mob
	/// The key of a zero-g walk (0: none)
	var/od_zg_key = 0
	/// The way it walks: the key, or one part of a diagonal key along a wall
	var/od_zg_dir = 0
	/// Tiles a second
	var/od_zg_speed = 0
	/// Velocity last given to the engine
	var/od_zg_vx = 0
	var/od_zg_vy = 0
	/// world.time of the last key
	var/od_zg_tick = 0
	/// A walk stopped by a block tries again from this time (tg: a step each move delay)
	var/od_zg_retry = 0
	/// A flying shuttle's door the walk goes to (OD SHUTTLES)
	var/turf/od_zg_door
	/// A walk let go with something to hold runs on this way till od_zg_runon_end (world.time)
	var/od_zg_runon = 0
	var/od_zg_runon_end = 0

/// Does this mob walk by the engine with no gravity? Its player picked it; mobs tg makes float; not pulled (tg steps it), buckled, thrown.
/mob/proc/od_zerog_wants()
#ifdef OPENDREAM_NO_ZEROG_WALK // Test opt-out: tg's tile steps
	return FALSE
#endif
	if(!client || !od_zerog_walk(client))
		return FALSE
	if(!isturf(loc) || pulledby || buckled || throwing || has_gravity())
		return FALSE
	if((movement_type & FLYING) || HAS_TRAIT(src, TRAIT_SPACEWALK) || HAS_TRAIT(src, TRAIT_FREE_FLOAT_MOVEMENT))
		return FALSE
	return TRUE

/// A diagonal key along a wall: the part that is free
/mob/proc/od_zerog_way(direct)
	if(!(direct & (direct - 1)))
		return direct
	var/turf/ns = get_step(src, direct & (NORTH|SOUTH))
	var/turf/ew = get_step(src, direct & (EAST|WEST))
	var/ns_shut = !ns || ns.density
	var/ew_shut = !ew || ew.density
	if(ns_shut && !ew_shut)
		return direct & (EAST|WEST)
	if(ew_shut && !ns_shut)
		return direct & (NORTH|SOUTH)
	return direct

/// Across the way of a walk: back onto the tile's row, at most half the walk speed
/proc/od_zerog_lane(offset, speed)
	if(abs(offset) < 0.005)
		return 0
	return (offset > 0 ? -1 : 1) * min(speed * 0.5, abs(offset) * 10 / world.tick_lag)

/// A movement key this tick (client/Move, after tg's checks). Each tick while held.
/mob/proc/od_zerog_key(direct)
	od_zg_tick = world.time
	var/speed = 10 / max(cached_multiplicative_slowdown, world.tick_lag)
	var/way = od_zerog_way(direct)
	var/list/info = od_drift_info(src)
	var/vx = (way & EAST) ? speed : (way & WEST) ? -speed : 0
	var/vy = (way & NORTH) ? speed : (way & SOUTH) ? -speed : 0
	if(vx && vy)
		vx *= 0.7071
		vy *= 0.7071
	var/od_aimed = FALSE
#ifdef OPENDREAM_SHUTTLES
	// OD SHUTTLES: onto a flying shuttle's hull through an open turf (its door): straight at that turf's middle, at walk
	// speed. A moving or turned door is off the station's rows; walking a row (or a lane towards the door) went into the
	// wall beside it. The door is kept while the key is held: a moving ship's wall can come into the step's place.
	// Only the door of this key's walk, and only ahead of the key (one kept from a walk before took a walk out of the
	// shuttle straight back in)
	if(od_zg_key != direct)
		od_zg_door = null
	var/turf/od_to = get_step(src, way)
	if(od_to && od_to.z != z && !isspaceturf(od_to) && !od_to.is_blocked_turf(exclude_mobs = TRUE))
		od_zg_door = od_to
	var/list/od_off = od_zg_door && od_zg_door.z != z ? get_offset_world(loc, od_zg_door) : null
	if(!od_off || od_off[1] ** 2 + od_off[2] ** 2 > 2.6 || od_off[1] * (vx || 0) + od_off[2] * (vy || 0) <= 0)
		od_zg_door = null
	else
		var/ax = od_off[1] - (info ? info[3] : 0)
		var/ay = od_off[2] - (info ? info[4] : 0)
		var/dist = sqrt(ax * ax + ay * ay)
		if(dist > 0.05)
			vx = ax / dist * speed
			vy = ay / dist * speed
			od_aimed = TRUE
#endif
	if(info && !od_aimed)
		if(!vx)
			vx = od_zerog_lane(info[3], speed)
		if(!vy)
			vy = od_zerog_lane(info[4], speed)
	var/moving = info && (info[1] || info[2])
	if(od_zg_key == direct)
		if(moving && vx == od_zg_vx && vy == od_zg_vy)
			return TRUE
		// Against a block: again after a step's time (an airlock it bumped opens)
		if(!moving && world.time < od_zg_retry)
			return FALSE
	// A walk takes over from tg's drift (as a jetpack step does)
	if(drift_handler)
		QDEL_NULL(drift_handler)
	od_zg_key = direct
	od_zg_runon = 0
	od_zg_dir = way
	od_zg_speed = speed
	od_zg_vx = vx
	od_zg_vy = vy
	od_zg_retry = world.time + cached_multiplicative_slowdown
	setDir(way)
	if(!od_drift(src, vx, vy))
		od_zg_key = 0
		return FALSE
	return TRUE

/// End of SSinput's keyLoop for this tick: a zero-g walk with no key this tick is let go
/atom/movable/proc/od_zerog_keyloop_end()
	return

/mob/od_zerog_keyloop_end()
	if(od_zg_key && od_zg_tick != world.time)
		od_zerog_release()

/// The key was let go (or another key, or gravity): tg's newtonian_move decides: something to hold: it stops where
/// it is; else tg's drift the way it walked
/mob/proc/od_zerog_release()
	var/way = od_zg_dir
	od_zg_key = od_zg_dir = 0
	od_zg_vx = od_zg_vy = 0
	od_zg_door = null
	if(drift_handler || !od_drift_info(src))
		return
	if(!way || !newtonian_move(dir2angle(way)))
		od_drift_stop(src)
		// The run-on can enter a tile with nothing to hold: tg drifts from there
		od_zg_runon = way
		od_zg_runon_end = world.time + 3 * world.tick_lag

/// The walk's centre crossed into the next tile: tg's checks of a step there
/mob/od_drift_step(turf/T, Dir)
	if(!od_zg_key)
		. = ..()
		var/way = od_zg_runon
		if(way && world.time > od_zg_runon_end)
			way = od_zg_runon = 0
		if(. && way && !QDELETED(src) && !drift_handler && !has_gravity())
			od_zg_runon = 0
			newtonian_move(dir2angle(way))
		return
	// No key for more than a tick (keyLoop not run: another focus)
	if(world.time - od_zg_tick > 2 * world.tick_lag)
		od_zerog_release()
		return ..()
	var/old_dir = dir
	var/atom/old_loc = loc
	inertia_moving = TRUE
	. = Move(T, Dir, DELAY_TO_GLIDE_SIZE(10 / od_zg_speed))
	if(QDELETED(src))
		return
	inertia_moving = FALSE
	if(!od_zg_key)
		return
	setDir(od_zg_dir)
	if(!.)
		return
#ifdef OPENDREAM_SHUTTLES
	// Off a ship's grid (let go of the hull): the way in the host's frame
	if(old_loc && old_loc.z != z)
		od_zg_dir = od_frame_dir(od_zg_dir, old_loc.z, z)
		od_zg_key = od_zg_dir
		setDir(od_zg_dir)
#endif
	SEND_SIGNAL(src, COMSIG_MOB_CLIENT_MOVED, od_zg_dir, old_dir, old_loc)
	if(has_gravity())
		// Into gravity: on to the tile's centre, the next key steps from there
		var/list/info = od_drift_info(src)
		od_zg_key = od_zg_dir = 0
		od_drift_stop(src, TRUE)
		if(client && info)
			// In the tick it gets there (rounded up it waited a tick at the centre: still frames at 240 fps)
			client.move_delay = world.time + FLOOR(sqrt(info[3] ** 2 + info[4] ** 2) * 10 / od_zg_speed, world.tick_lag)
		return
	if(!Process_Spacemove(od_zg_dir))
		// Nothing to hold here: tg's drift from this tile
		var/way = od_zg_dir
		od_zg_key = od_zg_dir = 0
		if(!newtonian_move(dir2angle(way)))
			od_drift_stop(src)

#endif
