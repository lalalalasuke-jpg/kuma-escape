extends RefCounted
# 晩・閉店後の喫茶店（15〜20分）
# 流れ: 暗い店内 → カウンターの引き出しのマッチ → ランプ（明るくなる）
#   → コーヒーミルのハンドルをぐるぐる（3回転）→ ミルの引き出しに「歯車のようなもの」
#   → 持ち物で調べるとT字のゼンマイ巻きに → 柱時計の横の歯車の穴にさして巻く → 振り子の扉が開いてメモ
#   → メモ「開店の日。右へ月、左へ日」＋ 壁の写真の裏「4月12日」→ 戸棚の金庫ダイヤル 右へ4・左へ12
#   → カギ穴に昼の古いカギ → 秘密のレシピ
# 隠し: 左の棚に小さなマスターの木彫り（明るくしてから）

var m   # main.gd
var hint_label := "マスター"

const DialRing := preload("res://scenes/dial_ring.gd")

const FIRST_VIEW := "cafe"
const ITEMS := {
	"old_key": {"name": "古い小さなカギ", "icon": "res://art/items/old_key.png"},
	"matches": {"name": "マッチ", "icon": "res://art/items/matches.png"},
	"gear": {"name": "歯車のようなもの", "icon": "res://art/items/gear.png"},
	"t_key": {"name": "ゼンマイ巻き", "icon": "res://art/items/t_key.png"},
	"note": {"name": "時計の中のメモ", "icon": "res://art/items/note.png"},
}
const VIEWS := {
	"cafe": {"bg": "res://art/bg/yoru_cafe.jpg", "spots": [
		["kibori", [530, 790, 620, 890]],
		["photo", [988, 629, 1144, 796]],
		["drawer", [666, 1373, 915, 1560]],
		["mill", [430, 870, 750, 1310]],
		["lamp", [192, 858, 400, 1362]],
		["tokei", [692, 416, 858, 780]],
		["reg", [993, 920, 1243, 1144]],
		["case", [1113, 853, 1461, 1139]],
		["todana", [1643, 380, 2064, 1336]],
		["door", [1331, 437, 1638, 998]],
		["win", [2064, 416, 2304, 967]],
		["shelf", [0, 187, 666, 1144]],
		["ceiling", [0, 0, 2304, 420]],
		["counter", [0, 1000, 1650, 1728]],
	]},
	"mill": {"bg": "res://art/bg/yoru_cafe_lamp.jpg", "back": "cafe", "region": [270, 780, 910, 1260], "spots": [
		["mill_drawer", [570, 1170, 730, 1290]],
		["mill", [420, 830, 760, 1170]],
		["lamp", [270, 850, 420, 1260]],
	]},
	"photo": {"bg": "res://art/bg/yoru_cafe_lamp.jpg", "back": "cafe", "region": [916, 600, 1216, 825], "spots": [
		["photo", [960, 610, 1170, 815]],
	]},
	"tokei": {"bg": "res://art/bg/yoru_tokei.jpg", "back": "cafe", "spots": [
		["side", [1420, 570, 1550, 770]],
		["pdoor", [900, 931, 1347, 1420]],
		["face", [905, 421, 1342, 863]],
		["body", [780, 180, 1600, 1650]],
	]},
	"todana": {"bg": "res://art/bg/yoru_todana.jpg", "back": "cafe", "region": [250, 560, 1450, 1460], "spots": [
		["keyhole", [770, 1196, 930, 1456]],
		["dial", [600, 640, 1100, 1140]],
		["door", [250, 560, 1450, 1460]],
	]},
}
const DIAL_CENTER := Vector2(850, 891)
const MILL_CENTER := Vector2(590, 1010)
const GEAR_HOLE := Vector2(1487, 668)
const KIBORI_RECT := [545, 800, 605, 884]
const ANSWER := [["R", 4], ["L", 12]]

var empty_i := 0
const EMPTY_LINES := [
	"とくに何もなさそうですな。",
	"コーヒーの香りが残っておりますな……。いや、ここには何もありません。",
	"ふむ。ここではないようですな。",
]
var dial_rot := 0.0
var dial_hist: Array = []
var ring: Control
var readout: Label
var drag_on := false
var drag_last := 0.0
var drag_sum := 0.0
var mill_sum := 0.0
var mill_step := 0


