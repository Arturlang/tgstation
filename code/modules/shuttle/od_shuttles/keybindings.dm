// OD SHUTTLES (OpenDream only): keys of manual flight. Defaults as SS14 (Q/E turn, Space brake). Thrust and strafe
// are the movement keys and also the four bindings below (unbound by default, so they do not take the movement keys).
// tg leaves a new binding unbound when its default key has another binding already (Q drop, E equip, Space throw
// mode): the pilot then uses the default keys of the binding (/datum/od_pilot/proc/keys_of). While a pilot flies,
// the bindings that share these keys (drop, equip, throw mode, combat mode, swap hands) do nothing.
#ifdef OPENDREAM_SHUTTLES

/datum/keybinding/od_shuttle
	category = CATEGORY_MOVEMENT
	weight = WEIGHT_HIGHEST

/datum/keybinding/od_shuttle/forward
	hotkey_keys = list(UNBOUND_KEY)
	name = "od_shuttle_forward"
	full_name = "Shuttle: thrust forward"
	description = "Manual shuttle flight: thrust forward (the movement key north does it too)"
	keybind_signal = COMSIG_KB_OD_SHUTTLE_FORWARD_DOWN

/datum/keybinding/od_shuttle/back
	hotkey_keys = list(UNBOUND_KEY)
	name = "od_shuttle_back"
	full_name = "Shuttle: thrust back"
	description = "Manual shuttle flight: thrust back (the movement key south does it too)"
	keybind_signal = COMSIG_KB_OD_SHUTTLE_BACK_DOWN

/datum/keybinding/od_shuttle/strafe_left
	hotkey_keys = list(UNBOUND_KEY)
	name = "od_shuttle_strafe_left"
	full_name = "Shuttle: strafe left"
	description = "Manual shuttle flight: strafe left (the movement key west does it too)"
	keybind_signal = COMSIG_KB_OD_SHUTTLE_STRAFE_LEFT_DOWN

/datum/keybinding/od_shuttle/strafe_right
	hotkey_keys = list(UNBOUND_KEY)
	name = "od_shuttle_strafe_right"
	full_name = "Shuttle: strafe right"
	description = "Manual shuttle flight: strafe right (the movement key east does it too)"
	keybind_signal = COMSIG_KB_OD_SHUTTLE_STRAFE_RIGHT_DOWN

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
