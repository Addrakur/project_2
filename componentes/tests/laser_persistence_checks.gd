extends SceneTree
var failures:=0
var checks:=0
func verify(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func inspect_layout(scene:Node,label:String):
	var count=0
	for node in scene.find_children("*","",true,false):
		if not node is LaserBeam:continue
		count+=1
		var start=Vector2.ZERO
		var end=Vector2(200,0)
		if "Sequence/" in str(scene.get_path_to(node)):
			end=Vector2(0,62)
		elif "Diagonal/" in str(scene.get_path_to(node)):
			start=Vector2(-100,0)
			end=Vector2(100,0)
		verify(node.get_node("Start").position.is_equal_approx(start) and node.get_node("End").position.is_equal_approx(end),label+": marker layout "+str(scene.get_path_to(node)))
		verify(scene.is_editable_instance(node),label+": editable instance "+str(scene.get_path_to(node)))
	verify(count==17,label+": all 17 lasers present")
func _initialize():call_deferred("run")
func run():
	var packed=load("res://componentes/laser_patterns_test.tscn")
	for iteration in range(3):
		var instance=packed.instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
		inspect_layout(instance,"load "+str(iteration))
		root.add_child(instance)
		inspect_layout(instance,"ready "+str(iteration))
		var saved=PackedScene.new()
		verify(saved.pack(instance)==OK,"pack editor state "+str(iteration))
		var destination="user://laser_editor_roundtrip_"+str(iteration)+".tscn"
		verify(ResourceSaver.save(saved,destination)==OK,"save editor state "+str(iteration))
		instance.free()
		packed=ResourceLoader.load(destination,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE)
		verify(packed!=null,"reload editor state "+str(iteration))
	var final_instance=packed.instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	inspect_layout(final_instance,"final reload")
	final_instance.free()
	print("PERSISTENCE_CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
