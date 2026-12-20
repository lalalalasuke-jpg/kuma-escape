extends RefCounted
# 昼・骨董市（10〜15分）
# 流れ: いぬの店主さん「開けられたらお代はいりません」→ からくり箱
#   ① 虫めがね（店主さんに借りる）でふたの板の点を見る → 点の少ない順に板をずらす（まちがえると元にもどる）
#   ② 前の面からダイヤル3つ（月・花・鳥・風）。「店先に　ならぶ順に」→ 掛け軸(月)・茶わん(花)・扇子(鳥)
#   ③ ふたが開いて、古い小さなカギと、ららすけそっくりの木彫り
# 隠し: 左の石どうろうの足もとに、小さな店主さんの木彫り

var m   # main.gd
var hint_label := "店主さん"

const FIRST_VIEW := "ichi"
const ITEMS := {
	"mushi": {"name": "虫めがね", "icon": "res://art/items/mushi.png"},
	"old_key": {"name": "古い小さなカギ", "icon": "res://art/items/old_key.png"},
}
const VIEWS := {
	"ichi": {"bg": "res://art/bg/hiru_kottou.jpg", "spots": [
		["kibori", [300, 850, 400, 985]],
		["hako", [983, 972, 1342, 1227]],
		["mushi", [1373, 1102, 1674, 1269]],
		["tokei", [1706, 1076, 1856, 1264]],
		["tsubo", [1872, 1009, 2018, 1180]],
		["tokkuri", [437, 978, 567, 1154]],
		["kotsubo", [582, 1066, 707, 1180]],
		["chawan", [723, 900, 957, 1056]],
		["sensu", [1378, 806, 1862, 1102]],
		["kake", [473, 395, 718, 905]],
		["toro_m", [915, 432, 1128, 837]],
		["toro", [73, 343, 395, 978]],
		["toro", [1914, 312, 2220, 988]],
		["torii", [1144, 94, 1986, 832]],
		["dai", [230, 1000, 2180, 1560]],
	]},
	"hako": {"bg": "res://art/bg/hiru_hako.jpg", "back": "ichi", "spots": [
		["dial0", [640, 1000, 920, 1280]],
		["dial1", [1010, 1000, 1290, 1280]],
		["dial2", [1380, 1000, 1660, 1280]],
		["p0", [570, 410, 1150, 756]],
		["p1", [1160, 410, 1380, 756]],
		["p2", [1390, 410, 1780, 756]],
		["front", [420, 760, 1890, 1390]],
	]},
}
# ふたの板の点の数（虫めがねで見える）。点の少ない順にずらす＝まん中→左→右
const DOTS := [2, 1, 3]
const SLIDE_ORDER := [1, 0, 2]
const PANEL_NAMES := ["左", "まん中", "右"]
const SYMBOLS := ["風", "月", "花", "鳥"]
const ANSWER := [1, 2, 3]   # 月・花・鳥
const KIBORI_RECT := [318, 880, 392, 982]

var slid: Array = []          # ずらした板（順番）
var dials := [0, 0, 0]
var empty_i := 0
const EMPTY_LINES := [
	"とくに何もなさそうですな。",
	"いい骨董は、すみっこに眠っているものですが……ここではないようですな。",
	"ふむ。ここには何もありませんな。",
]


func view_bg(v: String) -> String:
	return VIEWS[v]["bg"]


func spot_enabled(v: String, id: String) -> bool:
	if id == "kibori":
		return not m.flags.get("kibori", false)
	if id.begins_with("dial"):
		return m.flags.get("dials", false) and not m.flags.get("open", false)
	return true


