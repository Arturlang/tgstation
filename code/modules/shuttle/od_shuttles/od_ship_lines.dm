// OD SHUTTLES: lines across the hull of a flying shuttle (SHUTTLE-10). A flying shuttle's turfs are on its own z-level
// and turned with it. OpenDream gives world forms of the line builtins (get_step_world(), get_step_towards_world(),
// locate_world(), get_offset_world(); get_dir() of two levels is in the first atom's frame). can_see(), get_line(),
// throws and projectiles use them under this flag. A thing that moves in its level's frame turns by the difference of
// the two frames when it changes level, so its path stays straight in the world (ship speed is not added).
#ifdef OPENDREAM_SHUTTLES

/// The angle of level z's frame in the world, degrees counterclockwise (a flying shuttle's angle, else 0)
/proc/od_frame_angle(z)
	var/datum/od_ship/ship = GLOB.od_ship_levels["[z]"]
	if(!ship?.flying || !ship.grid)
		return 0
	return ship.grid.angle

/// tg's clockwise-from-north angle a in level from_z's frame, as an angle in level to_z's frame
/proc/od_frame_turn(a, from_z, to_z)
	return SIMPLIFY_DEGREES(a - od_frame_angle(from_z) + od_frame_angle(to_z))

/// dir in level from_z's frame as the nearest dir in level to_z's frame
/proc/od_frame_dir(dir, from_z, to_z)
	if(!dir || from_z == to_z)
		return dir
	return angle2dir(od_frame_turn(dir2angle(dir), from_z, to_z))

/// A thrown thing changed level: its dirs are the new frame's; no more side steps (they were for the old line)
/datum/thrownthing
	var/od_last_z = 0

/datum/thrownthing/proc/od_check_frame()
	if(QDELETED(thrownthing)) // Gone during the throw (an explosion)
		return
	var/z = thrownthing.z
	if(!od_last_z || od_last_z == z)
		od_last_z = z
		return
	init_dir = od_frame_dir(init_dir, od_last_z, z)
	dx = od_frame_dir(dx, od_last_z, z)
	dy = od_frame_dir(dy, od_last_z, z)
	diagonals_first = TRUE
	od_last_z = z

/// A projectile changed level: its heading and its entry point in the new turf turn into the new frame (the next
/// loop of process_movement() starts from the entry point)
/obj/projectile/proc/od_frame_changed(from_z)
	var/da = od_frame_angle(from_z) - od_frame_angle(z)
	if(!da)
		return
	var/c = cos(da)
	var/s = sin(da)
	var/ex = entry_x
	entry_x = ex * c - entry_y * s
	entry_y = ex * s + entry_y * c
	set_angle(od_frame_turn(angle, from_z, z))

#endif
