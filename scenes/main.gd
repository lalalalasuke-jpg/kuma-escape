extends Node2D
# くま紳士の脱出日和の本体。
# タイトル・ステージの画面（絵・メッセージ・持ち物）・会話・セーブを受け持つ。
# ステージごとの中身（調べたときのセリフや謎）は scenes/stage_*.gd に書く。

const INK := Color("3a2a20")
const BROWN := Color("5a4636")
const ACCENT := Color("a0522d")
const PAPER := Color("f3ead2")

const SCENE_Y := 100.0               # 絵（720×540）の上のはし
const SC := 720.0 / 2304.0           # 元の絵（2304×1728）→ 画面 の倍率
const STAGE_FILES := {
	"asa": "res://scenes/stage_asa.gd",
	"hiru": "res://scenes/stage_hiru.gd",
	"yoru": "res://scenes/stage_yoru.gd",
	"owari": "res://scenes/stage_owari.gd",
}
# 話すときに絵の右に出す立ち絵
const CH_FILES := {
	"店主": "res://art/ch/inu.png",
	"マスター": "res://art/ch/hitsuji.png",
	"妹ぐま": "res://art/ch/imouto.png",
}
const STAGE_NAMES := {"asa": "朝・お家", "hiru": "昼・骨董市", "yoru": "晩・閉店後の喫茶店", "owari": "1日のおわり"}
const STAGE_ORDER := ["asa", "hiru", "yoru"]
# ステージの曲（tools/make_sounds.py で作るオルゴールの曲。昼の骨董市＝神社だけ和風）
const STAGE_BGM := {"asa": "asa", "hiru": "hiru", "yoru": "yoru", "owari": "owari"}
var save_path := "user://save.cfg"   # テストのときは別のファイルにする

var ui: CanvasLayer
var root: Control
var save := ConfigFile.new()

# ステージ中の状態
var stage: RefCounted
var stage_id := ""
var view := ""                 # いま見ている画面（部屋・アップ）
var items: Array = []          # 持ち物（id の並び）
var selected := ""             # 選んでいる持ち物
var flags := {}                # ステージの進み具合

# 画面の部品
var scene_img: TextureRect
var deco: Control              # 絵の上に重ねるもの（木彫りなど）
var back_btn: Button
var msg_name: Label
var msg_text: Label
var msg_mark: Label
var inv_row: HBoxContainer
var inv_info: Label
var tap_catch: Button
var portrait: TextureRect
var vreg := Rect2(0, 0, 2304, 1728)   # いまの画面に映している、元の絵の範囲（アップは一部を切り出す）

# 会話
var talk_q: Array = []
var talk_cb := Callable()


func _ready() -> void:
	save.load(save_path)
	Tr.lang = str(save.get_value("settings", "lang", "ja" if OS.get_locale_language() == "ja" else "en"))
	Snd.on = bool(save.get_value("settings", "sound", true))
	if OS.get_environment("KE_LANG") != "":   # テスト用（KE_LANG=en で英語）
		Tr.lang = OS.get_environment("KE_LANG")
	ui = CanvasLayer.new()
	add_child(ui)
	title()


# ---------------------------------------------------------------- 部品
func _clear() -> Control:
	if root:
		root.queue_free()
	root = Control.new()
	root.size = Vector2(720, 1280)
	ui.add_child(root)
	var bg := ColorRect.new()
	bg.color = PAPER
	bg.size = Vector2(720, 1280)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	return root


