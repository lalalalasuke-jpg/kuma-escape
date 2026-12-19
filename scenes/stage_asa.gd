extends RefCounted
# 朝・お家（5分くらいの練習ステージ）
# 流れ: 置き手紙のなぞなぞ → ソファのクッションの下にハートのカギ → おもちゃ箱 → ねこのぬいぐるみが玄関のカギ → 玄関へ
# 隠し: 窓辺に小さな妹ぐまの木彫り

var m   # main.gd
var hint_label := "ヒント"

const FIRST_VIEW := "room"
const ITEMS := {
	"heart_key": {"name": "ハートの小さなカギ", "icon": "res://art/items/heart_key.png"},
	"door_key": {"name": "玄関のカギ", "icon": "res://art/items/door_key.png"},
}
# スポットは [id, [左, 上, 右, 下]]（元の絵 2304×1728 の座標）。上にあるものから先に当たる
const VIEWS := {
	"room": {"bg": "res://art/bg/asa_living.jpg", "spots": [
		["kibori", [470, 440, 610, 590]],
		["paper", [863, 1030, 1134, 1180]],
		["cushion_l", [244, 780, 500, 1000]],
		["cushion_r", [744, 681, 967, 874]],
		["plant", [312, 374, 489, 577]],
		["clock", [1186, 99, 1362, 291]],
		["picture", [822, 125, 952, 312]],
		["box", [1706, 1191, 2231, 1654]],
		["door", [1856, 73, 2064, 801]],
		["rack", [2054, 281, 2267, 1149]],
		["window", [333, 42, 666, 582]],
		["curtain", [160, 30, 760, 700]],
		["sofa", [104, 593, 1123, 1123]],
		["table", [666, 978, 1383, 1477]],
		["rug", [470, 1150, 1620, 1590]],
	]},
	"omocha": {"bg": "res://art/bg/asa_omocha.jpg", "back": "room", "spots": [
		["cat", [940, 500, 1580, 1300]],
		["ball", [790, 750, 1010, 980]],
		["train", [1400, 1310, 1680, 1530]],
		["book_star", [1640, 970, 2040, 1350]],
		["book_tree", [720, 900, 940, 1200]],
		["blocks", [300, 690, 760, 1320]],
		["lid", [420, 0, 2050, 560]],
	]},
}

const KIBORI_RECT := [500, 470, 585, 585]   # 窓辺の木彫り（元の絵の座標）

const EMPTY_LINES := [
	"とくに何もなさそうですな。",
	"ふむ……ここではないようですな。",
	"床はぴかぴか。昨日みがいたばかりですぞ。",
]
var empty_i := 0


func view_bg(v: String) -> String:
	if v == "omocha" and m.flags.get("got_door_key", false):
		return "res://art/bg/asa_omocha_nokagi.jpg"
	return VIEWS[v]["bg"]


func decorate(v: String, layer: Control) -> void:
	if v == "room" and not m.flags.get("kibori", false):
		var t := TextureRect.new()
		t.texture = load("res://art/kibori/kibori_imouto.png")
		var r: Array = KIBORI_RECT
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.position = Vector2(r[0], r[1]) * m.SC
		t.size = Vector2(r[2] - r[0], r[3] - r[1]) * m.SC
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(t)


func spot_enabled(v: String, id: String) -> bool:
	if id == "kibori":
		return not m.flags.get("kibori", false)
	return true


func start() -> void:
	m.say([
		["", "お休みの朝。今日は、神社の骨董市の日。"],
		["ららすけ", "さて、そろそろ出かけるとしましょうか。……おや？"],
		["ららすけ", "玄関のカギが、いつもの場所にありませんな。"],
		["ららすけ", "テーブルの上に、なにやら紙が……。"],
		["", "（気になるところをタップして調べてみよう）"],
	])


func hint() -> Array:
	# ヒントは、ららすけのひとりごと（考えごと）として出す
	var t := ""
	if not m.flags.get("read_note", false):
		t = "まずは、テーブルの上の紙を読んでみましょうか。"
	elif not m.flags.get("got_heart", false):
		t = "「いつもすわる席」……わたくしの指定席は、ソファのひじかけの横ですな。クッションを調べてみましょう。"
	elif not m.flags.get("box_open", false):
		t = "ハートのカギ穴といえば、妹のおもちゃ箱。持ち物からカギを選んで、箱に使ってみましょう。"
	elif not m.flags.get("got_door_key", false):
		t = "おもちゃ箱の中を、よく見てみましょうか。"
	else:
		t = "玄関のカギは手に入れました。あとは玄関のドアへ！"
	return [["ららすけ", "（" + t + "）"]]


func on_empty(_v: String) -> void:
	m.say([["ららすけ", EMPTY_LINES[empty_i % EMPTY_LINES.size()]]])
	empty_i += 1


