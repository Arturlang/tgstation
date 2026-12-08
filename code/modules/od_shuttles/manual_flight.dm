// OD SHUTTLES (OpenDream only): a pilot at a shuttle's own console flies it by hand.
// Alt-click the console (or its "Manual Flight" verb): the pilot's movement keys then thrust (forward/back) and strafe
// (left/right) in the shuttle's frame, the od_shuttle keybindings turn, brake, dock/undock and leave. A readout on the
// screen shows speed, heading and the dock state. Moving away, falling down or the leave key ends it.
#ifdef OPENDREAM_SHUTTLES

/// The mobile port this console can fly by hand: its own shuttle, the console on board
/obj/machinery/computer/shuttle/proc/od_flight_port()
	var/obj/docking_port/mobile/port = SSshuttle.getShuttle(shuttleId)
	if(!port || port == SSshuttle.emergency || istype(port, /obj/docking_port/mobile/arrivals))
		return null
	if(SSshuttle.get_containing_shuttle(src) != port)
		return null
	return port

/obj/machinery/computer/shuttle/click_alt(mob/user)
	if(!od_flight_port())
		return ..()
	od_toggle_flight(user)
	return CLICK_ACTION_SUCCESS

/obj/machinery/computer/shuttle/verb/od_manual_flight()
	set name = "Manual Flight"
	set category = "Object"
	set src in view(1)
	od_toggle_flight(usr)

/obj/machinery/computer/shuttle/proc/od_toggle_flight(mob/living/user)
	if(istype(user?.focus, /datum/od_pilot))
		var/datum/od_pilot/flying = user.focus
		flying.stop()
		return
	var/obj/docking_port/mobile/port = od_flight_port()
	if(!port)
		to_chat(user, span_warning("This console cannot fly its shuttle by hand."))
		return
	if(!isliving(user) || !user.client || !user.Adjacent(src) || user.incapacitated)
		return
	if(!allowed(user))
		to_chat(user, span_warning("Access denied."))
		return
	var/datum/od_ship/ship = port.get_od_ship()
	// A pilot whose mob lost the controls (a new login sets its focus back) or is this user: that one ends
	if(ship.pilot && (ship.pilot.pilot?.focus != ship.pilot || ship.pilot.pilot == user))
		ship.pilot.stop()
	if(ship.pilot)
		to_chat(user, span_warning("[ship.pilot.pilot] flies this shuttle now."))
		return
	if(!ship.flying && port.mode != SHUTTLE_IDLE)
		to_chat(user, span_warning("The shuttle is busy."))
		return
	var/datum/od_pilot/pilot = new(user, src, ship)
	pilot.start()

/atom/movable/screen/text/od_flight_readout
	screen_loc = "WEST+1,NORTH-3"
	maptext_width = 480
	maptext_height = 96

/datum/od_pilot
	var/mob/living/pilot
	var/obj/machinery/computer/shuttle/console
	var/datum/od_ship/ship
	var/turn_left = FALSE
	var/turn_right = FALSE
	var/brake = FALSE
	var/atom/movable/screen/text/od_flight_readout/readout
	var/next_readout = 0

/datum/od_pilot/New(mob/living/pilot, obj/machinery/computer/shuttle/console, datum/od_ship/ship)
	src.pilot = pilot
	src.console = console
	src.ship = ship

/datum/od_pilot/Destroy(force)
	stop()
	return ..()

