// OD (OpenDream only): each player picks the rule their own picture is drawn by (menu OpenDream > SS14 vision, saved
// per player). The server's sight checks keep the server's rule (see OPENDREAM_SS14_VISION_PER_PLAYER).
#if defined(OPENDREAM_SS14_VISION_PER_PLAYER) && defined(OPENDREAM)
GLOBAL_VAR_INIT(od_sight_picks_allowed, od_sight_picture_choice(TRUE))
#endif
