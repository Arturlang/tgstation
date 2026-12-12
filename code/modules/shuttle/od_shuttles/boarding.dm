// OD SHUTTLES (OpenDream only): leaving, boarding and holding on to a flying shuttle.
// OpenDream does the places (SHUTTLE-4): a step off the hull goes to the station turf at that place, a step from the
// station onto a hull tile goes on board (slow hull only), a hull that flies over a loose thing bumps it ahead
// (bump_movable), and a thing that holds on (attach) is carried along (carry_movable). Here: what tg does with it.
#ifdef OPENDREAM_SHUTTLES

/// Hull speed (tiles a second) over which a bumped mob is knocked down (default, not decided)
#define OD_HULL_KNOCKDOWN_SPEED 1
/// Hull speed over which a bumped mob takes brute damage, 3 for each tile a second over it (default, not decided)
#define OD_HULL_HURT_SPEED 2

/datum/od_grid/tg/bump_movable(atom/movable/M, turf/T, speed)
	M.forceMove(T)
	if(!isliving(M))
		return
	var/mob/living/L = M
	if(speed > OD_HULL_KNOCKDOWN_SPEED)
		L.Knockdown(min(speed, 5) SECONDS)
		to_chat(L, span_userdanger("The hull of [ship?.port || "a shuttle"] slams into you!"))
	if(speed > OD_HULL_HURT_SPEED)
		L.apply_damage(3 * (speed - OD_HULL_HURT_SPEED), BRUTE)

/datum/od_grid/tg/carry_movable(atom/movable/M, turf/T)
	M.abstract_move(T)

/// A holder let go (detach, dock, knocked off): tg's drift at the hull's velocity, so tg's rules stop it (a wall or
/// lattice in reach, gravity) and a jetpack's keys and stabilisers act on it
/datum/od_grid/tg/let_go(atom/movable/M)
	if(QDELETED(M) || M.drift_handler || !od_engine_drifts(M))
		return
	if(M.Process_Spacemove(0, continuous_move = TRUE))
		od_drift_stop(M)
		return
	var/list/info = od_drift_info(M)
	if(!info || (!info[1] && !info[2]))
		return
	new /datum/drift_handler/od_carry(M, od_vector_angle(info[1], info[2]), TRUE)

/// A moving hull over an anchored thing (it can only be in space or on ground): lattices and catwalks break (the
/// user: "lattices and catwalks should get destroyed")
/datum/od_grid/tg/run_over(atom/movable/M, speed)
	if(istype(M, /obj/structure/lattice) && !QDELETED(M))
		qdel(M)

/// The flying shuttle whose hull is next to (or at) A's turf, else null. hull: set to that hull turf. still_only: a
/// moving or turning hull does not count (a drift beside it does not stop on it: it would be left behind)
/proc/od_hull_near(atom/movable/A, list/hull_out, still_only = FALSE)
	var/turf/here = get_turf(A)
	if(!here)
		return null
	for(var/key in GLOB.od_ship_levels)
		var/datum/od_ship/S = GLOB.od_ship_levels[key]
		if(!S.flying || S.grid?.host_z != here.z)
			continue
		if(still_only && (S.grid.speed > 0.1 || abs(S.grid.angular_velocity) > 0.5))
			continue
		for(var/turf/T in range(1, here))
			var/turf/hull = S.grid.get_ship_turf(T)
			if(hull && !isspaceturf(hull))
				hull_out?.Add(hull)
				return S

/// On a flying ship's level beside its hull (a mob that holds on: SHUTTLE-23): a hull turf in reach, else null
/proc/od_hull_beside(atom/movable/A)
	var/turf/here = get_turf(A)
	if(!here || !isspaceturf(here))
		return null
	var/datum/od_ship/S = GLOB.od_ship_levels["[here.z]"]
	if(!S?.flying)
		return null
	for(var/turf/T in range(1, here))
		if(!isspaceturf(T))
			return T

/// Next to a flying hull a thing in space can push off it, as off a wall
/atom/movable/handle_spacemove_grabbing()
	. = ..()
	if(. || !length(GLOB.od_ship_levels))
		return
	return !!(od_hull_near(src, null, TRUE) || od_hull_beside(src))