func _label(s: String, size: int, col := INK) -> Label:
	var l := Label.new()
	l.text = Tr.t(s)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _sbox(bg: Color, border: Color, w := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(w)
	s.set_corner_radius_all(14)
	return s


func _button(s: String, size := 30, w := 520.0, h := 88.0) -> Button:
	var b := Button.new()
	b.text = Tr.t(s)
	b.custom_minimum_size = Vector2(w, h)
	b.size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_disabled_color", Color("a89a88"))
	b.add_theme_stylebox_override("normal", _sbox(Color("fffaf0"), BROWN))
	b.add_theme_stylebox_override("hover", _sbox(Color("fff3dc"), BROWN))
	b.add_theme_stylebox_override("pressed", _sbox(Color("f0e0c0"), BROWN))
	b.add_theme_stylebox_override("disabled", _sbox(Color("eee6d6"), Color("c8b8a0")))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


func _tex(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null


# ---------------------------------------------------------------- セーブ
func is_clear(id: String) -> bool:
	return save.get_value("clear", id, false)


func has_kibori(id: String) -> bool:
	return save.get_value("kibori", id, false)


# 「1日のおわり」を見たか。木彫りのことは、これを見るまで画面に出さない（隠し要素なので）
func seen_ending() -> bool:
	return save.get_value("story", "ending", false)


func _save() -> void:
	save.save(save_path)


# ---------------------------------------------------------------- タイトル
func title() -> void:
	stage = null
	Snd.bgm("asa")
	_clear()
	var y := 380.0
	var head := _tex("res://art/title/header.png" if Tr.lang == "ja" else "res://art/title/header_en.png")   # 表紙の絵（note・itch と同じ。tools/make_cover.py で作る）
	if head:
		var h := TextureRect.new()
		h.texture = head
		h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		h.stretch_mode = TextureRect.STRETCH_SCALE
		h.position = Vector2(0, 100)
		h.size = Vector2(720, 720.0 * head.get_height() / head.get_width())
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(h)
		var sub := _label("朝・昼・晩、どこからでも遊べます", 26, Color("8a6a5a"))
		sub.position = Vector2(0, h.position.y + h.size.y + 26)
		sub.size = Vector2(720, 40)
		root.add_child(sub)
		y = sub.position.y + 80
	else:
		var t := _label("くま紳士の脱出日和", 44, BROWN)
		t.position = Vector2(0, 170)
		t.size = Vector2(720, 70)
		root.add_child(t)
		var sub := _label("朝・昼・晩、どこからでも遊べます", 26, Color("8a6a5a"))
		sub.position = Vector2(0, 250)
		sub.size = Vector2(720, 40)
		root.add_child(sub)
	for id in STAGE_ORDER:
		var mark := "★ " if is_clear(id) else ""
		var kb := ""
		if seen_ending():   # 「1日のおわり」を見たあとは、どのステージの木彫りがまだかわかるように
			kb = "　木彫り：○" if has_kibori(id) else "　木彫り：？"
		var b := _button(mark + Tr.t(STAGE_NAMES[id]) + Tr.t(kb), 32 if Tr.lang == "ja" else 28, 560, 110)
		b.position = Vector2(80, y)
		if STAGE_FILES.has(id):
			b.pressed.connect(start_stage.bind(id))
		else:
			b.disabled = true
			b.text = Tr.t(STAGE_NAMES[id]) + Tr.t("（じゅんびちゅう）")
		root.add_child(b)
		y += 140
	var all_clear := STAGE_ORDER.all(func(i): return is_clear(i))
	var e := _button("1日のおわり" if all_clear else "？？？（3つクリアで見られます）", 28, 560, 90)
	e.position = Vector2(80, y + 20)
	e.disabled = not all_clear
	# ことばの切り替え
	var lg := _button("English" if Tr.lang == "ja" else "日本語", 24, 150, 60)
	lg.position = Vector2(550, 20)
	lg.pressed.connect(func():
		Snd.sfx("click")
		Tr.lang = "en" if Tr.lang == "ja" else "ja"
		save.set_value("settings", "lang", Tr.lang)
		_save()
		title())
	root.add_child(lg)
	# 音のオン・オフ
	var snd := _button("♪" if Snd.on else "♪ off", 24, 110, 60)
	snd.position = Vector2(430, 20)
	snd.pressed.connect(func():
		Snd.toggle()
		save.set_value("settings", "sound", Snd.on)
		_save()
		snd.text = "♪" if Snd.on else "♪ off")
	root.add_child(snd)
	e.pressed.connect(start_stage.bind("owari"))
	root.add_child(e)


# ---------------------------------------------------------------- ステージ
func start_stage(id: String) -> void:
	Snd.sfx("click")
	stage_id = id
	items = []
	selected = ""
	flags = {}
	Snd.bgm(STAGE_BGM[id])
	stage = load(STAGE_FILES[id]).new()
	stage.m = self
	_build_stage_ui()
	goto_view(stage.FIRST_VIEW)
	stage.start()


func _build_stage_ui() -> void:
	_clear()
	# 上のバー
	var name_l := _label(STAGE_NAMES[stage_id], 28, BROWN)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_l.position = Vector2(24, 28)
	name_l.size = Vector2(360, 44)
	root.add_child(name_l)
	var story_only: bool = "story_only" in stage   # 「1日のおわり」は読むだけ（ヒント・持ち物なし）
	if not story_only:
		var hint := _button(stage.hint_label, 24, 150, 64)
		hint.position = Vector2(400, 18)
		hint.pressed.connect(_on_hint)
		root.add_child(hint)
	var quit := _button("タイトル", 24, 130, 64)
	quit.position = Vector2(566, 18)
	quit.pressed.connect(_on_quit)
	root.add_child(quit)
	# 絵
	scene_img = TextureRect.new()
	scene_img.position = Vector2(0, SCENE_Y)
	scene_img.size = Vector2(720, 540)
	scene_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene_img.stretch_mode = TextureRect.STRETCH_SCALE
	scene_img.mouse_filter = Control.MOUSE_FILTER_STOP
	scene_img.gui_input.connect(_on_scene_input)
	root.add_child(scene_img)
	deco = Control.new()
	deco.position = Vector2(0, SCENE_Y)
	deco.size = Vector2(720, 540)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(deco)
	portrait = TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.position = Vector2(470, SCENE_Y + 120)
	portrait.size = Vector2(240, 420)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.visible = false
	root.add_child(portrait)
	back_btn = _button("← もどる", 26, 200, 64)
	back_btn.position = Vector2(20, SCENE_Y + 540 + 14)
	back_btn.pressed.connect(_on_back)
	root.add_child(back_btn)
	# メッセージ
	var panel := Panel.new()
	panel.position = Vector2(20, 740)
	panel.size = Vector2(680, 250)
	panel.add_theme_stylebox_override("panel", _sbox(Color(1, 0.98, 0.94), BROWN, 4))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	msg_name = _label("", 28, ACCENT)
	msg_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	msg_name.position = Vector2(48, 756)
	msg_name.size = Vector2(620, 40)
	root.add_child(msg_name)
	msg_text = _label("", 30)
	msg_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	msg_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	msg_text.position = Vector2(48, 800)
	msg_text.size = Vector2(624, 150)
	root.add_child(msg_text)
	msg_mark = _label("▼", 22, Color("8a6a5a"))
	msg_mark.position = Vector2(640, 950)
	msg_mark.size = Vector2(40, 30)
	root.add_child(msg_mark)
	# 持ち物
	inv_row = null
	if story_only:
		inv_info = null
		_add_tap_catch()
		return
	var inv_t := _label("持ち物", 24, Color("8a6a5a"))
	inv_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	inv_t.position = Vector2(28, 1004)
	inv_t.size = Vector2(200, 34)
	root.add_child(inv_t)
	inv_row = HBoxContainer.new()
	inv_row.position = Vector2(24, 1042)
	inv_row.add_theme_constant_override("separation", 10)
	root.add_child(inv_row)
	inv_info = _label("", 24, Color("6a5040"))
	inv_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	inv_info.position = Vector2(28, 1170)
	inv_info.size = Vector2(664, 80)
	root.add_child(inv_info)
	_add_tap_catch()
	_refresh_inv()


# 会話中に画面のどこを押しても次へ進むための、透明なボタン
func _add_tap_catch() -> void:
	tap_catch = Button.new()
	tap_catch.flat = true
	tap_catch.position = Vector2.ZERO
	tap_catch.size = Vector2(720, 1280)
	tap_catch.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	tap_catch.pressed.connect(_talk_next)
	tap_catch.visible = false
	root.add_child(tap_catch)


func goto_view(v: String) -> void:
	view = v
	var info: Dictionary = stage.VIEWS[v]
	var tex := _tex(stage.view_bg(v))
	if info.has("region"):
		# 部屋の絵の一部を切り出して、アップの画面にする
		var r: Array = info["region"]
		vreg = Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1])
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = vreg
		scene_img.texture = at
	else:
		vreg = Rect2(0, 0, 2304, 1728)
		scene_img.texture = tex
	back_btn.visible = info.get("back", "") != ""
	for c in deco.get_children():
		c.queue_free()
	stage.decorate(v, deco)


