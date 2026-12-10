// OD SHUTTLES (OpenDream only): the camera on board a flying shuttle (SHUTTLE-5). OpenDream has a client option in
// its OpenDream menu (window icon menu, or Ctrl+Shift+F11): "Shuttle camera", Ship up (default: the shuttle stays
// upright, the station turns) or World up (north stays up, the shuttle turns). Its entries are skin elements the game
// can winset: opendream_shuttlecam_ship / opendream_shuttlecam_world (is-checked=true picks one for the session,
// is-disabled=true locks it). Here: a key binding and a verb that toggle it. The user's own menu pick is saved by the
// client; a pick by these is for the session.
#ifdef OPENDREAM_SHUTTLES

#define COMSIG_KB_OD_SHUTTLE_CAMERA_DOWN "keybinding_od_shuttle_camera_down"

/datum/keybinding/od_shuttle/camera
	hotkey_keys = list(UNBOUND_KEY)
	name = "od_shuttle_camera"
	full_name = "Shuttle: camera ship up / world up"
	description = "On board a flying shuttle: keep the shuttle upright (the station turns) or north up (the shuttle turns)"
	keybind_signal = COMSIG_KB_OD_SHUTTLE_CAMERA_DOWN

/datum/keybinding/od_shuttle/camera/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	if(.)
		return
	od_toggle_shuttle_camera(user)
	return TRUE

/client/verb/od_shuttle_camera()
	set name = "Shuttle Camera"
	set category = "OOC"
	set desc = "On board a flying shuttle: ship up or world up"
	od_toggle_shuttle_camera(src)

/proc/od_toggle_shuttle_camera(client/user)
	if(!user)
		return
	var/world_up = winget(user, "opendream_shuttlecam_world", "is-checked") == "true"
	winset(user, "opendream_shuttlecam_[world_up ? "ship" : "world"]", "is-checked=true")
	to_chat(user, span_notice("Shuttle camera: [world_up ? "ship up (the shuttle stays upright)" : "world up (north stays up)"]."))

#undef COMSIG_KB_OD_SHUTTLE_CAMERA_DOWN

#endif