func decorate(v: String, layer: Control) -> void:
	if v == "ichi" and not m.flags.get("kibori", false):
		_img(layer, "res://art/kibori/kibori_inu.png", KIBORI_RECT)
	if v != "hako":
		return
	var tex: Texture2D = load(VIEWS["hako"]["bg"])
	# ずらした板: 元の場所は暗いすき間、板は奥（上）へ少しずれる
	for i in slid:
		var r: Array = VIEWS["hako"]["spots"][3 + i][1]
		var gap := ColorRect.new()
		gap.color = Color(0.18, 0.1, 0.06)
		gap.position = Vector2(r[0], r[3] - 70) * m.SC
		gap.size = Vector2(r[2] - r[0], 70) * m.SC
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(gap)
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1])
		var t := TextureRect.new()
		t.texture = at
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.position = Vector2(r[0], r[1] - 70) * m.SC
		t.size = Vector2(r[2] - r[0], r[3] - r[1]) * m.SC
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(t)
	if m.flags.get("dials", false) and not m.flags.get("open", false):
		var p := Panel.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color("6b4528")
		st.border_color = Color("3a2414")
		st.set_border_width_all(4)
		st.set_corner_radius_all(10)
		p.add_theme_stylebox_override("panel", st)
		p.position = Vector2(590, 950) * m.SC
		p.size = Vector2(1120, 380) * m.SC
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(p)
		for i in 3:
			var r: Array = VIEWS["hako"]["spots"][i][1]
			var c := Panel.new()
			var cs := StyleBoxFlat.new()
			cs.bg_color = Color("efe2c4")
			cs.border_color = Color("b08a40")
			cs.set_border_width_all(5)
			cs.set_corner_radius_all(200)
			c.add_theme_stylebox_override("panel", cs)
			c.position = Vector2(r[0], r[1]) * m.SC
			c.size = Vector2(r[2] - r[0], r[3] - r[1]) * m.SC
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			layer.add_child(c)
			var l: Label = m._label(SYMBOLS[dials[i]], 48 if Tr.lang == "ja" else 24, Color("3a2414"))
			l.position = c.position
			l.size = c.size
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			layer.add_child(l)
	if m.flags.get("open", false):
		var dark := ColorRect.new()
		dark.color = Color(0.15, 0.08, 0.05, 0.85)
		dark.position = Vector2(570, 410) * m.SC
		dark.size = Vector2(1210, 346) * m.SC
		dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(dark)
		if not m.has("old_key"):
			_img(layer, "res://art/items/old_key.png", [800, 380, 1060, 740])
		_img(layer, "res://art/kibori/kibori_kuma.png", [1200, 300, 1480, 750])


func _img(layer: Control, path: String, r: Array) -> void:
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = Vector2(r[0], r[1]) * m.SC
	t.size = Vector2(r[2] - r[0], r[3] - r[1]) * m.SC
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(t)


func start() -> void:
	m.say([
		["", "神社の境内の骨董市。今日もいろんなお店が並んでいる。"],
		["ららすけ", "ほう……このお店は、なかなかの品ぞろえですな。"],
		["店主", "いらっしゃい。お目が高い。……おや、その箱が気になりますかな？"],
		["ららすけ", "この寄木細工の箱ですか。見事なものですな。"],
		["店主", "それは、からくり箱。仕掛けを解かないと、ふたが開かないのです。"],
		["店主", "どなたも開けられなくてねえ。……もし開けられたら、お代はいりませんよ。"],
		["ららすけ", "ほう。紳士として、その挑戦、受けて立ちましょう。"],
		["", "（箱や、まわりの品物を調べてみよう。困ったら「店主さん」に聞いてみよう）"],
	])


func hint() -> Array:
	if m.flags.get("open", false):
		return [["店主", "見事、見事。箱の中身も、どうぞ見てやってください。"]]
	if m.flags.get("dials", false):
		return [["店主", "「店先に　ならぶ順に」……わたしの店先の品物を、左から順に見てごらんなさい。それぞれの絵の主役は、なんでしょうな。"]]
	if not m.has("mushi"):
		m.flags["lent"] = true
		m.give("mushi")
		return [
			["店主", "からくり箱は、まず「よく見る」ことが大事でしてな。"],
			["店主", "よかったら、この虫めがねをお使いなさい。"],
			["", "「虫めがね」を借りた。"],
		]
	if not m.flags.get("saw_dots", false):
		return [["店主", "持ち物の虫めがねを選んで、ふたの板を見てごらんなさい。何か彫ってありませんかな？"]]
	return [["店主", "ふたの板は、ずらす順番が大事。点の少ない板から順に、ですよ。まちがえると、元にもどってしまいます。"]]


