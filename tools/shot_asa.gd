extends SceneTree
# 朝ステージを最後まで自動で遊んで、途中の画面を撮る
#   godot --path . --resolution 720x1280 --script tools/shot_asa.gd

var m


func _shot(name: String) -> void:
	for f in 4:
		await process_frame
	root.get_texture().get_image().save_png("res://build/shots/asa_%s.png" % name)


func _hint() -> void:
	print("HINT ", m.flags.keys(), " -> ", m.stage.hint())


func _read_all() -> void:
	while m.talking():
		m._talk_next()


# 元の絵の座標 (x, y) をタップしたことにする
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
	m.save = ConfigFile.new()   # まっさらな状態で
	m.save_path = "user://test_save.cfg"   # 本物のセーブは上書きしない
	await _shot("0_title")
	m.start_stage("asa")
	await _shot("1_start")
	_read_all()
	_hint()
	_tap(1000, 1100)          # 置き手紙
	m._talk_next()
	await _shot("2_note")
	_read_all()
	_hint()
	_tap(2150, 1500)          # 箱（カギなし）
	_read_all()
	_tap(350, 880)            # 左のクッション
	_read_all()
	await _shot("3_heart")
	_hint()
	m._on_item("heart_key")   # 選ぶ
	await _shot("4_selected")
	_tap(1950, 1400)          # 箱に使う
	_read_all()
	await _shot("5_omocha")
	_hint()
	_tap(1100, 1000)          # ねこ
	m._talk_next()
	m._talk_next()
	m._talk_next()
	await _shot("6_memo")
	_read_all()
	m._on_back()
	_tap(540, 530)            # 木彫り
	_read_all()
	_hint()
	_tap(1950, 400)           # ドア
	_read_all()
	await _shot("7_clear")
	print("flags=", m.flags, " items=", m.items)
	print("missing_en: ", Tr.missing.keys())
	quit()