func lit() -> bool:
	return m.flags.get("lit", false)


func view_bg(v: String) -> String:
	if v == "cafe" and lit():
		return "res://art/bg/yoru_cafe_lamp.jpg"
	return VIEWS[v]["bg"]


func spot_enabled(v: String, id: String) -> bool:
	if id == "kibori":
		return lit() and not m.flags.get("kibori", false)
	return true


func _rect(layer: Control, r: Array, col: Color) -> ColorRect:
	var c := ColorRect.new()
	var rr: Rect2 = m.to_screen_rect(r)
	c.position = rr.position
	c.size = rr.size
	c.color = col
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(c)
	return c


func _img(layer: Control, path: String, r: Array) -> void:
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var rr: Rect2 = m.to_screen_rect(r)
	t.position = rr.position
	t.size = rr.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(t)


func decorate(v: String, layer: Control) -> void:
	ring = null
	readout = null
	match v:
		"cafe":
			if lit():
				if not m.flags.get("kibori", false):
					_img(layer, "res://art/kibori/kibori_hitsuji.png", KIBORI_RECT)
			else:
				_rect(layer, [0, 0, 2304, 1728], Color(0.02, 0.02, 0.07, 0.82))
		"tokei":
			if m.flags.get("wound", false):
				_img(layer, "res://art/items/t_key.png", [GEAR_HOLE.x - 70, GEAR_HOLE.y - 80, GEAR_HOLE.x + 70, GEAR_HOLE.y + 60])
				_rect(layer, [935, 960, 1312, 1390], Color(0.12, 0.07, 0.04, 0.9))
				if not m.has("note") and not m.flags.get("note_read", false):
					_img(layer, "res://art/items/note.png", [1020, 1080, 1230, 1300])
			else:
				var hole := Panel.new()
				var st := StyleBoxFlat.new()
				st.bg_color = Color(0.1, 0.06, 0.03)
				st.set_corner_radius_all(40)
				hole.add_theme_stylebox_override("panel", st)
				var rr: Rect2 = m.to_screen_rect([GEAR_HOLE.x - 14, GEAR_HOLE.y - 14, GEAR_HOLE.x + 14, GEAR_HOLE.y + 14])
				hole.position = rr.position
				hole.size = rr.size
				hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
				layer.add_child(hole)
		"photo":
			if m.flags.get("photo_back", false):
				_rect(layer, [916, 600, 1216, 825], Color("e9dcc0"))
				var l: Label = m._label("開店の日\n4月12日", 52, Color("4a3a2a"))
				l.position = Vector2(0, 140)
				l.size = Vector2(720, 260)
				layer.add_child(l)
		"todana":
			if m.flags.get("dial_ok", false):
				return
			ring = DialRing.new()
			ring.size = Vector2(320, 320)
			ring.position = m.to_screen(DIAL_CENTER) - ring.size / 2.0
			ring.radius = 112.0
			ring.rotation = dial_rot
			layer.add_child(ring)
			var bgp := ColorRect.new()
			bgp.color = Color(0.1, 0.06, 0.03, 0.7)
			bgp.position = Vector2(16, 16)
			bgp.size = Vector2(190, 120)
			bgp.mouse_filter = Control.MOUSE_FILTER_IGNORE
			layer.add_child(bgp)
			readout = m._label("", 26, Color("fff3dc"))
			readout.position = Vector2(16, 22)
			readout.size = Vector2(190, 110)
			layer.add_child(readout)
			_update_readout()


func _update_readout() -> void:
	if readout and ring:
		readout.text = Tr.f("▼の数字\n%d", ring.top_number())


func start() -> void:
	if not m.has("old_key"):
		m.items.append("old_key")
		m._refresh_inv()
	m.say([
		["", "その日の夜。閉店後の喫茶店。"],
		["マスター", "ららすけさん、閉店後に来てもらってごめんね。"],
		["ららすけ", "いえいえ。……おや、ずいぶん暗いですな。"],
		["マスター", "さっきから電気がつかなくてね。奥でブレーカーを見てくるよ。"],
		["マスター", "カウンターの引き出しにマッチがあるから、ランプをつけておいてくれるかな。"],
		["", "マスターは奥へ行ってしまった。"],
		["", "（持ち物には、昼に骨董市で手に入れた「古い小さなカギ」がある）"],
	])