func on_empty(_v: String) -> void:
	m.say([["ららすけ", EMPTY_LINES[empty_i % EMPTY_LINES.size()]]])
	empty_i += 1


func on_tap(v: String, id: String) -> void:
	if v == "hako":
		_tap_hako(id)
		return
	match id:
		"hako":
			m.goto_view("hako")
			if not m.flags.get("looked_box", false):
				m.flags["looked_box"] = true
				m.say([["ららすけ", "ふたに板が3枚。前の面には、ななめの帯のもよう……。さて、どこから手をつけましょうか。"]])
		"mushi":
			if m.has("mushi"):
				m.say([["ららすけ", "店主さんの虫めがねは、お借りしておりますぞ。"]])
			else:
				on_hint_give()
		"kake":
			m.say([["ららすけ", "月の掛け軸。雲のあいだの満月が、なんとも風流ですな。"]])
		"chawan":
			m.say([["ららすけ", "茶わん。ぐるりと花の絵つけ……桜でしょうか。"]])
		"sensu":
			m.say([["ららすけ", "扇子。桜の枝にとまった小鳥……主役は、この小鳥ですな。"]])
		"tokei":
			m.say([["ららすけ", "古い置き時計。まだ元気に動いておりますな。"]])
		"tsubo":
			m.say([["ららすけ", "どっしりした壺。……わたくしには、少し大きすぎますな。"]])
		"tokkuri":
			m.say([["ららすけ", "とっくり。紅茶を入れたら……いや、合いませんな。"]])
		"kotsubo":
			m.say([["ららすけ", "小さな壺。手のひらにちょうどいい大きさですな。"]])
		"toro":
			m.say([["ららすけ", "石どうろう。夜になると、灯りがともるのでしょうな。"]])
		"toro_m":
			m.say([["ららすけ", "奥にも石どうろう。参道にずらりと並んでおりますな。"]])
		"torii":
			m.say([["ららすけ", "立派な鳥居。骨董市の前に、お参りもしてまいりました。"]])
		"dai":
			m.say([["ららすけ", "古い木の台。この台も、売り物なのでしょうか……。"]])
		"kibori":
			m.flags["kibori"] = true
			m.found_kibori()
			m.goto_view("ichi")
			m.say([
				["ららすけ", "おや、石どうろうの足もとに、小さな木彫りが……。"],
				["ららすけ", "店主さんにそっくりですな。売り物……ではなさそうですが。"],
				["", "「小さな店主さんの木彫り」を見つけた。"],
			])


func on_hint_give() -> void:
	m.flags["lent"] = true
	m.give("mushi")
	m.say([
		["ららすけ", "店主さんの虫めがね……。"],
		["店主", "どうぞ、お使いなさい。からくり箱は、まず「よく見る」ことが大事ですよ。"],
		["", "「虫めがね」を借りた。"],
	])