# 元の絵の座標 → 画面（絵の左上が 0,0）の座標
func to_screen(v: Vector2) -> Vector2:
	return (v - vreg.position) * (720.0 / vreg.size.x)


func to_screen_rect(r: Array) -> Rect2:
	var a := to_screen(Vector2(r[0], r[1]))
	var b := to_screen(Vector2(r[2], r[3]))
	return Rect2(a, b - a)


func to_orig(v: Vector2) -> Vector2:
	return vreg.position + v * (vreg.size.x / 720.0)


func _on_back() -> void:
	if talking():
		return
	Snd.sfx("tap")
	goto_view(stage.VIEWS[view]["back"])


func _on_quit() -> void:
	Snd.sfx("click")
	title()


func _on_hint() -> void:
	if talking():
		return
	Snd.sfx("paper")
	say(stage.hint())


# 絵をタップしたとき。元の絵の座標にもどして、どこを押したか調べる
func _on_scene_input(ev: InputEvent) -> void:
	if talking():
		return
	# ドラッグで回す仕掛け（コーヒーミル・金庫のダイヤル）は、ステージが先に受け取る
	if ev is InputEventMouse and stage.has_method("on_pointer") and stage.on_pointer(view, ev, to_orig(ev.position)):
		return
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	tap_at(to_orig(ev.position))