func hint() -> Array:
	var t := ""
	if not lit():
		if not m.has("matches"):
			t = "カウンターの正面の引き出しに、マッチがあるはずだよ。"
		else:
			t = "マッチを持ち物から選んで、カウンターの左のランプに使ってみて。"
	elif not m.flags.get("ground", false):
		t = "そこのコーヒーミル、最近は使ってないんだけど……昔は、よくハンドルをぐるぐる回したなあ。"
	elif not (m.has("gear") or m.has("t_key") or m.flags.get("wound", false)):
		t = "ミルの下の小さな引き出し、何か入ってない？"
	elif m.has("gear"):
		t = "持ち物の「歯車のようなもの」、もう一度押して、よく調べてみたら？"
	elif not m.flags.get("wound", false):
		t = "柱時計はね、横の歯車の真ん中に、ゼンマイ巻きをさして巻くんだよ。"
	elif not m.flags.get("note_read", false):
		t = "時計が動いたなら、振り子の扉の中を見てごらん。"
	elif not m.flags.get("photo_back", false):
		t = "開店の日かあ。壁の写真、あれは開店の日に撮ったんだよ。裏に何か書いたような……。"
	elif not m.flags.get("dial_ok", false):
		t = "金庫のダイヤルは、まず時計まわり（右）に回して最初の数字、次に反時計まわり（左）に回して次の数字に合わせるんだ。"
	else:
		t = "ダイヤルは開いたみたいだね。あとはカギ穴……ららすけさん、何か持ってない？"
	return [["マスター", t]]


func on_empty(_v: String) -> void:
	if not lit():
		m.say([["ららすけ", "暗くて、よく見えませんな。"]])
		return
	m.say([["ららすけ", EMPTY_LINES[empty_i % EMPTY_LINES.size()]]])
	empty_i += 1


func on_tap(v: String, id: String) -> void:
	match v:
		"cafe":
			_tap_cafe(id)
		"mill":
			_tap_mill(id)
		"photo":
			if not m.flags.get("photo_back", false):
				m.flags["photo_back"] = true
				Snd.sfx("paper")
				m.goto_view("photo")
				m.say([
					["ららすけ", "開店のころの、お店の写真……。額の裏に、何か書いてありますな。"],
					["", "額の裏には「開店の日　4月12日」と書いてある。"],
				])
			else:
				m.flags["photo_back"] = false
				m.goto_view("photo")
				m.say([["ららすけ", "お店の前の、小さな建物。今と、ほとんど変わりませんな。"]])
		"tokei":
			_tap_tokei(id)
		"todana":
			_tap_todana(id)


