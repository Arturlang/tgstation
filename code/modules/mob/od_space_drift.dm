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

/// Tiles a second of tg's loop at this force: a tile each get_loop_delay, rounded to a tick as the loop does
/datum/drift_handler/proc/od_speed()
	var/delay = max(round(get_loop_delay(parent), world.tick_lag), world.tick_lag)
	return 10 / delay

/// Gives the engine the drift's velocity
/datum/drift_handler/proc/od_push()
	if(QDELETED(src) || QDELETED(parent))
		return
	var/speed = od_speed()
	od_started = TRUE
	if(!od_drift(parent, sin(od_angle) * speed, cos(od_angle) * speed))
		qdel(src)

/// tg's newtonian_impulse: a new impulse replaces the drift, unless it is weaker and the same way
/datum/drift_handler/proc/od_impulse(inertia_angle, additional_force, controlled_cap)
	var/new_force = clamp(additional_force / parent.inertia_force_weight, 0, controlled_cap)
	if(new_force < drift_force && od_angle == inertia_angle)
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
	if(!handler || drift_handler != handler || QDELETED(handler))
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

#endif