# 元の絵の座標 p をタップしたことにして、そこにあるものを調べる（または持ち物を使う）
func tap_at(p: Vector2) -> void:
	var hit := ""
	for s in stage.VIEWS[view]["spots"]:
		var r: Array = s[1]
		if p.x >= r[0] and p.x <= r[2] and p.y >= r[1] and p.y <= r[3]:
			hit = s[0]
			break
	if not stage.spot_enabled(view, hit):
		hit = ""
	Snd.sfx("tap")
	if hit == "":
		stage.on_empty(view)
	elif selected != "":
		var item := selected
		_select("")
		stage.on_use(view, hit, item)
	else:
		stage.on_tap(view, hit)


# ---------------------------------------------------------------- 会話（メッセージ欄）
# lines は [["名前", "文"], ...]。名前 "" は地の文。cb は全部読んだあとに呼ぶ
func say(lines: Array, cb := Callable()) -> void:
	talk_q.append_array(lines)
	if cb.is_valid():
		talk_cb = cb
	if not tap_catch.visible:
		tap_catch.visible = true
		_show_line()


func talking() -> bool:
	return tap_catch != null and tap_catch.visible


func _show_line() -> void:
	var l: Array = talk_q[0]
	msg_name.text = Tr.t(l[0])
	msg_text.text = Tr.t(l[1])
	msg_mark.visible = true
	if CH_FILES.has(l[0]):
		portrait.texture = _tex(CH_FILES[l[0]])
		portrait.visible = true
	elif l[0] != "":
		portrait.visible = false


func _talk_next() -> void:
	talk_q.pop_front()
	if talk_q.is_empty():
		tap_catch.visible = false
		msg_mark.visible = false
		portrait.visible = false
		var cb := talk_cb
		talk_cb = Callable()
		if cb.is_valid():
			cb.call()
		return
	Snd.sfx("tap", 1.2)
	_show_line()


# ---------------------------------------------------------------- 持ち物
func has(item: String) -> bool:
	return items.has(item)


func give(item: String) -> void:
	if not items.has(item):
		items.append(item)
	Snd.sfx("good")
	_refresh_inv()


