// OD engine lighting (OpenDream only): lights that animate on each client (od_light_anim). One description a light,
// sent when its state changes; no server work per tick. Only players with engine lighting and Light effects >
// Animated lights on see it (menu OpenDream). Light levels read by game code stay tg's (the base power).
#ifdef OPENDREAM_ENGINE_LIGHTING
// Atmos fires, bonfires and fireplaces flicker as fire (kept while unlit: it shows when they burn)
/obj/effect/hotspot/Initialize(mapload, starting_volume, starting_temperature)
	. = ..()
	od_light_anim(src, "fire", 1, 0.35)

/obj/structure/bonfire/Initialize(mapload)
	. = ..()
	od_light_anim(src, "fire", 0.8, 0.3)

/obj/structure/fireplace/Initialize(mapload)
	. = ..()
	od_light_anim(src, "fire", 0.8, 0.3)

// A fire alarm that is alerting pulses
/obj/machinery/firealarm/update_appearance(updates)
	. = ..()
	var/alerting = buildstage == FIRE_ALARM_BUILD_SECURED && (my_area?.fire || LAZYLEN(my_area?.active_firelocks)) && !(obj_flags & EMAGGED) && !(machine_stat & (BROKEN|NOPOWER))
	od_light_anim(src, alerting ? "pulse" : null, 1, 0.6)

// A tube in tg's flicker stutters; lights in a major emergency pulse slowly
/obj/machinery/light/update(trigger = TRUE)
	. = ..()
	if(flickering)
		od_light_anim(src, "failing", 1, 0.85)
	else if(major_emergency && on)
		od_light_anim(src, "pulse", 0.5, 0.35)
	else
		od_light_anim(src, null)
#endif
