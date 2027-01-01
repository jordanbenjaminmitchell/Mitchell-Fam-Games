extends SceneTree
func _initialize():
	for f in DirAccess.get_files_at("res://alchemy/scripts"):
		if f.ends_with(".gd"): load("res://alchemy/scripts/" + f)
	quit()
