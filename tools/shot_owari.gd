extends SceneTree
# 「1日のおわり」を、木彫り0・2・3個の3パターンで読み進めて画面を撮る
#   godot --path . --resolution 720x1280 --script tools/shot_owari.gd

var m


func _shot(name: String) -> void:
	for f in 4:
		await process_frame
	root.get_texture().get_image().save_png("res://build/shots/owari_%s.png" % name)


# 会話を、名前に key を含む行が出るまで（なければ最後まで）進める
func _until(key: String) -> void:
	while m.talking() and not (key != "" and key in str(m.talk_q[0][1])):
		m._talk_next()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	m = load("res://scenes/main.tscn").instantiate()
	m.save_path = "user://test_save.cfg"
	root.add_child(m)
	await _shot("title0")
	for pat in [[], ["asa", "yoru"], ["asa", "hiru", "yoru"]]:
		var tag := str(pat.size())
		m.save = ConfigFile.new()
		for id in ["asa", "hiru", "yoru"]:
			m.save.set_value("clear", id, true)
			m.save.set_value("kibori", id, pat.has(id))
		m.title()
		if tag == "0":
			await _shot("title_before")
		m.start_stage("owari")
		if tag == "0":
			await _shot("1_home")
			_until("苦労")
			await _shot("2_box")
			_until("貰っていい")
			await _shot("3_cocoa")
		_until("見たような" if tag == "0" else "方々")
		await _shot("4_kibori_" + tag)
		if tag == "3":
			_until("ほう")
			await _shot("5_phone")
		_until("")
		print("ending seen: ", m.seen_ending())
		await _shot("6_end_" + tag)
	m.title()
	await _shot("title_after")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_save.cfg"))
	print("missing_en: ", Tr.missing.keys())
	quit()