/// Mobs push off a backup atom; a hull turf next to them is one (and a floating mob holds on to it: SHUTTLE-17)
/mob/get_spacemove_backup(moving_direction, continuous_move, include_floors = FALSE)
	. = ..()
	if(!length(GLOB.od_ship_levels))
		return
	// range() sees across the hull: a moving ship's grille or window does not stop a drift beside it either
	if(. && continuous_move)
		var/atom/found = .
		var/datum/od_ship/across = found.z != z ? GLOB.od_ship_levels["[found.z]"] : null
		if(across?.flying && (across.grid.speed > 0.1 || abs(across.grid.angular_velocity) > 0.5))
			. = null
	if(.)
		return
	var/list/hull = list()
	// A drift beside a moving hull goes on (it let go: the hull's velocity, SHUTTLE-23); a key push off it still works
	var/datum/od_ship/S = od_hull_near(src, hull, continuous_move)
	if(S)
		// Off for now: the hold is by click only. Remove the comment to hold on at a push off the hull.
		//od_auto_hold(src, S)
		return hull[1]
	// Held on the ship's grid: the hull beside it, floor tiles too
	return od_hull_beside(src)

/// SHUTTLE-17/23: a living mob that floats (no gravity, not buckled, able to act) next to a slow hull holds on.
/// OpenDream puts it on the ship's grid beside the hull (hold_on_grid: turned and carried with the ship, its moves in
/// the ship's tiles); it lets go when it moves away from the hull, and drifts off with the hull's velocity added
/proc/od_auto_hold(mob/living/L, datum/od_ship/S)
	if(!istype(L) || !S?.grid || L.buckled || L.incapacitated || L.has_gravity())
		return FALSE
	if(L in S.grid.attached)
		return TRUE
	if(!S.grid.attach(L))
		return FALSE
	QDEL_NULL(L.drift_handler)
	return TRUE

/// Called each flight step for a mob next to the hull. Off for now: the hold is by click only.
/// Remove the comments to hold on when the hull passes by.
/datum/od_grid/tg/near_hull(mob/M, speed)
	return
	//if(ship)
	//	od_auto_hold(M, ship)

/// A click on a flying hull from next to it (in space) takes hold
/mob/living/ClickOn(atom/A, params)
	// The hull: its turf, or a dense thing on it (a window, a shut airlock)
	var/turf/od_hull = isturf(A) ? A : (A?.density ? get_turf(A) : null)
	if(length(GLOB.od_ship_levels) && od_hull && od_hull.z != z)
		var/datum/od_ship/S = GLOB.od_ship_levels["[od_hull.z]"]
		if(S?.flying && od_hull.Adjacent(src) && !(src in S.grid.attached) && od_auto_hold(src, S))
			to_chat(src, span_notice("You grab the hull of [S.port]."))
			return
	return ..()

// The verbs stay for debugging, hidden (the hold is automatic now)
/mob/living/verb/od_hold_hull()
	set name = "Hold onto Hull"
	set category = "IC"
	set hidden = TRUE
	var/datum/od_ship/S = od_hull_near(src)
	if(!S || incapacitated)
		to_chat(src, span_warning("There is no shuttle hull in reach."))
		return
	if(!S.grid.attach(src))
		to_chat(src, span_warning("[S.port] moves too fast to hold on to."))
		return
	QDEL_NULL(drift_handler)
	to_chat(src, span_notice("You hold on to the hull of [S.port]."))

/mob/living/verb/od_let_go_hull()
	set name = "Let Go of Hull"
	set category = "IC"
	set hidden = TRUE
	for(var/key in GLOB.od_ship_levels)
		var/datum/od_ship/S = GLOB.od_ship_levels[key]
		if(S.grid?.detach(src))
			to_chat(src, span_notice("You let go of the hull of [S.port]."))
			return

#undef OD_HULL_KNOCKDOWN_SPEED
#undef OD_HULL_HURT_SPEED

#endif
