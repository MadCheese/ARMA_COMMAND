// A3C_main_fnc_isCargoGroupEjectable

params ["_group", "_referenceUnit"];

private _referenceVehicle = objectParent _referenceUnit;

if (isNull _referenceVehicle) exitWith {false};

private _mountedUnits = (units _group) select {
	(objectParent _x) isEqualTo _referenceVehicle
};

_mountedUnits isNotEqualTo []
&& {
	(_mountedUnits findIf {
		!([_x, _referenceVehicle] call A3C_main_fnc_isCargoUnitEjectable)
	}) == -1
};