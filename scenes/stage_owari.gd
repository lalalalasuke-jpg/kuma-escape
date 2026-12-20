extends RefCounted
# 「1日のおわり」。3つクリアで見られるおまけのお話（謎はなし、読むだけ）
# 流れ: 帰宅→おみやげ忘れ→秘密のレシピのココア→妹ぐまがからくり箱をあっさり開ける
#       →木彫りららすけ「これ貰っていい？」→ポケットの木彫りが並ぶ（見つけてないのは影）→後日マスターからメッセージ

var m
var hint_label := ""
var story_only := true      # main.gd: ヒント・持ち物を出さない

const FIRST_VIEW := "home"
const ITEMS := {}
const VIEWS := {
	"home": {"bg": "res://art/bg/asa_living.jpg", "spots": []},
	"cocoa": {"bg": "res://art/bg/owari_cocoa.jpg", "spots": []},
}
const KIBORI := [
	["kuma", "res://art/kibori/kibori_kuma.png"],
	["asa", "res://art/kibori/kibori_imouto.png"],
	["hiru", "res://art/kibori/kibori_inu.png"],
	["yoru", "res://art/kibori/kibori_hitsuji.png"],
]

var overlay := ""   # "" / "kibori" / "phone"


func view_bg(v: String) -> String:
	return VIEWS[v]["bg"]


func found_count() -> int:
	var n := 0
	for id in ["asa", "hiru", "yoru"]:
		if m.has_kibori(id):
			n += 1
	return n


func decorate(v: String, layer: Control) -> void:
	if v == "home":
		# 朝のリビングを、夜の色にする
		var night := ColorRect.new()
		night.color = Color(0.12, 0.08, 0.25, 0.45)
		night.size = Vector2(720, 540)
		night.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(night)
	if overlay == "kibori":
		_draw_kibori(layer)
	elif overlay == "phone":
		_draw_phone(layer)


func _dim(layer: Control) -> void:
	var d := ColorRect.new()
	d.color = Color(0.1, 0.07, 0.05, 0.55)
	d.size = Vector2(720, 540)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(d)


func _panel(layer: Control, r: Rect2, bg: Color, border: Color, w := 4, radius := 18) -> Panel:
	var p := Panel.new()
	var s: StyleBoxFlat = m._sbox(bg, border, w)
	s.set_corner_radius_all(radius)
	p.add_theme_stylebox_override("panel", s)
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(p)
	return p


# ポケットから出てきた木彫りを並べる。見つけていない木彫りは影（シルエット）
func _draw_kibori(layer: Control) -> void:
	_dim(layer)
	_panel(layer, Rect2(30, 60, 660, 420), Color("f3ead2"), m.BROWN)
	var w := 150.0
	var x0 := 60.0
	for i in KIBORI.size():
		var id: String = KIBORI[i][0]
		var got: bool = id == "kuma" or m.has_kibori(id)
		var t := TextureRect.new()
		t.texture = load(KIBORI[i][1])
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.position = Vector2(x0 + i * w, 110)
		t.size = Vector2(w - 10, 300)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not got:
			t.modulate = Color(0.28, 0.22, 0.18, 0.85)
		layer.add_child(t)
		if not got:
			var q: Label = m._label("？", 64, Color("f3ead2"))
			q.position = Vector2(x0 + i * w, 210)
			q.size = Vector2(w - 10, 90)
			layer.add_child(q)
	var cap: Label = m._label(Tr.f("小さな木彫り　%d／3", found_count()), 26, m.BROWN)
	cap.position = Vector2(30, 420)
	cap.size = Vector2(660, 40)
	layer.add_child(cap)