func _tap_cafe(id: String) -> void:
	if not lit():
		match id:
			"drawer":
				if m.has("matches"):
					m.say([["ららすけ", "引き出しの中は、もう空っぽですな。"]])
				else:
					m.give("matches")
					m.say([
						["", "手さぐりで引き出しを開けると、小さな箱が入っていた。"],
						["", "「マッチ」を手に入れた。"],
					])
			"lamp":
				m.say([["ららすけ", "オイルランプ。火をつけるものがあれば……。"]])
			"door", "win":
				m.say([["ららすけ", "外は星空。月明かりだけでは、お店の中は見えませんな。"]])
			_:
				m.say([["ららすけ", "暗くて、よく見えませんな。まずは明かりを……。"]])
		return
	match id:
		"kibori":
			m.flags["kibori"] = true
			m.found_kibori()
			m.goto_view("cafe")
			m.say([
				["ららすけ", "おや、棚のすみに、小さな木彫りが……。"],
				["ららすけ", "マスターにそっくりですな。コーヒーカップまで持って。"],
				["", "「小さなマスターの木彫り」を見つけた。"],
			])
		"lamp":
			m.say([["ららすけ", "ランプのあかり。電気より、こちらのほうが落ち着きますな。"]])
		"drawer":
			m.say([["ららすけ", "マッチが入っていた引き出し。もう空っぽですな。"]])
		"mill":
			m.goto_view("mill")
			if not m.flags.get("ground", false):
				m.say([["ららすけ", "手回しのコーヒーミル。ハンドルを、ぐるぐる回せそうですな。"], ["", "（絵の上を、指で円をかくようにぐるぐるなぞってみよう）"]])
		"tokei":
			m.goto_view("tokei")
			if not m.flags.get("wound", false):
				m.say([["ららすけ", "柱時計。振り子が止まっておりますな。"]])
		"photo":
			m.goto_view("photo")
			m.say([["ららすけ", "古い写真。小さな建物が写っておりますな。"]])
		"todana":
			m.goto_view("todana")
			if not m.flags.get("todana_seen", false):
				m.flags["todana_seen"] = true
				m.say([
					["マスター", "おまたせ。ブレーカーは、まだだめみたい。……あ、明るくなったね、ありがとう。"],
					["マスター", "今日来てもらったのはね、その戸棚のことなんだ。"],
					["マスター", "お店を始めたころから使ってるんだけど、ダイヤルの番号を忘れちゃって。カギもなくしちゃって、もう何年も開けてないんだよ。"],
					["マスター", "番号は、たしか柱時計の中にメモしておいたはずなんだけど……時計も止まったきりでね。"],
					["ららすけ", "ふむ。おまかせください。今日のわたくしは、冴えておりますぞ。"],
				])
		"reg":
			m.say([["ららすけ", "レジスター。今日のお店は、にぎわったのでしょうか。"]])
		"case":
			m.say([["ららすけ", "ショーケースのマフィン。……いえ、閉店後につまみ食いは、紳士のすることではありません。"]])
		"door":
			m.say([["ららすけ", "お店の入り口。外は、すっかり夜ですな。"]])
		"win":
			m.say([["ららすけ", "星がきれいな夜ですな。"]])
		"shelf":
			m.say([["ららすけ", "コーヒー豆や紅茶の缶がずらり。どれも、マスターのこだわりの品ですな。"]])
		"ceiling":
			m.say([["ららすけ", "天井のランプ。電気がつかないと、さびしいものですな。"]])
		"counter":
			m.say([["ららすけ", "いつも座るカウンター。夜に来ると、また違ったおもむきですな。"]])


func _tap_mill(id: String) -> void:
	match id:
		"mill_drawer":
			if not m.flags.get("ground", false):
				m.say([["ららすけ", "ミルの小さな引き出し。……空っぽですな。"]])
			elif m.has("gear") or m.has("t_key") or m.flags.get("wound", false):
				m.say([["ららすけ", "引き出しの中には、コーヒーの粉が少し残っておりますな。"]])
			else:
				m.give("gear")
				m.say([
					["", "引き出しを開けると、金色の小さなものが入っていた。"],
					["", "「歯車のようなもの」を手に入れた。"],
					["ららすけ", "歯車……にしては、真ん中に棒がくっついておりますな。"],
				])
		"mill":
			if m.flags.get("ground", false):
				m.say([["ららすけ", "コーヒーミル。ハンドルは、もう軽く回りますな。"]])
			else:
				m.say([["", "（絵の上を、指で円をかくようにぐるぐるなぞってみよう）"]])
		"lamp":
			m.say([["ららすけ", "ランプのあかりで、手もとがよく見えますな。"]])


func _tap_tokei(id: String) -> void:
	match id:
		"side":
			if m.flags.get("wound", false):
				m.say([["ららすけ", "ゼンマイを巻きました。チクタク、いい音ですな。"]])
			else:
				m.say([["ららすけ", "横に歯車のような金具。真ん中に、小さな穴がありますな。"]])
		"pdoor":
			if not m.flags.get("wound", false):
				m.say([["ららすけ", "振り子の扉。……カギがかかっているのか、開きませんな。"]])
			elif not m.flags.get("note_read", false):
				m.flags["note_read"] = true
				m.give("note")
				m.goto_view("tokei")
				m.say([
					["", "振り子の扉の中に、折りたたんだメモがはさまっていた。"],
					["メモ", "「戸棚の番号は、開店の日。\n時計まわり（右）で『月』、\n反時計まわり（左）で『日』」"],
					["ららすけ", "開店の日……。マスターのお店の、ですな。"],
				])
			else:
				m.say([["ららすけ", "振り子が、ゆっくりゆれておりますな。"]])
		"face":
			if m.flags.get("wound", false):
				m.say([["ららすけ", "時計が動き出しましたな。時間は……あとで合わせてさしあげましょう。"]])
			else:
				m.say([["ららすけ", "針が止まったまま。いつから止まっているのでしょう。"]])
		"body":
			m.say([["ららすけ", "どっしりした木の柱時計。お店と同じくらい、古いものでしょうな。"]])


