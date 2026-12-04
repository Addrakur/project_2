extends SceneTree
var failures:=0
var checks:=0
func verify(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func _initialize(): call_deferred("run")
func run():
	var demo=load("res://componentes/laser_patterns_test.tscn").instantiate()
	root.add_child(demo)
	current_scene=demo
	var screen=demo.get_node("ScreenManager/screen_0")
	var simultaneous=screen.get_node("Simultaneous/Group")
	var alternating=screen.get_node("Alternating/Group")
	var sequence=screen.get_node("Sequence/Group")
	var moving=screen.get_node("MovingPlatform/Laser")
	var diagonal=screen.get_node("Diagonal/Laser")
	var controlled=screen.get_node("Buttons/Group")
	var first_delay_on=true
	var first_delay_off=true
	var sync=true
	var alternate=true
	var contact_start=false
	var contact_stop=false
	var clipped=0
	var clear=0
	var diagonal_blocked=0
	var entries=[]
	var previous=[false,false,false,false]
	for frame in range(960):
		await physics_frame
		var time=simultaneous.elapsed
		if time>0.05 and time<2.9:
			first_delay_on=first_delay_on and screen.get_node("DelayOn/Laser").phase==LaserCycle.Phase.ON
			first_delay_off=first_delay_off and screen.get_node("DelayOff/Laser").phase==LaserCycle.Phase.OFF
		var same=simultaneous.get_node("Laser0").phase
		sync=sync and simultaneous.get_node("Laser1").phase==same and simultaneous.get_node("Laser2").phase==same
		var even=alternating.get_node("Laser0").phase
		var odd=alternating.get_node("Laser1").phase
		alternate=alternate and alternating.get_node("Laser2").phase==even and not (even==LaserCycle.Phase.ON and odd==LaserCycle.Phase.ON)
		for i in range(4):
			var on=sequence.get_node("Laser"+str(i)).phase==LaserCycle.Phase.ON
			if on and not previous[i]:entries.append(i)
			previous[i]=on
		if moving.beam_lengths.is_equal_approx(Vector2(88,88)):clipped+=1
		if moving.beam_lengths.is_equal_approx(Vector2(200,200)):clear+=1
		if diagonal.beam_lengths.x+diagonal.beam_lengths.y<199:diagonal_blocked+=1
		if demo.start_button.interacted and controlled.cycle_enabled:contact_start=true
		if demo.stop_button.interacted and not controlled.cycle_enabled:contact_stop=true
	verify(first_delay_on,"initial delay remains lethal ON for its full duration")
	verify(first_delay_off,"initial delay remains OFF for its full duration")
	verify(sync,"simultaneous group stays synchronized across multiple cycles")
	verify(alternate,"alternating group never overlaps its lethal phases")
	verify(entries.size()>12,"sequence repeats several complete cycles")
	var order=true
	for i in range(entries.size()):order=order and entries[i]==i%4
	verify(order,"sequence starts in tree order on every cycle")
	verify(clipped>20 and clear>20,"moving platform repeatedly clips and restores both beams")
	verify(diagonal_blocked>900,"moving diagonal beam stays clipped by wall")
	verify(contact_start,"real physics contact starts group")
	verify(contact_stop,"real physics contact stops group")
	demo.set_physics_process(false)
	controlled.start_cycle(LaserCycle.Mode.ALWAYS_ON)
	verify(controlled.get_node("Laser0").phase==LaserCycle.Phase.ON,"group start updates beams immediately")
	controlled.stop_cycle()
	verify(not controlled.get_node("Laser0/BeamA").visible and not controlled.get_node("Laser1/BeamB").visible,"group stop hides all beams immediately")
	demo.leave_screen()
	var stopped=simultaneous.elapsed
	for i in range(20):await physics_frame
	verify(simultaneous.elapsed==stopped,"leaving screen stops clocks")
	verify(not moving.get_node("BeamA").visible,"leaving screen hides always-on beams")
	demo.enter_screen()
	verify(simultaneous.elapsed==0 and sequence.elapsed==0,"returning resets all shared clocks")
	verify(not demo.start_button.interacted and not demo.stop_button.interacted,"returning resets contact buttons")
	verify(screen.get_node("DelayOn/Laser").phase==LaserCycle.Phase.ON,"returning restores ON initial delay")
	verify(screen.get_node("DelayOff/Laser").phase==LaserCycle.Phase.OFF,"returning restores OFF initial delay")
	simultaneous.elapsed=123.4
	demo.manager.player_die()
	verify(simultaneous.elapsed==0 and not controlled.cycle_enabled,"death resets groups and initial enabled state")
	var laser=screen.get_node("Independent/Laser")
	laser.off_time=0
	laser.warning_time=0
	laser.on_time=0
	laser.reset_cycle()
	verify(laser.sample_phase(100)==LaserCycle.Phase.OFF,"zero-length cycle is safely OFF")
	laser.on_time=1
	verify(laser.sample_phase(100.5)==LaserCycle.Phase.ON,"zero off and warning times skip those phases")
	laser.initial_delay=1
	laser.delay_starts_on=true
	laser.start_cycle()
	verify(laser.sample_phase(0.5)==LaserCycle.Phase.ON,"ON initial delay also works with zero phases")
	verify(laser.sample_phase(-0.1)==LaserCycle.Phase.OFF,"sequence pending offset is safely OFF")
	verify(demo.player.z_index>0,"contact astronaut remains visible above panel backgrounds")
	demo.start_group()
	demo._physics_process(10.0)
	verify(not demo.automatic_probe and controlled.cycle_enabled,"manual start persists across automatic probe rounds")
	demo.stop_group()
	demo._physics_process(10.0)
	verify(not controlled.cycle_enabled,"manual stop cannot be overridden by automatic probe")
	demo.restart_demo()
	verify(demo.automatic_probe and not controlled.cycle_enabled,"restart restores automatic contact demonstration")
	print("DEMO_CHECKS ",checks," FAILURES ",failures," sequence_entries=",entries.size()," blocked=",clipped," clear=",clear)
	quit(1 if failures else 0)
