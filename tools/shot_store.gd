extends SceneTree
# 投稿ページ用のスクショ（まっさらなセーブのタイトル・金庫ダイヤル）。KE_LANG=en で英語
#   godot --path . --resolution 720x1280 --script tools/shot_store.gd

var m


func _shot(name: String) -> void:
	for f in 4:
		await process_frame
	root.get_texture().get_image().save_png("res://docs/store/images/%s_%s.png" % [name, Tr.lang])


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://store_save.cfg"))
	m = load("res://scenes/main.tscn").instantiate()
	m.save_path = "user://store_save.cfg"
	root.add_child(m)
	await _shot("1_title")
	m.start_stage("yoru")
	while m.talking():
		m._talk_next()
	m.flags["lit"] = true
	m.flags["kibori"] = true
	m.goto_view("todana")
	m.msg_text.text = ""
	m.msg_name.text = ""
	await _shot("6_dial")
	quit()
