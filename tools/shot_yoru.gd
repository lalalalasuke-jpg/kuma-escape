extends SceneTree
# 晩ステージを自動で遊んで画面を撮る
#   godot --path . --resolution 720x1280 --script tools/shot_yoru.gd

var m


func _shot(name: String) -> void:
	for f in 4:
		await process_frame
	root.get_texture().get_image().save_png("res://build/shots/yoru_%s.png" % name)


func _read_all() -> void:
	while m.talking():
		m._talk_next()


func _ev_btn(o: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = m.to_screen(o)
	m._on_scene_input(ev)


func _tap(x: float, y: float) -> void:
	_ev_btn(Vector2(x, y), true)
	_ev_btn(Vector2(x, y), false)


func _move(o: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = m.to_screen(o)
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	m._on_scene_input(ev)


# center のまわりを、時計まわり(dir=1)/反時計まわり(dir=-1)に回す。until が true になったら止める
func _turn(center: Vector2, r: float, dir: int, until: Callable, max_steps := 400) -> void:
	var a := -PI / 2.0
	_ev_btn(center + Vector2(cos(a), sin(a)) * r, true)
	var n := 0
	while n < max_steps:
		a += dir * 0.1
		_move(center + Vector2(cos(a), sin(a)) * r)
		n += 1
		if n > 8 and until.call():
			break
	_ev_btn(center + Vector2(cos(a), sin(a)) * r, false)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	m.save = ConfigFile.new()
	m.save_path = "user://test_save.cfg"
	await _shot("0_title")
	m.start_stage("yoru")
	_read_all()
	await _shot("1_dark")
	_tap(790, 1460)            # 引き出し → マッチ
	_read_all()
	m._on_item("matches")
	_tap(300, 1100)            # ランプ
	_read_all()
	await _shot("2_lit")
	_tap(1850, 900)            # 戸棚（マスターの話）
	_read_all()
	m._on_back()
	_tap(590, 1000)            # ミル
	_read_all()
	await _shot("3_mill")
	var y = self
	_turn(Vector2(590, 1010), 150, 1, func(): return y.m.flags.get("ground", false))
	_read_all()
	_tap(650, 1230)            # ミルの引き出し
	_read_all()
	m._on_item("gear")
	m._on_item("gear")         # 調べる → T字
	_read_all()
	m._on_back()
	_tap(770, 600)             # 柱時計
	_read_all()
	m._on_item("t_key")
	_tap(1487, 668)
	_read_all()
	await _shot("4_tokei")
	_tap(1120, 1180)           # 振り子の扉
	_read_all()
	m._on_back()
	_tap(1060, 710)            # 写真
	_read_all()
	_tap(1060, 710)            # 裏返す
	await _shot("5_photo")
	_read_all()
	m._on_back()
	_tap(570, 850)             # 木彫り
	_read_all()
	_tap(1850, 900)            # 戸棚
	_read_all()
	await _shot("6_todana")
	_turn(Vector2(850, 891), 180, 1, func(): return y.m.stage.ring.top_number() == 4)
	_read_all()
	print("after R: ", m.stage.dial_hist)
	_turn(Vector2(850, 891), 180, -1, func(): return y.m.stage.ring.top_number() == 12)
	print("after L: ", m.stage.dial_hist)
	await _shot("7_dial")
	_read_all()
	m._on_item("old_key")
	_tap(850, 1320)
	m._talk_next()
	await _shot("8_open")
	_read_all()
	print("flags=", m.flags, " items=", m.items)
	print("missing_en: ", Tr.missing.keys())
	quit()
