

###### (Automatically generated documentation)

# Add Sunspace Cross Mixing and Ventilation

## Description
Adds ZoneCrossMixing between an existing sunspace and back space, and ZoneVentilation:DesignFlowRate for the sunspace.

## Modeler Description
Finds existing zones and schedules by name, converts cfm to m3/s, and adds the two objects to the EnergyPlus workspace.

## Measure Type
EnergyPlusMeasure

## Taxonomy


## Arguments


### Sunspace Zone Name

**Name:** sunspace_zone_name,
**Type:** String,
**Units:** ,
**Required:** true,
**Model Dependent:** false


### Back Space Zone Name

**Name:** backspace_zone_name,
**Type:** String,
**Units:** ,
**Required:** true,
**Model Dependent:** false


### Cross-Mixing Schedule Name

**Name:** xmix_schedule_name,
**Type:** String,
**Units:** ,
**Required:** true,
**Model Dependent:** false


### Cross-Mixing Design Flow (cfm)

**Name:** xmix_design_flow_cfm,
**Type:** Double,
**Units:** ,
**Required:** true,
**Model Dependent:** false


### Cross-Mixing Delta Temperature (C)
Activation threshold, not a proportional band. Full flow when (T_source - T_receiver) >= this value; zero below it.
**Name:** xmix_delta_temp,
**Type:** Double,
**Units:** ,
**Required:** true,
**Model Dependent:** false


### Ventilation Schedule Name

**Name:** vent_schedule_name,
**Type:** String,
**Units:** ,
**Required:** true,
**Model Dependent:** false


### Ventilation Design Flow (cfm)

**Name:** vent_design_flow_cfm,
**Type:** Double,
**Units:** ,
**Required:** true,
**Model Dependent:** false


### Ventilation Delta Temperature (C)

**Name:** vent_delta_temp,
**Type:** Double,
**Units:** ,
**Required:** true,
**Model Dependent:** false


### Minimum Indoor Temperature (C)

**Name:** vent_min_indoor_temp,
**Type:** Double,
**Units:** ,
**Required:** true,
**Model Dependent:** false


### Maximum Indoor Temperature (C)

**Name:** vent_max_indoor_temp,
**Type:** Double,
**Units:** ,
**Required:** true,
**Model Dependent:** false


### Maximum Outdoor Temperature (C)

**Name:** vent_max_outdoor_temp,
**Type:** Double,
**Units:** ,
**Required:** true,
**Model Dependent:** false






