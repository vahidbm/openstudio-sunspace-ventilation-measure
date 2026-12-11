class AddSunspaceCrossMixingAndVentilation < OpenStudio::Measure::EnergyPlusMeasure

  CFM_TO_M3_S = 0.00047194745

  def name
    'Add Sunspace Cross Mixing and Ventilation'
  end

  def description
    'Adds ZoneCrossMixing between an existing sunspace and back space, and ZoneVentilation:DesignFlowRate for the sunspace.'
  end

  def modeler_description
    'Finds existing zones and schedules by name, converts cfm to m3/s, and adds the two objects to the EnergyPlus workspace.'
  end

  def arguments(workspace)
    args = OpenStudio::Measure::OSArgumentVector.new

    a = OpenStudio::Measure::OSArgument.makeStringArgument('sunspace_zone_name', true)
    a.setDisplayName('Sunspace Zone Name')
    a.setDefaultValue('Sunspace 1')
    args << a

    a = OpenStudio::Measure::OSArgument.makeStringArgument('backspace_zone_name', true)
    a.setDisplayName('Back Space Zone Name')
    a.setDefaultValue('Room 1')
    args << a

    a = OpenStudio::Measure::OSArgument.makeStringArgument('xmix_schedule_name', true)
    a.setDisplayName('Cross-Mixing Schedule Name')
    a.setDefaultValue('room with sunspace')
    args << a

    a = OpenStudio::Measure::OSArgument.makeDoubleArgument('xmix_design_flow_cfm', true)
    a.setDisplayName('Cross-Mixing Design Flow (cfm)')
    a.setDefaultValue(318.0)
    args << a

    a = OpenStudio::Measure::OSArgument.makeDoubleArgument('xmix_delta_temp', true)
    a.setDisplayName('Cross-Mixing Delta Temperature (C)')
    a.setDescription('Activation threshold, not a proportional band. Full flow when (T_source - T_receiver) >= this value; zero below it.')
    a.setDefaultValue(0.5)
    args << a

    a = OpenStudio::Measure::OSArgument.makeStringArgument('vent_schedule_name', true)
    a.setDisplayName('Ventilation Schedule Name')
    a.setDefaultValue('sunspace ventilation')
    args << a

    a = OpenStudio::Measure::OSArgument.makeDoubleArgument('vent_design_flow_cfm', true)
    a.setDisplayName('Ventilation Design Flow (cfm)')
    a.setDefaultValue(212.0)
    args << a

    a = OpenStudio::Measure::OSArgument.makeDoubleArgument('vent_delta_temp', true)
    a.setDisplayName('Ventilation Delta Temperature (C)')
    a.setDefaultValue(2.0)
    args << a

    a = OpenStudio::Measure::OSArgument.makeDoubleArgument('vent_min_indoor_temp', true)
    a.setDisplayName('Minimum Indoor Temperature (C)')
    a.setDefaultValue(30.0)
    args << a

    a = OpenStudio::Measure::OSArgument.makeDoubleArgument('vent_max_indoor_temp', true)
    a.setDisplayName('Maximum Indoor Temperature (C)')
    a.setDefaultValue(100.0)
    args << a

    a = OpenStudio::Measure::OSArgument.makeDoubleArgument('vent_max_outdoor_temp', true)
    a.setDisplayName('Maximum Outdoor Temperature (C)')
    a.setDefaultValue(32.0)
    args << a

    args
  end

  def run(workspace, runner, user_arguments)
    super(workspace, runner, user_arguments)

    unless runner.validateUserArguments(arguments(workspace), user_arguments)
      return false
    end

    sun_name  = runner.getStringArgumentValue('sunspace_zone_name', user_arguments).strip
    back_name = runner.getStringArgumentValue('backspace_zone_name', user_arguments).strip
    xm_sch    = runner.getStringArgumentValue('xmix_schedule_name', user_arguments).strip
    vt_sch    = runner.getStringArgumentValue('vent_schedule_name', user_arguments).strip

    xm_cfm = runner.getDoubleArgumentValue('xmix_design_flow_cfm', user_arguments)
    xm_dt  = runner.getDoubleArgumentValue('xmix_delta_temp', user_arguments)
    vt_cfm = runner.getDoubleArgumentValue('vent_design_flow_cfm', user_arguments)
    vt_dt  = runner.getDoubleArgumentValue('vent_delta_temp', user_arguments)
    vt_min = runner.getDoubleArgumentValue('vent_min_indoor_temp', user_arguments)
    vt_max = runner.getDoubleArgumentValue('vent_max_indoor_temp', user_arguments)
    vt_out = runner.getDoubleArgumentValue('vent_max_outdoor_temp', user_arguments)

    if sun_name.empty? || back_name.empty? || xm_sch.empty? || vt_sch.empty?
      runner.registerError('Zone and schedule names cannot be empty.')
      return false
    end

    if sun_name.casecmp(back_name).zero?
      runner.registerError('Sunspace and back space must be different zones.')
      return false
    end

    if vt_min >= vt_max
      runner.registerError('Minimum indoor temperature must be below maximum indoor temperature.')
      return false
    end

    zones = workspace.getObjectsByType('Zone'.to_IddObjectType)
    zone_names = zones.map { |z| object_name(z) }.compact

    unless zone_names.any? { |n| n.casecmp(sun_name).zero? }
      runner.registerError("Sunspace zone '#{sun_name}' not found. Available: #{zone_names.join(', ')}")
      return false
    end

    unless zone_names.any? { |n| n.casecmp(back_name).zero? }
      runner.registerError("Back space zone '#{back_name}' not found. Available: #{zone_names.join(', ')}")
      return false
    end

    xm_sch_real = find_schedule_name(workspace, xm_sch)
    if xm_sch_real.nil?
      runner.registerError("Schedule '#{xm_sch}' not found. Available: #{schedule_names(workspace).join(', ')}")
      return false
    end

    vt_sch_real = find_schedule_name(workspace, vt_sch)
    if vt_sch_real.nil?
      runner.registerError("Schedule '#{vt_sch}' not found. Available: #{schedule_names(workspace).join(', ')}")
      return false
    end

    xm_count = workspace.getObjectsByType('ZoneCrossMixing'.to_IddObjectType).size
    vt_count = workspace.getObjectsByType('ZoneVentilation:DesignFlowRate'.to_IddObjectType).size
    runner.registerInitialCondition("Started with #{xm_count} ZoneCrossMixing and #{vt_count} ZoneVentilation objects.")

    xm_name = "XMIX #{sun_name} to #{back_name}"
    vt_name = "VENT #{sun_name}"

    remove_named(workspace, runner, 'ZoneCrossMixing', xm_name)
    remove_named(workspace, runner, 'ZoneVentilation:DesignFlowRate', vt_name)

    xm = OpenStudio::IdfObject.new('ZoneCrossMixing'.to_IddObjectType)
    xm.setString(0, xm_name)
    xm.setString(1, back_name)
    xm.setString(2, xm_sch_real)
    xm.setString(3, 'Flow/Zone')
    xm.setDouble(4, xm_cfm * CFM_TO_M3_S)
    xm.setString(8, sun_name)
    xm.setDouble(9, xm_dt)

    unless workspace.addObject(xm).is_initialized
      runner.registerError('Failed to add ZoneCrossMixing.')
      return false
    end

    vt = OpenStudio::IdfObject.new('ZoneVentilation:DesignFlowRate'.to_IddObjectType)
    vt.setString(0, vt_name)
    vt.setString(1, sun_name)
    vt.setString(2, vt_sch_real)
    vt.setString(3, 'Flow/Zone')
    vt.setDouble(4, vt_cfm * CFM_TO_M3_S)
    vt.setString(8, 'Natural')
    vt.setDouble(9, 0.0)
    vt.setDouble(10, 1.0)
    vt.setDouble(11, 1.0)
    vt.setDouble(12, 0.0)
    vt.setDouble(13, 0.0)
    vt.setDouble(14, 0.0)
    vt.setDouble(15, vt_min)
    vt.setDouble(17, vt_max)
    vt.setDouble(19, -100.0)
    vt.setDouble(21, vt_out)
    vt.setDouble(23, vt_dt)

    unless workspace.addObject(vt).is_initialized
      runner.registerError('Failed to add ZoneVentilation:DesignFlowRate.')
      return false
    end

    runner.registerInfo("Added '#{xm_name}': #{sun_name} -> #{back_name}, #{xm_cfm} cfm, threshold #{xm_dt} C, schedule '#{xm_sch_real}'.")
    runner.registerInfo("Added '#{vt_name}': #{vt_cfm} cfm, indoor #{vt_min}-#{vt_max} C, outdoor max #{vt_out} C, dT #{vt_dt} C, schedule '#{vt_sch_real}'.")

    xm_final = workspace.getObjectsByType('ZoneCrossMixing'.to_IddObjectType).size
    vt_final = workspace.getObjectsByType('ZoneVentilation:DesignFlowRate'.to_IddObjectType).size
    runner.registerFinalCondition("Finished with #{xm_final} ZoneCrossMixing and #{vt_final} ZoneVentilation objects.")

    true
  end

  private

  def object_name(obj)
    n = obj.getString(0)
    return nil unless n.is_initialized
    s = n.get.strip
    s.empty? ? nil : s
  end

  def schedule_types
    ['Schedule:Compact', 'Schedule:Constant', 'Schedule:Year', 'Schedule:Week:Compact',
     'Schedule:Week:Daily', 'Schedule:Day:Interval', 'Schedule:Day:Hourly',
     'Schedule:Day:List', 'Schedule:File']
  end

  def schedule_names(workspace)
    names = []
    schedule_types.each do |t|
      workspace.getObjectsByType(t.to_IddObjectType).each do |o|
        n = object_name(o)
        names << n unless n.nil?
      end
    end
    names.uniq.sort
  end

  def find_schedule_name(workspace, requested)
    all = schedule_names(workspace)
    return requested if all.include?(requested)
    match = all.find { |n| n.casecmp(requested).zero? }
    match
  end

  def remove_named(workspace, runner, type_name, requested)
    workspace.getObjectsByType(type_name.to_IddObjectType).each do |o|
      n = object_name(o)
      next if n.nil?
      next unless n.casecmp(requested).zero?
      o.remove
      runner.registerInfo("Removed existing #{type_name} '#{requested}'.")
    end
  end
end

AddSunspaceCrossMixingAndVentilation.new.registerWithApplication
