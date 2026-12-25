// A3C_server_fnc_applyConvoyRoadFollowing
/*
 * Shared locality-aware command receiver, prepared on every machine.
 * Only the server creates revisions. The published desired command and
 * the receiver's local revision reject delayed commands after reassignment.
 * A locality change in flight is routed back through the server, which
 * validates the revision against its authoritative desired command.
 */
params ["_vehicle", "_revision", "_enabled"];

if (isNull _vehicle) exitWith {};
if (!isServer && {isRemoteExecuted && {remoteExecutedOwner != 2}}) exitWith {};

private _desired = _vehicle getVariable ["A3C_Convoy_RoadFollowingCommand", [-1, false]];
if (_revision < (_desired select 0)) exitWith {};
if (isServer && {!([_revision, _enabled] isEqualTo _desired)}) exitWith {};

if (!local _vehicle) exitWith {
	[_vehicle, _revision, _enabled] remoteExecCall [
		"A3C_server_fnc_applyConvoyRoadFollowing",
		if (isServer) then {_vehicle} else {2}
	];
};

if (_revision < (_vehicle getVariable ["A3C_Convoy_RoadFollowingRevision", -1])) exitWith {};

//-- note: forceFollowRoad toggle turned OFF because it creates issues with vehicles getting stuck

// _vehicle setVariable ["A3C_Convoy_RoadFollowingRevision", _revision];
// _vehicle forceFollowRoad _enabled;