func _tap_hako(id: String) -> void:
	if m.flags.get("open", false):
		m.say([["ららすけ", "箱は開きました。中身はいただきましたぞ。"]])
		return
	if id.begins_with("dial"):
		var i := int(id.substr(4))
		dials[i] = (dials[i] + 1) % SYMBOLS.size()
		Snd.sfx("pick")
		m.goto_view("hako")
		if dials == ANSWER:
			_open()
		return
	if id.begins_with("p"):
		var i := int(id.substr(1))
		if m.flags.get("dials", false) or slid.has(i):
			m.say([["ららすけ", "この板は、もうずらしてありますな。"]])
			return
		if SLIDE_ORDER[slid.size()] == i:
			slid.append(i)
			Snd.sfx("pon")
			m.goto_view("hako")
			if slid.size() == 3:
				m.flags["dials"] = true
				Snd.sfx("ok")
				m.goto_view("hako")
				m.say([
					["", "3枚目の板をずらすと、カタン、と音がして、前の面の板が外れた。"],
					["", "中から、丸いダイヤルが3つ出てきた。"],
					["", "ダイヤルの上に、小さな字が彫ってある。「店先に　ならぶ順に」"],
					["ららすけ", "店先……店主さんのお店の、品物のことでしょうか。"],
				])
			else:
				m.say([["", Tr.f("%sの板が、すっと奥へずれた。", PANEL_NAMES[i])]])
		else:
			var had := slid.size() > 0
			slid = []
			Snd.sfx("miss")
			m.goto_view("hako")
			if had:
				m.say([["", "ガタッ。……ずらした板が、ぜんぶ元にもどってしまった。"], ["ららすけ", "順番がちがったようですな。"]])
			else:
				m.say([["ららすけ", Tr.f("%sの板……少し動きそうですが、びくともしませんな。", PANEL_NAMES[i])]])
		return
	if id == "front":
		if m.flags.get("dials", false):
			m.say([["ららすけ", "「店先に　ならぶ順に」……ダイヤルをタップして、絵を合わせてみましょう。"]])
		else:
			m.say([["ららすけ", "ななめの帯のもよう。……前の面は、びくともしませんな。"]])


func on_use(v: String, id: String, item: String) -> void:
	if item == "mushi" and v == "hako" and id.begins_with("p"):
		m.flags["saw_dots"] = true
		var i := int(id.substr(1))
		m.say([
			["", Tr.f("虫めがねでのぞくと、%sの板のすみに、小さな点が%d個彫ってある。", [PANEL_NAMES[i], DOTS[i]])],
			["ららすけ", "ほかの板にも、何か彫ってあるかもしれませんな。"] if not m.flags.get("saw_all", false) else ["ららすけ", "点の数……何かの順番でしょうか。"],
		])
		m.flags["seen_" + str(i)] = true
		if m.flags.get("seen_0", false) and m.flags.get("seen_1", false) and m.flags.get("seen_2", false):
			m.flags["saw_all"] = true
		return
	if item == "mushi" and v == "hako":
		m.say([["ららすけ", "虫めがねで見ても、ここには何も彫っていないようですな。"]])
		return
	if item == "mushi":
		m.say([["ららすけ", "虫めがねで見ると……ふむ、見事な品ですな。でも、からくり箱とは関係なさそうです。"]])
		return
	m.say([["ららすけ", "ここでは使えなさそうですな。"]])


func _open() -> void:
	m.flags["open"] = true
	Snd.sfx("jingle")
	m.goto_view("hako")
	m.say([
		["", "月・花・鳥。3つのダイヤルがそろうと、カチリ、と音がした。"],
		["", "ふたが、ゆっくり持ち上がった！"],
		["ららすけ", "開きましたぞ！　中には……古い小さなカギと……"],
		["ららすけ", "……わたくしにそっくりな、木彫りのくま？"],
	], _after_open)


func _after_open() -> void:
	m.give("old_key")
	m.goto_view("hako")
	m.say([
		["", "「古い小さなカギ」を手に入れた。"],
		["店主", "おやおや、見事なものです。何年も、だれも開けられなかったのに。"],
		["店主", "その箱は、何年か前に、あるお客さんが手放していったものでしてな。"],
		["店主", "約束どおり、お代はけっこう。中身ごと、どうぞお持ちください。"],
		["ららすけ", "これはありがたい。……木彫りは、箱にしまっておきましょう。"],
		["ららすけ", "それにしても、このカギ。いったい、どこのカギなのでしょうな。"],
	], m.clear_stage)


func on_look(item: String) -> void:
	match item:
		"mushi":
			m.say([["ららすけ", "店主さんの虫めがね。選んでから、調べたいところをタップしてみましょう。"]])
		"old_key":
			m.say([["ららすけ", "古い小さなカギ。持ち手に、ひつじのような模様が彫ってありますな。"]])
