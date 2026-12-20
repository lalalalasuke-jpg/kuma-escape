extends SceneTree
# 昼ステージを自動で遊んで画面を撮る
#   godot --path . --resolution 720x1280 --script tools/shot_hiru.gd

var m


func _shot(name: String) -> void:
	for f in 4:
		await process_frame
	root.get_texture().get_image().save_png("res://build/shots/hiru_%s.png" % name)


func _read_all() -> void:
	while m.talking():
		m._talk_next()


func _tap(x: float, y: float) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(x, y) * m.SC
	m._on_scene_input(ev)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	m.save = ConfigFile.new()
	m.save_path = "user://test_save.cfg"
	await _shot("0_title")
	m.start_stage("hiru")
	m._talk_next()
	m._talk_next()
	await _shot("1_tenshu")
	_read_all()
	_tap(1500, 1180)          # 虫めがね
	_read_all()
	_tap(1150, 1100)          # 箱
	_read_all()
	for i in [0, 1, 2]:       # 虫めがねで3枚とも見る
		m._on_item("mushi")
		_tap([800, 1270, 1580][i], 580)
		_read_all()
	_tap(800, 580)            # まちがい（左から）
	_read_all()
	for x in [1270, 800, 1580]:   # まん中→左→右
		_tap(x, 580)
		await _shot("2_slide")
		_read_all()
	await _shot("3_dials")
	for i in 3:               # 月・花・鳥
		for k in [1, 2, 3][i]:
			_tap([780, 1150, 1520][i], 1140)
	m._talk_next()
	m._talk_next()
	m._talk_next()
	await _shot("4_open")
	_read_all()
	await _shot("5_after")
	_read_all()
	print("flags=", m.flags, " items=", m.items)
	print("missing_en: ", Tr.missing.keys())
	quit()
