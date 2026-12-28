// A3C_main_fnc_getGroupOperatedVehicles
// Returns vehicles/statics actively operated by group units.
// Operator means driver, gunner, or commander.
// Cargo passengers do not count.

params ["_group"];

private _operatedVehicles = [];

{
	private _unit = _x;
	private _vehicle = objectParent _unit;

	if (
		!isNull _vehicle &&
		{
			_unit == driver _vehicle
			|| { _unit == gunner _vehicle }
			|| { _unit == commander _vehicle }
			|| {
				(fullCrew [_vehicle, "", false]) findIf {
					(_x select 0) isEqualTo _unit
					&& {
						(([_vehicle, _x] call A3C_main_fnc_classifyVehicleSeat) select 0) == "COMMANDER"
					}
				} >= 0
			}
		}
	) then {
		_operatedVehicles pushBackUnique _vehicle;
	};
} forEach units _group;

_operatedVehicles