// A3C_main_fnc_classifyVehicleSeat

params ["_vehicle", "_seat"];

_seat params ["_occupant", "_role", "_cargoIndex", "_turretPath", "_isFFV"];
_role = toLower _role;

if (_role == "driver") exitWith {["DRIVER", false]};
if (_role == "cargo") exitWith {["CARGO", false]};

if !(_role in ["gunner", "commander", "turret"]) exitWith {
	["UNKNOWN", false]
};

private _turretCfg = [_vehicle, _turretPath] call CBA_fnc_getTurret;
private _isCopilot = getNumber (_turretCfg >> "isCopilot") == 1;

if (_role == "gunner") exitWith {["GUNNER", _isCopilot]};

if (
	_role == "commander"
	|| {toLower getText (_turretCfg >> "proxyType") == "cpcommander"}
) exitWith {
	["COMMANDER", _isCopilot]
};

if !(isClass _turretCfg) exitWith {["UNKNOWN", false]};

if (getNumber (_turretCfg >> "showAsCargo") == 1) exitWith {
	[
		if (_isFFV) then {"FFV"} else {"CARGO"},
		_isCopilot
	]
};

["OTHER_TURRET", _isCopilot]