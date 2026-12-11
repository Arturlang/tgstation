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

/// A moving hull over an anchored thing (it can only be in space or on ground): lattices and catwalks break (the
/// user: "lattices and catwalks should get destroyed")
/datum/od_grid/tg/run_over(atom/movable/M, speed)
	if(istype(M, /obj/structure/lattice) && !QDELETED(M))
		qdel(M)

/// The flying shuttle whose hull is next to (or at) A's turf, else null. hull: set to that hull turf.
/proc/od_hull_near(atom/movable/A, list/hull_out)
	var/turf/here = get_turf(A)
	if(!here)
		return null
	for(var/key in GLOB.od_ship_levels)
		var/datum/od_ship/S = GLOB.od_ship_levels[key]
		if(!S.flying || S.grid?.host_z != here.z)
			continue
		for(var/turf/T in range(1, here))
			var/turf/hull = S.grid.get_ship_turf(T)
			if(hull && !isspaceturf(hull))
				hull_out?.Add(hull)
				return S

/// Next to a flying hull a thing in space can push off it, as off a wall
/atom/movable/handle_spacemove_grabbing()
	. = ..()
	if(. || !length(GLOB.od_ship_levels))
		return
	return !!od_hull_near(src)

/// Mobs push off a backup atom; a hull turf next to them is one
/mob/get_spacemove_backup(moving_direction, continuous_move, include_floors = FALSE)
	. = ..()
	if(. || !length(GLOB.od_ship_levels))
		return
	var/list/hull = list()
	if(od_hull_near(src, hull))
		return hull[1]

/mob/living/verb/od_hold_hull()
	set name = "Hold onto Hull"
	set category = "IC"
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
	for(var/key in GLOB.od_ship_levels)
		var/datum/od_ship/S = GLOB.od_ship_levels[key]
		if(S.grid?.detach(src))
			to_chat(src, span_notice("You let go of the hull of [S.port]."))
			return

#undef OD_HULL_KNOCKDOWN_SPEED
#undef OD_HULL_HURT_SPEED

#endif
