SUBSYSTEM_DEF(lighting)
	name = "Lighting"
	dependencies = list(
		/datum/controller/subsystem/atoms,
		/datum/controller/subsystem/mapping,
	)
	wait = 1
	ss_flags = SS_TICKER
	var/static/list/sources_queue = list() // List of lighting sources queued for update.
	var/static/list/corners_queue = list() // List of lighting corners queued for update.
	var/static/list/objects_queue = list() // List of lighting objects queued for update.
	var/static/list/current_sources = list()
#ifdef VISUALIZE_LIGHT_UPDATES
	var/allow_duped_values = FALSE
	var/allow_duped_corners = FALSE
#endif

/datum/controller/subsystem/lighting/stat_entry(msg)
	msg = "\n  Sources:[length(sources_queue)]|Corners:[length(corners_queue)]|Objects:[length(objects_queue)]"
	return ..()


/datum/controller/subsystem/lighting/Initialize()
#ifdef OPENDREAM_ENGINE_LIGHTING
	od_light_read_mode()
#endif
	if(!initialized)
		create_all_lighting_objects()
		initialized = TRUE

	fire(FALSE, TRUE)

	return SS_INIT_SUCCESS


/datum/controller/subsystem/lighting/proc/create_all_lighting_objects()
	for(var/area/area as anything in GLOB.areas)
		if(!area.static_lighting)
			continue
		for (var/list/zlevel_turfs as anything in area.get_zlevel_turf_lists())
			for(var/turf/area_turf as anything in zlevel_turfs)
				if(area_turf.space_lit)
					continue
				var/atom/movable/lighting_object/existing_object = area_turf.lighting_object
				if(!QDELETED(existing_object) && existing_object.affected_turf == area_turf)
					continue
				NEW_LIGHTING_OBJECT(area_turf)
			CHECK_TICK
		CHECK_TICK

#ifdef OPENDREAM_ENGINE_LIGHTING
/// Levels told their lighting plane (od_light_plane with z): the offsets change when levels are added
GLOBAL_VAR_INIT(od_light_planes_maxz, 0)

/// OD: the engine draws each level's light on its offset LIGHTING_PLANE, under what tg puts at LIGHTING_PRIMARY_LAYER
/datum/controller/subsystem/lighting/proc/od_set_light_planes()
	if(!GLOB.od_light_planes_maxz)
		// A player with engine lighting on does not see tg's own light objects: lighting objects, overlay light images
		od_light_hide(LIGHTING_ICON)
		for(var/overlay_icon in list('icons/effects/light_overlays/light_32.dmi', 'icons/effects/light_overlays/light_64.dmi',
			'icons/effects/light_overlays/light_96.dmi', 'icons/effects/light_overlays/light_128.dmi',
			'icons/effects/light_overlays/light_160.dmi', 'icons/effects/light_overlays/light_192.dmi',
			'icons/effects/light_overlays/light_224.dmi', 'icons/effects/light_overlays/light_256.dmi',
			'icons/effects/light_overlays/light_288.dmi', 'icons/effects/light_overlays/light_320.dmi',
			'icons/effects/light_overlays/light_352.dmi', 'icons/effects/light_overlays/light_cone.dmi'))
			od_light_hide(overlay_icon)
		// The engine draws tg's cone round the holder of a directional light (light_overlay.dm's cone underlay)
		od_light_cone('icons/effects/light_overlays/light_cone.dmi')
	// A level being added is in world.maxz before SSmapping has its plane offset (add_new_zlevel): only the levels
	// SSmapping knows; the rest at a later fire (maxz differs then)
	var/known = min(world.maxz, length(SSmapping.z_level_to_plane_offset))
	GLOB.od_light_planes_maxz = known
	od_light_plane(LIGHTING_PLANE, 0.01, INVISIBILITY_LIGHTING)
	// Moving lights (overlay lights) on the overlay light plane, as their images were
	od_light_plane(O_LIGHTING_VISUAL_PLANE, 0, 0, null, TRUE)
	for(var/z in 1 to known)
		od_light_plane(GET_NEW_PLANE(LIGHTING_PLANE, GET_Z_PLANE_OFFSET(z)), 0.01, INVISIBILITY_LIGHTING, z)
		od_light_plane(GET_NEW_PLANE(O_LIGHTING_VISUAL_PLANE, GET_Z_PLANE_OFFSET(z)), 0, 0, z, TRUE)