/datum/od_pilot/proc/start()
	ship.pilot = src
	pilot.focus = src // Movement keys come here (keyLoop), the mob does not walk
	RegisterSignal(pilot, COMSIG_KB_OD_SHUTTLE_TURN_LEFT_DOWN, PROC_REF(turn_left_down))
	RegisterSignal(pilot, DEACTIVATE_KEYBIND(COMSIG_KB_OD_SHUTTLE_TURN_LEFT_DOWN), PROC_REF(turn_left_up))
	RegisterSignal(pilot, COMSIG_KB_OD_SHUTTLE_TURN_RIGHT_DOWN, PROC_REF(turn_right_down))
	RegisterSignal(pilot, DEACTIVATE_KEYBIND(COMSIG_KB_OD_SHUTTLE_TURN_RIGHT_DOWN), PROC_REF(turn_right_up))
	RegisterSignal(pilot, COMSIG_KB_OD_SHUTTLE_BRAKE_DOWN, PROC_REF(brake_down))
	RegisterSignal(pilot, DEACTIVATE_KEYBIND(COMSIG_KB_OD_SHUTTLE_BRAKE_DOWN), PROC_REF(brake_up))
	RegisterSignal(pilot, COMSIG_KB_OD_SHUTTLE_DOCK_DOWN, PROC_REF(dock_key))
	RegisterSignal(pilot, COMSIG_KB_OD_SHUTTLE_LEAVE_DOWN, PROC_REF(leave_key))
	// The bindings that share the default keys do nothing while flying
	RegisterSignals(pilot, list(COMSIG_KB_MOB_DROPITEM_DOWN, COMSIG_KB_HUMAN_QUICKEQUIP_DOWN, COMSIG_KB_LIVING_HOLDTHROWMODE_DOWN, COMSIG_KB_LIVING_TOGGLE_COMBAT_DOWN, COMSIG_KB_MOB_SWAPHANDSROW_DOWN), PROC_REF(block_key))
	RegisterSignals(pilot, list(COMSIG_QDELETING, COMSIG_MOB_LOGOUT), PROC_REF(stop))
	RegisterSignal(console, COMSIG_QDELETING, PROC_REF(stop))
	readout = new
	pilot.client.screen += readout
	update_readout()
	to_chat(pilot, span_notice("You take the controls of [ship.port]. [keys_text()]"))

/datum/od_pilot/proc/stop()
	SIGNAL_HANDLER
	if(!pilot)
		return
	if(ship?.flying && !ship.docking_at)
		ship.grid.set_input()
	if(ship?.pilot == src)
		ship.pilot = null
	UnregisterSignal(pilot, list(COMSIG_KB_OD_SHUTTLE_TURN_LEFT_DOWN, DEACTIVATE_KEYBIND(COMSIG_KB_OD_SHUTTLE_TURN_LEFT_DOWN), COMSIG_KB_OD_SHUTTLE_TURN_RIGHT_DOWN, DEACTIVATE_KEYBIND(COMSIG_KB_OD_SHUTTLE_TURN_RIGHT_DOWN), COMSIG_KB_OD_SHUTTLE_BRAKE_DOWN, DEACTIVATE_KEYBIND(COMSIG_KB_OD_SHUTTLE_BRAKE_DOWN), COMSIG_KB_OD_SHUTTLE_DOCK_DOWN, COMSIG_KB_OD_SHUTTLE_LEAVE_DOWN, COMSIG_KB_MOB_DROPITEM_DOWN, COMSIG_KB_HUMAN_QUICKEQUIP_DOWN, COMSIG_KB_LIVING_HOLDTHROWMODE_DOWN, COMSIG_KB_LIVING_TOGGLE_COMBAT_DOWN, COMSIG_KB_MOB_SWAPHANDSROW_DOWN, COMSIG_QDELETING, COMSIG_MOB_LOGOUT))
	if(console)
		UnregisterSignal(console, COMSIG_QDELETING)
	if(pilot.focus == src)
		pilot.focus = pilot
	pilot.client?.screen -= readout
	QDEL_NULL(readout)
	to_chat(pilot, span_notice("You leave the controls."))
	pilot = null
	console = null
	ship = null

/datum/od_pilot/proc/block_key(datum/source)
	SIGNAL_HANDLER
	return COMSIG_KB_ACTIVATED

/datum/od_pilot/proc/turn_left_down(datum/source)
	SIGNAL_HANDLER
	turn_left = TRUE
	return COMSIG_KB_ACTIVATED

/datum/od_pilot/proc/turn_left_up(datum/source)
	SIGNAL_HANDLER
	turn_left = FALSE

