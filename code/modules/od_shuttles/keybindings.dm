// OD SHUTTLES (OpenDream only): keys of manual flight. Thrust and strafe are the movement keys (North/South/East/
// West bindings); these are the rest. Defaults as SS14 (Q/E turn, Space brake); while a pilot flies, the bindings
// that share these keys (drop, equip, throw mode, combat mode, swap hands) do nothing.
#ifdef OPENDREAM_SHUTTLES

/datum/keybinding/od_shuttle
	category = CATEGORY_MOVEMENT
	weight = WEIGHT_HIGHEST

/datum/keybinding/od_shuttle/turn_left
	hotkey_keys = list("Q")
	name = "od_shuttle_turn_left"
	full_name = "Shuttle: turn left"
	description = "Manual shuttle flight: turn counterclockwise"
	keybind_signal = COMSIG_KB_OD_SHUTTLE_TURN_LEFT_DOWN

/datum/keybinding/od_shuttle/turn_right
	hotkey_keys = list("E")
	name = "od_shuttle_turn_right"
	full_name = "Shuttle: turn right"
	description = "Manual shuttle flight: turn clockwise"
	keybind_signal = COMSIG_KB_OD_SHUTTLE_TURN_RIGHT_DOWN

/datum/keybinding/od_shuttle/brake
	hotkey_keys = list("Space")
	name = "od_shuttle_brake"
	full_name = "Shuttle: brake"
	description = "Manual shuttle flight: thrust against all motion"
	keybind_signal = COMSIG_KB_OD_SHUTTLE_BRAKE_DOWN

/datum/keybinding/od_shuttle/dock
	hotkey_keys = list("F")
	name = "od_shuttle_dock"
	full_name = "Shuttle: dock / undock"
	description = "Manual shuttle flight: undock, or dock at the port the console shows as ready"
	keybind_signal = COMSIG_KB_OD_SHUTTLE_DOCK_DOWN

/datum/keybinding/od_shuttle/leave
	hotkey_keys = list("X")
	name = "od_shuttle_leave"
	full_name = "Shuttle: leave the controls"
	description = "Manual shuttle flight: stop flying (the shuttle keeps its motion)"
	keybind_signal = COMSIG_KB_OD_SHUTTLE_LEAVE_DOWN

#endif