#endif

/datum/controller/subsystem/lighting/fire(resumed, init_tick_checks)
	MC_SPLIT_TICK_INIT(3)
	if(!init_tick_checks)
		MC_SPLIT_TICK
#ifdef OPENDREAM_ENGINE_LIGHTING
	if(GLOB.od_light_planes_maxz != world.maxz)
		od_set_light_planes()
#endif

	if(!resumed)
		current_sources = sources_queue
		sources_queue = list()

	// UPDATE SOURCE QUEUE
	var/i = 0
	// something something cache locally for sonic speed
	var/list/queue = current_sources
	while(i < length(queue)) //we don't use for loop here because i cannot be changed during an iteration
		i += 1

		var/datum/light_source/L = queue[i]
		L.update_corners()
		if(!QDELETED(L))
			L.needs_update = LIGHTING_NO_UPDATE
		else
			i -= 1 // update_corners() has removed L from the list, move back so we don't overflow or skip the next element

		// We unroll TICK_CHECK here so we can clear out the queue to ensure any removals/additions when sleeping don't fuck us
		if(init_tick_checks)
			if(!TICK_CHECK)
				continue
			queue.Cut(1, i + 1)
			i = 0
			stoplag()
		else if(MC_TICK_CHECK)
			break
	if(i)
		queue.Cut(1, i + 1)
		i = 0

	if(!init_tick_checks)
		MC_SPLIT_TICK

	// UPDATE CORNERS QUEUE
	queue = corners_queue
	while(i < length(queue)) //we don't use for loop here because i cannot be changed during an iteration
		i += 1

		var/datum/lighting_corner/C = queue[i]
		C.needs_update = FALSE //update_objects() can call qdel if the corner is storing no data
		C.update_objects()

		// We unroll TICK_CHECK here so we can clear out the queue to ensure any removals/additions when sleeping don't fuck us
		if(init_tick_checks)
			if(!TICK_CHECK)
				continue
			queue.Cut(1, i + 1)
			i = 0
			stoplag()
		else if(MC_TICK_CHECK)
			break
	if(i)
		queue.Cut(1, i+1)
		i = 0

	if(!init_tick_checks)
		MC_SPLIT_TICK

	// UPDATE OBJECTS QUEUE
	queue = objects_queue
	while(i < length(queue)) //we don't use for loop here because i cannot be changed during an iteration
		i += 1

		var/atom/movable/lighting_object/O = queue[i]
		if(QDELETED(O))
			continue
		O.update()
		O.needs_update = FALSE

		// We unroll TICK_CHECK here so we can clear out the queue to ensure any removals/additions when sleeping don't fuck us
		if(init_tick_checks)
			if(!TICK_CHECK)
				continue
			queue.Cut(1, i + 1)
			i = 0
			stoplag()
		else if(MC_TICK_CHECK)
			break
	if(i)
		queue.Cut(1, i + 1)


/datum/controller/subsystem/lighting/Recover()
	initialized = SSlighting.initialized
	..()

/// Takes a list of turfs in, and sets up static lighting for them as needed.
/// Exactly what it says on the tin.
/datum/controller/subsystem/lighting/proc/setup_static_lighting_if_needed(list/turfs)
	for(var/turf/unlit as anything in turfs)
		if(unlit.space_lit)
			continue
		var/area/loc_area = unlit.loc
		if(loc_area.static_lighting)
			unlit.lighting_build_overlay()
