// A3C_main_fnc_isCargoUnitEjectable

// Shared by player-squad and high-command boarding logic.
params ["_unit", "_vehicle"];

if (
	isNull _unit
	|| {isNull _vehicle}
	|| {(objectParent _unit) != _vehicle}
) exitWith {
	false
};

private _seats = fullCrew [_vehicle, "", false];
private _seatIndex = _seats findIf {(_x select 0) isEqualTo _unit};

if (_seatIndex < 0) exitWith {false};

private _classification = [
	_vehicle,
	_seats select _seatIndex
] call A3C_main_fnc_classifyVehicleSeat;

_classification params ["_seatType", "_isCopilot"];

_seatType in ["CARGO", "FFV"]
|| {
	_seatType == "OTHER_TURRET"
	&& {_isCopilot}
	&& {_vehicle isKindOf "Helicopter"}
};