// OD SHUTTLES (OpenDream only, define OPENDREAM_SHUTTLES in code/_compile_options.dm): shared defines.
#ifdef OPENDREAM_SHUTTLES

/// Shuttle mode while it flies by hand (not docked, no transit)
#define SHUTTLE_OD_MANUAL "manual flight"
/// Time between the doors closing and the launch
#define OD_SHIP_LAUNCH_DELAY (1.5 SECONDS)

/// Keybinding signals of manual flight (sent to the mob)
#define COMSIG_KB_OD_SHUTTLE_TURN_LEFT_DOWN "keybinding_od_shuttle_turn_left_down"
#define COMSIG_KB_OD_SHUTTLE_TURN_RIGHT_DOWN "keybinding_od_shuttle_turn_right_down"
#define COMSIG_KB_OD_SHUTTLE_BRAKE_DOWN "keybinding_od_shuttle_brake_down"
#define COMSIG_KB_OD_SHUTTLE_DOCK_DOWN "keybinding_od_shuttle_dock_down"
#define COMSIG_KB_OD_SHUTTLE_LEAVE_DOWN "keybinding_od_shuttle_leave_down"
#define COMSIG_KB_OD_SHUTTLE_FORWARD_DOWN "keybinding_od_shuttle_forward_down"
#define COMSIG_KB_OD_SHUTTLE_BACK_DOWN "keybinding_od_shuttle_back_down"
#define COMSIG_KB_OD_SHUTTLE_STRAFE_LEFT_DOWN "keybinding_od_shuttle_strafe_left_down"
#define COMSIG_KB_OD_SHUTTLE_STRAFE_RIGHT_DOWN "keybinding_od_shuttle_strafe_right_down"

/// "z" of a shuttle's own level -> its /datum/od_ship, while it flies
GLOBAL_LIST_EMPTY(od_ship_levels)

#endif