# 後日、スマホに届いたマスターからのメッセージ
func _draw_phone(layer: Control) -> void:
	_dim(layer)
	_panel(layer, Rect2(200, 20, 320, 505), Color("2e2622"), Color("1a1512"), 4, 36)
	_panel(layer, Rect2(214, 50, 292, 445), Color("f6f1e6"), Color("f6f1e6"), 0, 14)
	var icon := TextureRect.new()
	icon.texture = load("res://art/ch/hitsuji.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	icon.position = Vector2(226, 62)
	icon.size = Vector2(48, 48)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(icon)
	var nm: Label = m._label("喫茶店のマスター", 22, m.BROWN)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nm.position = Vector2(284, 70)
	nm.size = Vector2(220, 34)
	layer.add_child(nm)
	var y := 128.0
	for s in ["先日はありがとう。ココアはうまくいったかい？", "お客さんに話したら、ほかにも同じように困っている人がいるみたいだったよ。"]:
		var lines := ceili(Tr.t(s).length() / (11.0 if Tr.lang == "ja" else 21.0))
		var h := 30.0 + 29.0 * lines
		_panel(layer, Rect2(226, y, 268, h), Color("ffffff"), Color("d8ccb8"), 2, 14)
		var l: Label = m._label(s, 21)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = Vector2(240, y + 6)
		l.size = Vector2(242, h - 12)
		layer.add_child(l)
		y += h + 16


func _show(o: String) -> void:
	overlay = o
	m.goto_view(m.view)


func spot_enabled(_v: String, _s: String) -> bool:
	return false


func start() -> void:
	Snd.bgm("evening")
	m.say([
		["", "夜。骨董市と喫茶店をめぐって、くま紳士はお家に帰ってきた。"],
		["妹ぐま", "おかえり、お兄ちゃん！　おみやげは？"],
		["ららすけ", "おみやげ……。"],
		["ららすけ", "（……しまった。すっかり忘れていましたな）"],
		["妹ぐま", "……もしかして、忘れたの？"],
		["ららすけ", "い、いえいえ。とっておきがありますぞ。"],
		["ららすけ", "今夜は、秘密のレシピのココアをいれてさしあげましょう。"],
		["妹ぐま", "ひみつのレシピ？"],
		["ららすけ", "ええ。喫茶店のマスターの、とっておきです。"],
	], _cocoa)


func _cocoa() -> void:
	Snd.sfx("sizzle")
	m.say([
		["", "（コトコト……）"],
		["ららすけ", "「お砂糖は多めに」……と。ふむ、良い香りですな。"],
		["ららすけ", "おまたせしました。……おや？"],
		["妹ぐま", "ねえねえ、この箱なあに？"],
		["ららすけ", "骨董市のからくり箱ですな。それを開けるのは大変ですぞ。わたくしも、ずいぶん苦労して——"],
		["妹ぐま", "開いた。"],
		["ららすけ", "…………えっ。"],
	], _opened)


func _opened() -> void:
	Snd.sfx("pon")
	m.goto_view("cocoa")
	m.say([
		["妹ぐま", "中に、くまさんが入ってる！　お兄ちゃんにそっくり！"],
		["ららすけ", "ああ、それは骨董市の箱に入っていた木彫りで……。"],
		["妹ぐま", "これ、貰っていい？"],
		["ららすけ", "……ふふ。では、それがおみやげ、ということにしておきましょうか。"],
		["妹ぐま", "やったぁ！"],
	], _pocket)


func _pocket() -> void:
	var n := found_count()
	if n == 0:
		_show("kibori")
		Snd.sfx("paper")
		m.say([
			["ららすけ", "それにしても、よくできた木彫りですな……。"],
			["ららすけ", "……そういえば今日、どこかで同じような木彫りを見たような……？"],
			["", "（3つのステージのどこかに、小さな木彫りが隠れているかも）"],
		], _later)
		return
	m.say([["ららすけ", "おや？　ポケットに何か……？"]], func():
		_show("kibori")
		Snd.sfx("secret")
		var lines := []
		if n == 3:
			lines = [
				["ららすけ", "今日出会った方々が、みんなそろいましたな。"],
				["ららすけ", "……ふふ。にぎやかな1日でした。"],
			]
		else:
			lines = [
				["ららすけ", "今日出会った方々の木彫りですな。"],
				["ららすけ", "……ほかにも、どこかに隠れていたような？"],
			]
		m.say(lines, _later))


func _later() -> void:
	_show("")
	m.say([["", "——後日。"]], func():
		_show("phone")
		Snd.sfx("msg")
		m.say([
			["", "喫茶店のマスターから、メッセージが届いた。"],
			["ららすけ", "……ほう。開かずの戸棚や金庫で困っている方が、ほかにも……。"],
			["ららすけ", "これはまた、腕が鳴りますな。"],
		], m.finish_ending))


func hint() -> Array:
	return []


func on_empty(_v: String) -> void:
	pass


func on_tap(_v: String, _s: String) -> void:
	pass


func on_use(_v: String, _s: String, _i: String) -> void:
	pass


func on_look(_i: String) -> void:
	pass