/datum/od_pilot/proc/turn_right_down(datum/source)
	SIGNAL_HANDLER
	turn_right = TRUE
	return COMSIG_KB_ACTIVATED

/datum/od_pilot/proc/turn_right_up(datum/source)
	SIGNAL_HANDLER
	turn_right = FALSE

/datum/od_pilot/proc/brake_down(datum/source)
	SIGNAL_HANDLER
	brake = TRUE
	return COMSIG_KB_ACTIVATED

/datum/od_pilot/proc/brake_up(datum/source)
	SIGNAL_HANDLER
	brake = FALSE

/datum/od_pilot/proc/dock_key(datum/source)
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, PROC_REF(dock_or_undock))
	return COMSIG_KB_ACTIVATED

/datum/od_pilot/proc/leave_key(datum/source)
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, PROC_REF(stop))
	return COMSIG_KB_ACTIVATED

/datum/od_pilot/proc/dock_or_undock()
	if(!ship)
		return
	var/problem
	if(ship.flying)
		var/list/choice = ship.dock_choice()
		var/obj/docking_port/stationary/S = choice[1]
		problem = S ? ship.dock_at(S, pilot) : "Cannot dock: [choice[2]]."
	else
		problem = ship.launch(pilot)
	if(problem)
		to_chat(pilot, span_warning(problem))
	update_readout()

/datum/od_pilot/key_down(key, client/user, full_key)
	..()

/// Each tick (SSinput): the held movement keys and turn/brake keys go to the shuttle
/datum/od_pilot/keyLoop(client/user)
	if(!pilot || pilot.client != user)
		return FALSE
	if(QDELETED(console) || pilot.incapacitated || pilot.z != console.z || get_dist(pilot, console) > 1)
		stop()
		return FALSE
	if(ship.flying && !ship.docking_at)
		var/dir = user.intended_direction
		var/forward = ((dir & NORTH) ? 1 : 0) - ((dir & SOUTH) ? 1 : 0)
		var/strafe = ((dir & EAST) ? 1 : 0) - ((dir & WEST) ? 1 : 0)
		var/turn = (turn_left ? 1 : 0) - (turn_right ? 1 : 0)
		ship.grid.set_input(forward, strafe, turn, brake ? 1 : 0)
	if(world.time >= next_readout)
		update_readout()
	return FALSE

/// The first key of a binding, for the help line
/datum/od_pilot/proc/key_of(binding)
	var/list/keys = pilot?.client?.prefs?.key_bindings[binding]
	return length(keys) ? keys[1] : "unbound"

/datum/od_pilot/proc/keys_text()
	return "Movement keys: thrust and strafe; [key_of("od_shuttle_turn_left")]/[key_of("od_shuttle_turn_right")]: turn; [key_of("od_shuttle_brake")]: brake; [key_of("od_shuttle_dock")]: dock/undock; [key_of("od_shuttle_leave")]: leave."

/datum/od_pilot/proc/update_readout()
	next_readout = world.time + 2
	if(!readout || !ship)
		return
	var/datum/od_grid/tg/grid = ship.grid
	var/state
	var/motion = ""
	var/dock_text = ""
	if(ship.launching)
		state = "undocking"
	else if(ship.docking_at)
		state = "docking at [ship.docking_at.name]"
	else if(ship.flying)
		state = "flying"
		var/heading = round(SIMPLIFY_DEGREES(-grid.angle))
		motion = " | speed [round(grid.speed, 0.1)] tiles/s | heading [heading]"
		var/list/choice = ship.dock_choice()
		dock_text = "<br>can dock: [choice[2]]"
	else
		var/obj/docking_port/stationary/S = ship.port.get_docked()
		state = "docked at [S ? S.name : "?"]"
	readout.maptext = MAPTEXT("<span style='color:#9fdfff'>[ship.port.name]: manual flight<br>[state][motion][dock_text]<br>[keys_text()]</span>")

#endif
