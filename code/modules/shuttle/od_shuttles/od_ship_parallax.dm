// OD SHUTTLES (OpenDream only): space parallax for the riders of a flying shuttle (SHUTTLE-11). tg scrolls parallax
// by the viewer's turf; a rider's turf on the shuttle's level does not change while the shuttle flies, so the stars
// stood still. Here the layers move by the shuttle's motion in the world each tick, and the parallax home has
// OpenDream's OD_MAP_TURN flag: the client turns it with the world map on the screen (Ship up camera on a turned
// shuttle: the stars turn with the station; World up: they keep their angle). Offsets are kept in world terms.
#ifdef OPENDREAM_SHUTTLES

/atom/movable/screen/parallax_home/Initialize(mapload, datum/hud/hud_owner, client/owner, submap = null)
	. = ..()
	appearance_flags |= OD_MAP_TURN

/// Moves a parallax home's layers as tg does for a viewer move of (dx, dy) tiles, in world terms
/atom/movable/screen/parallax_home/proc/od_shift(dx, dy)
	for(var/atom/movable/screen/parallax_layer/layer as anything in parallax_layers)
		if(layer.absolute)
			continue
		var/change_x = dx * layer.speed
		var/change_y = dy * layer.speed
		var/old_x = layer.offset_x
		var/old_y = layer.offset_y
		if(old_x - change_x > 240)
			layer.offset_x -= 480
		else if(old_x - change_x < -240)
			layer.offset_x += 480
		if(old_y - change_y > 240)
			layer.offset_y -= 480
		else if(old_y - change_y < -240)
			layer.offset_y += 480
		layer.offset_x -= change_x
		layer.offset_y -= change_y
		layer.pixel_w = round(layer.offset_x, 1)
		layer.pixel_z = round(layer.offset_y, 1)

/// Each tick while the shuttle flies: the riders' parallax moves by the shuttle's motion
/datum/od_ship/proc/od_parallax_loop()
	set waitfor = FALSE
	var/last_x = grid?.x
	var/last_y = grid?.y
	while(flying && grid && !QDELETED(src))
		sleep(world.tick_lag)
		if(!flying || !grid)
			return
		var/dx = grid.x - last_x
		var/dy = grid.y - last_y
		last_x = grid.x
		last_y = grid.y
		if(!dx && !dy)
			continue
		for(var/client/C as anything in GLOB.clients)
			for(var/atom/movable/screen/parallax_home/home as anything in C.parallax_instances)
				var/turf/T = get_turf(home.perspective)
				if(T?.z == grid.ship_z)
					home.od_shift(dx, dy)

#endif
