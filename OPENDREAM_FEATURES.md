# OpenDream-only features on this branch

This branch holds /tg/station features that need the OpenDream engine. The one switch is the OpenDream compiler's
own define `OPENDREAM`: a build with OpenDream has them, a BYOND build has none, so the code base still compiles and
runs unchanged there. `code/_compile_options.dm` derives an internal macro per feature from it (do not define those
yourself). Opt-out for tests only: `--define OPENDREAM_NO_SHUTTLES`.
`od_fly.dme` is the same build with the map forced to MetaStation (the flight was tested on its mining shuttle).

Branch history: this branch was `od-shuttles` (hand-flown shuttles only). It was branched as `od-engine-features`
when more engine features were planned for it. `od-shuttles` stays as the shuttle-only state at that point.

## Done

### Hand-flown shuttles (internal macro `OPENDREAM_SHUTTLES`; opt-out `OPENDREAM_NO_SHUTTLES`)
Code: `code/modules/shuttle/od_shuttles/`. A shuttle undocks, is flown by hand with the movement keys, collides
with the station and other ships, and docks again. Radio works across the hull.

Boarding (`boarding.dm`, SHUTTLE-4; OpenDream does the places, the game decides what happens to the mob):
- Walk off and on: a step off the hull of a flying shuttle lands on the station turf at that place; a step from
  the station (or from space) onto a hull tile goes on board, through any open hole or airlock (walls and shut
  airlocks block as anywhere). Only while the hull there moves at 2 tiles/s or less (`board_max_speed`; default,
  not decided). Next to a flying hull a mob in space can push off it.
- Bump: a moving hull pushes loose things and mobs ahead of it (`bump_movable`); a mob is knocked down over
  1 tile/s and hurt over 2 tiles/s (defaults, not decided). Nobody is taken on board by a passing wall.
- Hold on (automatic, SHUTTLE-17): a floating living mob next to a flying hull that moves at 2 tiles/s or less
  there (`attach_max_speed`; default, not decided) holds on by itself (when the hull passes it, or when it pushes
  off the hull in space); a click on the hull from next to it grabs it. It goes along with the ship outside, crawls
  along the hull with the movement keys (the hold stays on tiles next to the hull), and lets go by moving away or
  when the ship docks. The verbs "Hold onto Hull" / "Let Go of Hull" are hidden (debug). DM API: `/datum/od_grid`
  `attach(M)`, `detach(M)`, `attached`, hooks `bump_movable(M, T, speed)`, `carry_movable(M, T)`,
  `near_hull(M, speed)`, `run_over(M, speed)`.
- Keys held through the hull edge keep their direction (SHUTTLE-12, OpenDream): holding a key that walks you in
  through an airlock keeps you walking in, at any angle of the ship (before, at 180 degrees it walked you back
  out); a new key or letting go ends it. A mob's facing turns with the frame when it crosses.
- No shuttle over the station (SHUTTLE-16): the turf var `od_ship_block` (1 stops the hull, 0 not; per type in
  od_ship.dm, per turf in a map or at run time; ChangeTurf gives the new type's value) is 1 on built floors (plating
  too) and walls (/turf/open/floor, /turf/closed/wall and the indestructible ones); everything else may be under it: space, open
  space and any planet ground (/turf/open/misc, lava, chasm, water, cliff); dense rock stops it as a wall. Lattices and catwalks it flies over are destroyed (`run_over`). Bump (above) now only happens
  in space or on planet ground; a thing is never pushed through a wall (it goes along the wall).