func on_tap(v: String, id: String) -> void:
	if v == "omocha":
		_tap_omocha(id)
		return
	match id:
		"paper":
			m.flags["read_note"] = true
			Snd.sfx("paper")
			m.say([
				["", "妹の字で、こう書いてある。"],
				["置き手紙", "「お兄ちゃんへ　カギは　あずかったよ。\nヒント：お兄ちゃんが　いつもすわる席」"],
				["ららすけ", "まったく、あの子は……。わたくしがいつも座る席、ですか。"],
			])
		"cushion_l":
			if m.flags.get("got_heart", false):
				m.say([["ららすけ", "わたくしの指定席。ひじかけの横が落ち着くのです。"]])
			else:
				m.flags["got_heart"] = true
				m.give("heart_key")
				var lines := [["ららすけ", "いつもわたくしが座る、ひじかけの横の席……。"]] if m.flags.get("read_note", false) else []
				lines.append_array([
					["", "クッションをどけると、小さなカギが出てきた。"],
					["", "「ハートの小さなカギ」を手に入れた。"],
					["ららすけ", "玄関のカギ……ではありませんな。ハートの形とは、かわいらしい。"],
				])
				m.say(lines)
		"cushion_r":
			m.say([["ららすけ", "ふかふか。……この下には、何もないようですな。"]])
		"sofa":
			m.say([["ららすけ", "毎朝ここで紅茶を飲むのが、わたくしの日課ですぞ。"]])
		"table":
			m.say([["ららすけ", "低いテーブル。紅茶のカップを置くのにちょうどいいのです。"]])
		"rug":
			m.say([["ららすけ", "妹のお気に入りのラグですな。ここでよく昼寝をしております。"]])
		"window":
			m.say([["ららすけ", "いいお天気。骨董市日和ですな。"]])
		"curtain":
			m.say([["ららすけ", "カーテンのうしろ……かくれんぼの定番ですが、カギはありませんな。"]])
		"plant":
			m.say([["ららすけ", "毎朝の水やりは欠かしませんぞ。"]])
		"picture":
			m.say([["ららすけ", "おだやかな丘の絵。ながめていると落ち着きますな。"]])
		"clock":
			m.say([["ららすけ", "8時すぎ……骨董市は、もう始まっておりますな。"]])
		"rack":
			m.say([["ららすけ", "帽子かけ。……帽子は、ちゃんとかぶっておりますぞ。"]])
		"box":
			if m.flags.get("box_open", false):
				m.goto_view("omocha")
			elif m.has("heart_key"):
				m.say([
					["ららすけ", "ハートのカギ穴……さっきのカギが合いそうですな。"],
					["", "（下の持ち物から「ハートの小さなカギ」を選んで、もう一度おもちゃ箱をタップしてみよう）"],
				])
			else:
				m.say([["ららすけ", "ハートの形のカギ穴……妹のおもちゃ箱ですな。カギがかかっておりますぞ。"]])
		"door":
			if m.has("door_key"):
				m.say([
					["ららすけ", "カギはここに。……おみやげ、ですか。"],
					["ららすけ", "では、行ってまいります。"],
				], m.clear_stage)
			else:
				m.say([["ららすけ", "玄関のカギがないと、出かけられませんな。"]])
		"kibori":
			m.flags["kibori"] = true
			m.found_kibori()
			m.goto_view("room")
			m.say([
				["ららすけ", "おや、窓辺に小さな木彫りが……。"],
				["ららすけ", "妹にそっくりですな。いつのまに、こんなものが。"],
				["", "「小さな妹ぐまの木彫り」を見つけた。"],
			])


func _tap_omocha(id: String) -> void:
	match id:
		"cat":
			if m.flags.get("got_door_key", false):
				m.say([["ららすけ", "ねこのぬいぐるみ。妹のいちばんのお気に入りですな。"]])
			else:
				m.flags["got_door_key"] = true
				m.give("door_key")
				m.goto_view("omocha")
				m.say([
					["", "ねこのぬいぐるみが、玄関のカギを大事そうに抱っこしていた。"],
					["", "「玄関のカギ」を手に入れた。"],
					["", "カギに、小さなメモがついている。"],
					["メモ", "「おみやげ　よろしくね」"],
					["ららすけ", "……やれやれ。ちゃっかりしておりますな。"],
				])
		"ball":
			m.say([["ららすけ", "しましまのボール。小さいころ、よく転がして遊んでやったものです。"]])
		"train":
			m.say([["ららすけ", "木の汽車。……車輪がひとつ、取れかけておりますな。あとで直してやりましょう。"]])
		"book_star":
			m.say([["ららすけ", "星の絵本。毎晩読んでとせがまれた、思い出の一冊ですな。"]])
		"book_tree":
			m.say([["ららすけ", "森の絵本。……しおりが、いちばん最後のページにはさんでありますな。"]])
		"blocks":
			m.say([["ららすけ", "積み木。お城を作るのが得意なのですぞ、妹は。"]])
		"lid":
			m.say([["ららすけ", "ふたの裏まで、ていねいな作りのおもちゃ箱ですな。"]])


func on_use(v: String, id: String, item: String) -> void:
	if v == "room" and id == "box" and item == "heart_key":
		m.flags["box_open"] = true
		m.take("heart_key")
		Snd.sfx("ok")
		m.say([["", "カチャリ。おもちゃ箱が開いた。"]], m.goto_view.bind("omocha"))
		return
	if v == "room" and id == "door" and item == "door_key":
		on_tap(v, "door")
		return
	m.say([["ららすけ", "ここでは使えなさそうですな。"]])


func on_look(item: String) -> void:
	match item:
		"heart_key":
			m.say([["ららすけ", "ハートの形の、小さなカギ。妹のものですな。"]])
		"door_key":
			m.say([["ららすけ", "玄関のカギ。メモには「おみやげ　よろしくね」。"]])