func _tap_todana(id: String) -> void:
	match id:
		"dial":
			if m.flags.get("dial_ok", false):
				m.say([["ららすけ", "ダイヤルは、もう合っておりますぞ。"]])
			else:
				m.say([["", "（ダイヤルを、指でぐるっと回してみよう）"]])
		"keyhole":
			if m.flags.get("dial_ok", false):
				m.say([["ららすけ", "古いカギ穴。……このカギ穴、どこかで見たカギの形に似ておりますな。"]])
			else:
				m.say([["ららすけ", "ダイヤルの下に、古いカギ穴。……まずはダイヤルからでしょうか。"]])
		"door":
			m.say([["ららすけ", "背の高い、古い木の戸棚。しっかり閉まっておりますな。"]])


# ドラッグで回す（コーヒーミル・金庫のダイヤル）
func on_pointer(v: String, ev: InputEvent, p: Vector2) -> bool:
	if v == "mill" and not m.flags.get("ground", false):
		return _drag(ev, p, MILL_CENTER, 330.0, _mill_turn)
	if v == "todana" and not m.flags.get("dial_ok", false):
		var releasing: bool = ev is InputEventMouseButton and not ev.pressed and drag_on
		var used := _drag(ev, p, DIAL_CENTER, 260.0, _dial_turn)
		if releasing and absf(drag_sum) > 0.3:
			_dial_release()
		return used
	return false


func _drag(ev: InputEvent, p: Vector2, center: Vector2, r: float, cb: Callable) -> bool:
	var a := (p - center).angle()
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			if p.distance_to(center) <= r:
				drag_on = true
				drag_last = a
				drag_sum = 0.0
				return true
			return false
		if not drag_on:
			return false
		drag_on = false
		if absf(drag_sum) <= 0.3:
			m.tap_at(p)   # ほとんど動かさずに離した＝タップとして調べる
		return true
	if ev is InputEventMouseMotion and drag_on:
		var d := wrapf(a - drag_last, -PI, PI)
		drag_last = a
		drag_sum += d
		cb.call(d)
		return true
	return false


func _mill_turn(d: float) -> void:
	mill_sum += absf(d)
	var step := int(mill_sum / (PI / 2.0))
	if step > mill_step:
		mill_step = step
		Snd.sfx("pick", 0.8 + 0.05 * (step % 4))
	if mill_sum >= TAU * 3.0 and not m.flags.get("ground", false):
		m.flags["ground"] = true
		drag_on = false
		Snd.sfx("pon")
		m.say([
			["", "ゴリゴリ……ゴリ……コトン。"],
			["ららすけ", "おや？　ミルの下の引き出しに、何か落ちた音がしましたな。"],
		])


func _dial_turn(d: float) -> void:
	dial_rot += d
	if ring:
		var before: int = ring.top_number()
		ring.rotation = dial_rot
		if ring.top_number() != before:
			Snd.sfx("tap", 1.5)
		_update_readout()


func _dial_release() -> void:
	var dir := "R" if drag_sum > 0 else "L"
	var num: int = ring.top_number()
	drag_sum = 0.0
	if dial_hist.size() > 0 and dial_hist[-1][0] == dir:
		dial_hist[-1] = [dir, num]   # 同じ向きに回し続けたときは、止めたところを上書き
	else:
		dial_hist.append([dir, num])
	if dial_hist.size() >= 2 and dial_hist.slice(-2) == ANSWER:
		m.flags["dial_ok"] = true
		Snd.sfx("ok")
		m.goto_view("todana")
		m.say([
			["", "カチリ。ダイヤルの奥で、何かが外れる音がした。"],
			["ららすけ", "開いた……と思いきや、まだ開きませんな。下のカギ穴も、ですか。"],
		])