- Sight (SHUTTLE-19, OpenDream): while a shuttle moves its walls hide nothing, and a mob on it sees its whole view
  range; docked or still, walls hide as normal (the user's rule).
- Facing across the hull (SHUTTLE-18): face_atom() (clicks, guns) uses the offset in the mob's own frame across a
  flying shuttle's hull (it faced any way, often the opposite).
- Keys: the movement keys thrust and strafe; "Shuttle: thrust forward/back" and "Shuttle: strafe left/right" can
  be bound as well (unbound by default). Turn, brake, dock and leave use their default keys (Q/E, Space, F, X)
  when the player's saved keybindings left them unbound because the key was taken.

Diagonal hull corners (titanium, plastitanium; `od_shuttles/od_ship_corners.dm`): in flight a corner whose open
half shows space loses that space underlay (kept, put back at the dock), and its lighting object is masked to the
wall half. OpenDream then draws the place under the ship in the open half (station floor or real space) with that
place's light. Docked, and with the flag off, corners look as on BYOND.

Mouse and reach across the hull (`od_shuttles/od_ship_reach.dm`): OpenDream finds the right atom under the mouse
on both sides of a flying hull (hover, screentips, clicks, menus, drag) and counts get_dist()/get_dir() between a
shuttle and the station in station tiles. `/turf/Adjacent()` tests two turfs on different levels as the station
turfs under them, so a thing next to the hull can be picked up.

Sight across the hull (`od_shuttles/od_ship_sight.dm`, SHUTTLE-7): OpenDream's view(), oview(), range(), orange(),
viewers(), hearers() and `in view()` see in world space while a shuttle flies near: station walls hide the station
from on board, the hull hides the inside from the station, and both levels are listed. The client draws the same.
get_hearers_in_view() and get_hearers_in_range() ask SSspatial_grid, whose cells are per z-level: near a flying
shuttle they use view() and range() instead, so speech and other hearing cross the gap.

Lines across the hull (`od_shuttles/od_ship_lines.dm`, SHUTTLE-10): can_see(), get_line(), thrown things and
projectiles (guns and projectile spells) cross the hull of a flying shuttle through any opening, and walls, windows
and shut airlocks of either side stop them as anywhere. OpenDream gives world forms of the line builtins
(get_step_world(), get_step_towards_world(), locate_world(), get_offset_world()); the game uses them in can_see(),
get_line(), throw_at() / the thrownthing step, and the projectile aim and step, under the flag. get_dir() between the
shuttle and the station is in the first atom's frame, and walk_to(), step_to() and the move_to loop find a path
across the hull. A thrown thing or a projectile that changes level turns into the new level's frame, so its path
stays straight in the world (shuttle speed is not added; default, not decided). Plain get_step() of a turf still
stays on its level (lighting corners need that).

Camera on board (`od_shuttles/od_ship_camera.dm`, SHUTTLE-5): OpenDream client option "Shuttle camera" in its
OpenDream menu (window icon menu, or Ctrl+Shift+F11): Ship up (default: the shuttle stays upright, the station
turns) or World up (north stays up, the shuttle turns about the player). The player's menu pick is saved by the
client. Key binding "Shuttle: camera ship up / world up" (unbound by default) and verb "Shuttle Camera" (OOC tab)
toggle it for the session. DM way: `winset(client, "opendream_shuttlecam_world", "is-checked=true")` (or `_ship`)
picks one for the session; `is-disabled=true` on both entries locks it. The movement keys are not changed by the
mode: on board a step north is the shuttle's north, and the pilot's thrust keys are the shuttle's frame (W = bow).
The flight is smooth also when the server is busy (OpenDream draws it on a clock of server ticks).

### Space drift between tiles (internal macro `OPENDREAM_SPACE_DRIFT`; opt-out `OPENDREAM_NO_SPACE_DRIFT`)
Code: `code/modules/mob/od_space_drift.dm`, small `#ifdef` hooks in `code/datums/drift_handler.dm` and
`code/modules/mob/mob_movement.dm` (PHYS-2). Where tg lets a mob drift (space, zero-g rooms), OpenDream moves it
between tiles (`od_drift`), drawn smooth at any frame rate. tg's rules stay: when a drift starts (newtonian_move),
an impulse replaces the drift, it stops on Process_Spacemove after each tile (gravity, a wall, lattice or dense thing
in reach, pulled). Speeds are tg's: a tile each get_loop_delay (force 1 = 2 tiles/s, force 25 = 20 tiles/s), at
any angle. What changes: a drift stops where the body is (it may rest between tiles; the next step eases it onto the
grid), and a step during a drift (a push-off, a jetpack key) glides in place of the drift (as tg's loop waits for the
step's glide), so a held jetpack key moves at walk speed. A mob that steps off a moving shuttle and starts a drift
keeps the hull's velocity there: it floats beside the shuttle and is not carried. Other movables (items) keep tg's
move loop for now. DM API (OpenDream): `od_drift(M, vx, vy)`, `od_drift_stop(M)`, `od_drift_info(M)`, hooks
`od_drift_step(T, dir)`, `od_drift_blocked(T, dir)`, `od_drift_ended()`.

## To do

Order: shuttle fixes first, then the two engine features below, then thrusters, then item physics.

### Shuttles: open problems
- "The shuttle goes invisible for whoever left": not reproduced after the boarding work (the ship stays drawn);
  a player in space without a suit goes cold and the crit vignette blacks the screen round them.
- A ship that hits something off its centre keeps turning (low turn damping); impact damage to what it hits and to
  its own hull is not built (SHUTTLE-20).
- Ships and the station should always interact: view(), range(), get_dist(), get_dir(), `in view`, can_see(),
  get_line(), throws, projectiles and walk_to work across the hull now; still not: x/y/z and plain locate() as
  world places, bounds, sound direction, explosions, light, tg's JPS pathfinder (get_path_to), hitscan tracers. This is engine work; game code here only has to stop
  assuming "same z-level" (SSspatial_grid is one such place).
- No overmap. Ships fly over the real map.
- Later: docking auto-align, autopilot and call-home.

### Native atmos gas maths (flag to add: `OPENDREAM_NATIVE_ATMOS`)
Goal: the engine holds the gas data and runs the turf sharing pass on worker threads. DM keeps the game logic.

- The gas mixture is a separate type that the engine provides and that is plainly OpenDream's own, named like
  the shuttle type (`/datum/od_grid`): `/datum/od_gas_mixture`. It holds the gas data in the engine and has the
  maths as built-in procs (`get_moles`, `set_moles`, `merge`, `remove`, `return_pressure`, temperature access,
  `equalize`, ...). The game's own `/datum/gas_mixture` is left as it is.
- With the flag on, the game switches which type it uses for a mixture (one define for the type path, used where
  mixtures are made and typed), so both kinds can be compiled and compared, and nothing changes with the flag off.
  The game's extra procs on mixtures (reactions, analyzer text, VV) are written for the OD type next to the old
  ones.
- `SSair` asks the engine to process the active turfs and gets back the list of turfs that need game logic
  (visible gas, reactions, fire, pressure movement); those run in DM as now.
- The engine must be told, when it happens, of anything that changes airflow: a door, a wall or window built or
  broken, a turf replaced, a firelock.
- To port: every place that reads or writes the gas list directly (reactions, pipes and pipenets, canisters,
  breathing, scrubbers and vents, hot spots, the supermatter, admin tools and VV).
- Check first: where SSair's time goes on OpenDream. If most of it is appearance updates and sending state to
  clients and not the gas maths, the gain is small.

### Engine lighting (flag to add: `OPENDREAM_ENGINE_LIGHTING`)
Goal: the client draws light from the light sources on the GPU. No lighting objects, no appearance updates for
light. DM keeps `set_light()` and the light vars.

The hard part is that every light system in the code base has to keep working. Each of these needs a decision
(the engine does it / DM keeps it / dropped behind the flag) and a test:

1. Static lighting: `lighting_source`, `lighting_corner`, `lighting_object`, `SSlighting`. Replaced by the engine.
   The corner style (soft falloff between tile corners) has to be copied by the shader, or it will look different.
2. Overlay lights (`/datum/component/overlay_lighting`): movable lights (flashlights, PDAs, mobs), their cones
   and directional and beam kinds. The engine could draw these too; until then they must still mix correctly
   with engine light.
3. Areas with base lighting / fullbright (`base_lighting_alpha`, `static_lighting = FALSE`), and space.
4. Starlight and other lights that turfs give off by themselves.
5. Emissives and emissive blockers (the emissive plane): things that glow in the dark and things that hide a
   glow. They are cut into the lighting plane by filters today.
6. Night vision and lighting cutoffs (`lighting_cutoff_red/green/blue`, the `light_cutdown` / `light_cutup`
   filters), thermal and meson sight, the `see_in_dark` family. Per viewer, so the client needs each viewer's
   values.
7. Game logic that reads light: `get_lumcount()` (nightmares, shadow walk, plants, light eaters, moths, some
   mood and AI code) and BYOND's own `luminosity` for `view()` in the dark. The server still needs a cheap,
   correct answer with no lighting objects.
8. Colour and state changes: nightshift, emergency lights on power loss, fire alarm colour, flicker, broken and
   burned-out fixtures, `light_on`.
9. Opacity: walls, doors and windows that block light, and their changes (a door opening must update light at
   once); directional opacity.
10. Multi-z: light through open space and from the level below.
11. Things drawn on the lighting plane by hand: flashes, blind and darkness overlays, the lighting debug tools,
    admin fullbright.
12. Shuttles: a ship's lights and the station's lights on each other (ties in with "always interact").

Decided:
- The engine only replaces what fills the lighting plane (the lighting objects). The plane, its filters and all
  that is drawn on it or relayed to it by the game stay as they are.
- Two looks from one shader, as a client option in the top-left menu bar: the /tg/ look (one sample per tile
  corner, today's gradients) is the default; the SS14 look (soft per-pixel shadows) is the other choice. The
  server's light level per turf is the same for both.
- Negative light subtracts in a signed buffer and is clamped at zero at the end; the falloff formula and the
  "scale down over 1, keep the hue" rule are the code base's own.

Suggested order: sources and opacity (1, 9) with `get_lumcount()` (7) first; then fullbright and space (3, 4);
then emissives and night vision (5, 6); then overlay lights (2); the rest after.

### Real thrusters for shuttles
As SS14: thrust only from working, powered thruster machines that face the right way; gyroscopes to turn. Late,
because every shuttle map needs thrusters placed. A shuttle that is not remapped keeps the whole-ship thrust.

### Physics for items (after the shuttle work)
Thrown items fly, bounce and slide to rest as in SS14, simulated by the engine, with DM hooks on events.
`pass_flags` / `pass_flags_self` / `density` map to collision layers; a custom `CanPass` is asked once per
contact and the answer is cached until one of the two atoms changes.