func take(item: String) -> void:
	items.erase(item)
	if selected == item:
		selected = ""
	_refresh_inv()


func _select(item: String) -> void:
	selected = item
	_refresh_inv()


func _refresh_inv() -> void:
	if inv_row == null:
		return
	for c in inv_row.get_children():
		c.queue_free()
	for i in 6:
		var b := Button.new()
		b.custom_minimum_size = Vector2(102, 112)
		var on: bool = i < items.size() and items[i] == selected
		b.add_theme_stylebox_override("normal", _sbox(Color("fff3dc") if on else Color("fffaf0"), ACCENT if on else Color("c8b8a0"), 5 if on else 3))
		b.add_theme_stylebox_override("hover", _sbox(Color("fff3dc"), ACCENT if on else BROWN, 5 if on else 3))
		b.add_theme_stylebox_override("pressed", _sbox(Color("f0e0c0"), BROWN))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		if i < items.size():
			var id: String = items[i]
			var ic := TextureRect.new()
			ic.texture = _tex(stage.ITEMS[id]["icon"])
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.position = Vector2(9, 12)
			ic.size = Vector2(84, 88)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(ic)
			b.pressed.connect(_on_item.bind(id))
		else:
			b.disabled = true
			b.add_theme_stylebox_override("disabled", _sbox(Color("f6eedd"), Color("ddd0bb")))
		inv_row.add_child(b)
	if selected != "":
		inv_info.text = Tr.f("%s を選んでいます。使いたいところをタップ（もう一度押すと調べる）", stage.ITEMS[selected]["name"])
	else:
		inv_info.text = ""


func _on_item(id: String) -> void:
	if talking():
		return
	Snd.sfx("click")
	if selected == id:
		_select("")
		stage.on_look(id)
	else:
		_select(id)


# ---------------------------------------------------------------- クリア・木彫り
func found_kibori() -> void:
	save.set_value("kibori", stage_id, true)
	_save()
	Snd.sfx("secret")


func clear_stage() -> void:
	save.set_value("clear", stage_id, true)
	_save()
	Snd.sfx("jingle")
	_clear()
	var t := _label(Tr.f("%s　クリア！", STAGE_NAMES[stage_id]), 44 if Tr.lang == "ja" else 36, BROWN)
	t.position = Vector2(0, 360)
	t.size = Vector2(720, 70)
	root.add_child(t)
	if seen_ending():   # 木彫りのことは「1日のおわり」を見たあとだけ
		var kb := has_kibori(stage_id)
		var s := _label("小さな木彫り：見つけた！" if kb else "小さな木彫り：まだ見つけていない……どこかにあるかも？", 28, ACCENT if kb else Color("8a6a5a"))
		s.position = Vector2(40, 470)
		s.size = Vector2(640, 90)
		root.add_child(s)
	var b := _button("タイトルへ", 32)
	b.position = Vector2(100, 640)
	b.pressed.connect(title)
	root.add_child(b)


# 「1日のおわり」を読み終えたとき
func finish_ending() -> void:
	save.set_value("story", "ending", true)
	_save()
	Snd.sfx("jingle")
	_clear()
	var t := _label("おしまい", 56, BROWN)
	t.position = Vector2(0, 300)
	t.size = Vector2(720, 80)
	root.add_child(t)
	var s := _label("くま紳士の1日に、おつきあいいただき\nありがとうございました", 28, Color("6a5040"))
	s.position = Vector2(40, 410)
	s.size = Vector2(640, 100)
	root.add_child(s)
	var n := 0
	for id in ["asa", "hiru", "yoru"]:
		if has_kibori(id):
			n += 1
	var k := _label(Tr.f("小さな木彫り　%d／3", n) + ("" if n == 3 else Tr.t("\nタイトルで、どのステージにまだ隠れているか見られます")), 26, ACCENT)
	k.position = Vector2(40, 540)
	k.size = Vector2(640, 100)
	root.add_child(k)
	var b := _button("タイトルへ", 32)
	b.position = Vector2(100, 700)
	b.pressed.connect(title)
	root.add_child(b)