func on_use(v: String, id: String, item: String) -> void:
	if v == "cafe" and id == "lamp" and item == "matches":
		m.flags["lit"] = true
		m.take("matches")
		Snd.sfx("ok")
		m.goto_view("cafe")
		m.say([
			["", "シュッ。マッチをすって、ランプに火をつけた。"],
			["", "お店が、やわらかい光につつまれた。"],
			["ららすけ", "これで、よく見えますな。……あの戸棚が、マスターのお話のものでしょうか。"],
		])
		return
	if v == "tokei" and id == "side" and item == "t_key":
		m.flags["wound"] = true
		m.take("t_key")
		Snd.sfx("pick")
		m.goto_view("tokei")
		m.say([
			["", "ゼンマイ巻きをさして、ギリ、ギリ、ギリ……と巻いた。"],
			["", "チク、タク、チク、タク……。柱時計が動き出した。"],
			["", "カチャ。振り子の扉が、少しだけ開いた。"],
		])
		return
	if v == "tokei" and id == "side" and item == "gear":
		m.say([["ららすけ", "この形のままでは、穴にさせませんな。……持ち物の中で、もう少し調べてみましょうか。"]])
		return
	if v == "todana" and id == "keyhole" and item == "old_key":
		if not m.flags.get("dial_ok", false):
			m.say([["ららすけ", "カギは入りましたが、回りませんな。ダイヤルのほうが先でしょうか。"]])
			return
		m.take("old_key")
		Snd.sfx("jingle")
		_open()
		return
	if item == "old_key" and v == "tokei":
		m.say([["ららすけ", "古いカギ……この時計のカギ穴とは、形がちがいますな。"]])
		return
	m.say([["ららすけ", "ここでは使えなさそうですな。"]])


func on_look(item: String) -> void:
	match item:
		"gear":
			m.take("gear")
			m.give("t_key")
			Snd.sfx("pon")
			m.say([
				["", "歯車のようなものを、よく調べてみた。"],
				["", "真ん中の棒をひっぱると、パチン、とT字の形に開いた！"],
				["", "「ゼンマイ巻き」になった。"],
				["ららすけ", "なるほど、時計のゼンマイを巻く道具でしたか。"],
			])
		"t_key":
			m.say([["ららすけ", "T字のゼンマイ巻き。先っぽを、どこかの穴にさして回すのでしょうな。"]])
		"matches":
			m.say([["ららすけ", "マッチ。ランプに火をつけられそうですな。"]])
		"note":
			m.say([["メモ", "「戸棚の番号は、開店の日。\n時計まわり（右）で『月』、\n反時計まわり（左）で『日』」"]])
		"old_key":
			m.say([["ららすけ", "昼に骨董市で手に入れた、古い小さなカギ。持ち手に、ひつじのような模様が彫ってありますな。"]])


func _open() -> void:
	m.say([
		["", "古いカギを差しこんで回すと……カチャリ。"],
		["", "戸棚の扉が、ゆっくり開いた。"],
		["マスター", "開いた……！　ららすけさん、そのカギ、どこで？"],
		["ららすけ", "今日の昼、骨董市で。からくり箱の中に入っていたのです。"],
		["マスター", "からくり箱……！　それ、前にぼくが手放した箱だよ。"],
		["マスター", "大事なカギを箱にしまったら、開け方を忘れちゃってね。箱ごと、骨董屋さんに引き取ってもらったんだ。"],
		["ららすけ", "……それは、なんとも。"],
		["マスター", "ふふ、はずかしい話だね。……あ、あった。"],
		["", "戸棚の中には、古いノートが一冊。"],
		["マスター", "ぼくがお店を始めたころの、はじめてのココアのレシピだよ。"],
		["マスター", "1行目は……「お砂糖は多めに」。ふふ、若かったなあ。"],
		["マスター", "ありがとう、ららすけさん。よかったら、このレシピ、書き写していって。"],
		["ららすけ", "これはありがたい。秘密のレシピ、ちょうだいいたします。"],
	], m.clear_stage)
