# Convoy road-following ownership

The existing server runtime owns `forceFollowRoad` independently of
`A3C_USE_RUNTIME_CONVOY_CONTROL`. New per-vehicle entries start with
`roadFollowingApplied = false` and `roadFollowingLocality = -1`; appending groups
retains existing entries and their bookkeeping.

Each normal one-second controller tick enables road forcing for every stored
vehicle (including the leader) that is a living, non-retired `LandVehicle`, has
a living non-player driver in its stored group, and whose group still belongs
to this runtime, appears in `A3C_GROUP_CONVOYS`, and has an unfinished waypoint.
An eligible replacement AI driver in the same group keeps ownership. A missing,
dead, player, or foreign-group driver loses eligibility. The current group
leader's vehicle is never used as a substitute for the stored vehicle.

Loss of any eligibility condition releases only that entry on the next tick.
This includes a group's own waypoint completion even while other groups remain
registered. A legacy worker stopping because its predecessor completed does not
itself end ownership. Registration loss releases immediately on detection; the
existing ten-second runtime shutdown grace period is unchanged. Repeated ticks
during that grace period cannot re-enable road forcing without renewed eligibility.
Convoy Halt now broadcasts its cleared registration so the server can observe it.

The controller retains references to encountered vehicle states. Removed entries
are released individually; handled runtime exits (`RUNTIME_REMOVED`,
`NO_LIVING_GROUPS`, `NO_CONVOY_REGISTRATION`) release retained states even if the
runtime map has gone. Shutdown release also includes entries still in the map.
Road cleanup is independent of speed-control cleanup and runs in SHADOW mode.
A deleted vehicle needs no engine command; a destroyed vehicle that still exists
receives `false`. Engine termination, mission teardown, forcibly terminating the
script, or an unhandled SQF error can prevent cleanup from running.

## Command dispatch

`fnc_startConvoyRuntimeController.sqf` owns transitions in `_setRoadFollowing`.
Its normal tick calls that closure with the per-entry participation predicate;
its shutdown path calls it with `false`. Eligibility checks and acquisition run
without scheduler suspension. The closure dispatches before updating bookkeeping.

The single engine-command site is
`A3C_CORE/server/functions/fnc_applyConvoyRoadFollowing.sqf`:

```sqf
_vehicle forceFollowRoad _enabled;
```

`_enabled = true` means entry into ownership (or application at a changed vehicle
locality); `_enabled = false` means individual release or runtime exit. Normal
unchanged ticks issue no command. The helper calls directly for a local vehicle
and uses object-targeted `remoteExecCall` for a remote vehicle. If locality changes
in flight, it routes the request back through the server for validation and
delivery to the current owner. The helper is prepared on all machines through
the existing server function initialization.

A server-local vehicle owner token prevents an old runtime's cleanup from
releasing a newer runtime's vehicle. Each actual dispatch publishes a monotonically
increasing vehicle command revision. The receiver rejects commands older than
the published desired command or its locally applied revision. Server-routed
requests must exactly match the current desired command. The desired revision is
retained after release so delayed messages cannot revive an old enable or disable
a newer acquisition. There are no persistent JIP remote calls or added loops.

## Offline validation

Run `python tests/check_convoy_road_following.py`. This script follows the existing
local `tests/` convention (that directory is ignored by this checkout's existing
`.gitignore`). It evaluates production eligibility, transition and revision
expressions against mocked engine observations; its dispatch/lifecycle fixtures
are a model, not SQF execution or a multiplayer simulator.

Checks cover all 16,384 eligibility combinations, ACTIVE and SHADOW modes,
leader/follower acquisition, append stability, unchanged ticks, individual
completion, halt/registration loss throughout the grace period, removal and
retirement, driver/group changes, destruction/deletion, handled shutdown,
ineligible outsiders, renewed participation, locality changes, delayed replication,
and all six delivery permutations of acquire/release/reassign. Source-boundary
checks compare unchanged controller, registration and halt behavior against the
pre-change commit `cae59cf5e4270a3779d7679d5668c9905bf9900d`
after removing only these additions; worker, route, evaluator, projection and
vehicle-order sources must remain identical to that baseline. SQF string/comment/delimiter
checks are included. No SQF VM is installed in this environment.

At implementation time this suite passed. Also attempted the existing
`check_heli_overwatch_missile_control.py`, `check_heli_overwatch_threats.py`, and
`check_projectile_guidance.py`. All failed older-baseline source-comparison
assertions in their helicopter inputs (respectively `_startGuidance`, the selector
suffix, and the waypoint suffix). Those files are outside this implementation;
the selector and waypoint already had working-tree changes at task start.
These regression failures remain unresolved here.

## Required in-game checks

Repeat the following with the server switch both `false` (SHADOW) and `true`
(ACTIVE), first hosted and then on a dedicated server with remote/HC-owned AI.
Observe command execution at the helper with an SQF debugger or temporary logging;
`roadFollowingApplied` and `A3C_Convoy_RoadFollowingCommand` record dispatch intent,
not proof that the engine accepted a command. Check RPT for script errors.

| Scenario | Expected observation |
| --- | --- |
| Create a convoy with several vehicles, including multiple vehicles in one group | One `true` per eligible vehicle, including the leader; no command for outsiders, infantry, boats, aircraft or player drivers. |
| Let several ticks pass; append another group | Existing entries retain state and receive no repeated `true`; appended vehicles receive `true`. |
| Let a predecessor finish before its follower | A group's own completion releases its vehicles; stopping a worker alone leaves unfinished participants enabled. |
| Complete the convoy normally | Each owned vehicle receives `false`; no grace-period re-enable. |
| Use Convoy Halt from a client | Server sees cleared registration; each vehicle receives `false` on the next normal tick, before full runtime shutdown. |
| Retire/remove one vehicle state or remove/delete its group | That stored vehicle is released; the remaining convoy stays enabled. |
| Driver dismounts, dies, becomes player-controlled or joins another group; leader changes vehicle | Original vehicle is released if ineligible; the replacement leader vehicle is not implicitly acquired. An eligible same-group AI replacement can retain/resume ownership. |
| Destroy and then delete vehicles | Existing wrecks receive `false`; deleted references cause no error and are no longer owned. |
| Remove a runtime map entry while its controller is running; remove all living groups | Handled exit releases every surviving retained vehicle in both modes. |
| Remove and immediately reassign a vehicle/group to a new runtime | Old cleanup cannot issue an effective stale `false` after the new acquisition. Repeat with queued messages and a locality transfer. |
| Transfer a vehicle between server and HC/client ownership while active or while release is queued | Command reaches the current locality; active ownership is reapplied there and final release is `false`. |

Finally compare normal driving, speed control, regrouping, formation and route
placement against the same mission before this change. Engine road-following
behavior and network/locality transfer need these in-game checks; offline passing
fixtures do not establish those results.
