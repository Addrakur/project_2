extends SceneTree
var failures:=0
var checks:=0
var hits:=0
func verify(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func freeze(node:Node):
	node.set_physics_process(false)
	for child in node.get_children(): freeze(child)
func _initialize(): call_deferred("run")
func make_laser():
	return load("res://componentes/laser.tscn").instantiate()
func hit_player(_player:Player): hits+=1
func run():
	var cycle=LaserCycle.new()
	cycle.off_time=2
	cycle.warning_time=1
	cycle.on_time=3
	cycle.reset_cycle()
	verify(cycle.sample_phase(0)==LaserCycle.Phase.OFF,"off phase")
	verify(cycle.sample_phase(2)==LaserCycle.Phase.WARNING,"warning boundary")
	verify(cycle.sample_phase(3)==LaserCycle.Phase.ON,"on boundary")
	verify(cycle.sample_phase(6)==LaserCycle.Phase.OFF,"wrap boundary")
	verify(is_equal_approx(cycle.sample_warning(2.5),0.5),"warning animation progress")
	cycle.initial_delay=5
	cycle.delay_starts_on=true
	verify(cycle.sample_phase(4)==LaserCycle.Phase.ON,"initial delay starts on")
	verify(cycle.sample_phase(5)==LaserCycle.Phase.OFF,"delay enters loop")
	cycle.delay_starts_on=false
	verify(cycle.sample_phase(4)==LaserCycle.Phase.OFF,"initial delay starts off")
	cycle.start_cycle(LaserCycle.Mode.ALWAYS_ON)
	verify(cycle.sample_phase(6)==LaserCycle.Phase.ON,"always-on mode after delay")
	cycle.stop_cycle()
	verify(cycle.sample_phase(6)==LaserCycle.Phase.OFF,"stop extinguishes beam")
	cycle.start_enabled=false
	cycle.reset_cycle()
	verify(not cycle.cycle_enabled,"configured initial disabled")
	cycle.free()
	var laser=make_laser()
	laser.mode=LaserCycle.Mode.ALWAYS_ON
	laser.position=Vector2(100,100)
	root.add_child(laser)
	laser.set_physics_process(false)
	var obstacle=AnimatableBody2D.new()
	obstacle.sync_to_physics=false
	obstacle.collision_layer=4
	var collider=CollisionShape2D.new()
	collider.shape=RectangleShape2D.new()
	collider.shape.size=Vector2(8,40)
	obstacle.add_child(collider)
	obstacle.position=Vector2(132,100)
	root.add_child(obstacle)
	for i in range(3): await physics_frame
	laser._physics_process(0)
	verify(laser.beam_lengths.is_equal_approx(Vector2(28,28)),"two beams stop on opposite sides of platform")
	var player=load("res://testes/player.tscn").instantiate()
	player.position=Vector2(108,100)
	root.add_child(player)
	freeze(player)
	laser.player_hit.connect(hit_player)
	for i in range(2): await physics_frame
	laser._physics_process(0)
	verify(hits==1,"lethal beam detects player once")
	hits=0
	player.position=Vector2(132,100)
	for i in range(2): await physics_frame
	laser._physics_process(0)
	verify(hits==0,"platform shields player in blocked segment")
	player.position=Vector2(108,100)
	for i in range(2): await physics_frame
	laser.runtime_mode=LaserCycle.Mode.CYCLING
	laser.off_time=0
	laser.warning_time=2
	laser.elapsed=1
	laser._physics_process(0)
	verify(laser.phase==LaserCycle.Phase.WARNING and hits==0,"warning is nonlethal")
	laser.stop_cycle()
	verify(not laser.get_node("BeamA").visible and not laser.get_node("BeamB").visible,"stop hides both beams immediately")
	laser.start_cycle(LaserCycle.Mode.ALWAYS_ON)
	obstacle.position=Vector2(132,200)
	for i in range(2): await physics_frame
	laser._physics_process(0)
	verify(laser.beam_lengths.is_equal_approx(Vector2(64,64)),"moving platform restores full beam")
	player.position=Vector2(500,500)
	laser.rotation=PI/2
	obstacle.position=Vector2(100,132)
	obstacle.rotation=PI/2
	for i in range(2): await physics_frame
	laser._physics_process(0)
	verify(laser.beam_lengths.is_equal_approx(Vector2(28,28)),"rotated laser clips correctly in world space")
	laser.rotation=PI/4
	obstacle.position=Vector2(122.6274,122.6274)
	obstacle.rotation=PI/4
	for i in range(2): await physics_frame
	laser._physics_process(0)
	verify(laser.beam_lengths.x<32 and laser.beam_lengths.y<32,"diagonal laser clips on both sides")
	player.free()
	obstacle.free()
	laser.free()
	var world=load("res://worlds/world_1_levels/world_1_1.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	freeze(world.get_node("objs/player"))
	var screen=world.get_node("ScreenManager/screen_0")
	var group=load("res://componentes/laser_group.tscn").instantiate()
	group.position=Vector2(-5000,-5000)
	screen.add_child(group)
	var one=make_laser()
	var two=make_laser()
	group.add_child(one)
	group.add_child(two)
	two.position.y=20
	group.elapsed=group.off_time+group.warning_time+0.1
	one._physics_process(0)
	two._physics_process(0)
	verify(one.group==group and two.group==group,"automatic group membership")
	verify(one.phase==two.phase and one.phase==LaserCycle.Phase.ON,"shared group timeline")
	two.phase_offset=group.warning_time+0.2
	two._physics_process(0)
	verify(two.phase!=one.phase,"offset produces alternating sequence")
	group.pattern=LaserGroup.Pattern.SIMULTANEOUS
	two.phase_offset=0
	verify(group.member_offset(one)==group.member_offset(two),"simultaneous group preset")
	group.pattern=LaserGroup.Pattern.ALTERNATING
	verify(is_equal_approx(group.member_offset(two),(group.off_time+group.warning_time+group.on_time)/2),"alternating group preset")
	group.pattern=LaserGroup.Pattern.SEQUENCE
	group.sequence_step=0.5
	verify(group.member_offset(one)==0 and group.member_offset(two)==0.5,"sequence group preset")
	group.pattern=LaserGroup.Pattern.MANUAL
	one.stop_cycle()
	one._physics_process(0)
	verify(one.phase==LaserCycle.Phase.OFF and group.cycle_enabled,"individual member can be stopped")
	one.start_cycle()
	var button=load("res://componentes/laser_button.tscn").instantiate()
	button.targets.append(group)
	button.action=LaserButton.Action.STOP
	screen.add_child(button)
	button._on_body_entered(world.get_node("objs/player"))
	one._physics_process(0)
	verify(not group.cycle_enabled and one.phase==LaserCycle.Phase.OFF,"contact button stops group and extinguishes beam")
	button.reset_button()
	button.action=LaserButton.Action.START
	button.start_mode=LaserButton.StartMode.ALWAYS_ON
	button._on_body_entered(world.get_node("objs/player"))
	one._physics_process(0)
	verify(group.cycle_enabled and one.phase==LaserCycle.Phase.ON,"contact button starts group in selected mode")
	group.elapsed=10
	screen.deactivate()
	group._physics_process(1)
	verify(not group.screen_active and group.elapsed==0,"inactive screen cannot advance clock")
	screen.activate()
	verify(group.elapsed==0 and not button.interacted and group.runtime_mode==group.mode,"reentry resets group, mode and buttons")
	group.elapsed=10
	world.get_node("ScreenManager").player_die()
	verify(group.elapsed==0 and not button.interacted,"death resets group and buttons")
	group.mode=LaserCycle.Mode.ALWAYS_ON
	screen.reset_lasers()
	var actual_player=world.get_node("objs/player")
	actual_player.global_position=group.global_position+Vector2(8,0)
	actual_player.fuel=0
	for i in range(2): await physics_frame
	one._physics_process(0)
	verify(actual_player.position==world.get_node("ScreenManager").current_checkpoint.position and actual_player.fuel==actual_player.max_fuel,"beam invokes actual death, respawn and fuel restoration")
	world.free()
	var legacy=load("res://componentes/laser_shooter.tscn").instantiate()
	legacy.laser_time_on=4
	legacy.laser_cooldown=3
	legacy.turning_on_speed=2
	root.add_child(legacy)
	verify(legacy.on_time==4 and legacy.off_time==3 and legacy.warning_time==1,"legacy duration compatibility")
	verify(legacy.sample_phase(legacy.initial_delay)==LaserCycle.Phase.WARNING,"legacy starts with its original warning")
	legacy.free()
	print("LASER_CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
