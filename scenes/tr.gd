class_name Tr

# ことばの切り替え（和菓子修行と同じしくみ）。日本語をそのまま「見出し」にして、英語のときは英語を出す。
#   英訳は lang/en.txt（「ja: 日本語」「en: 英語」の2行ずつ）。tools/en_list.py で訳していない文がわかる。
#   辞書にない文はそのまま日本語で出る（Tr.missing に記録。tools/check_en.gd が見つけてくれる）。
#   数字や名前を入れる文は Tr.f("…%d…", 値) で。入れる名前（文字列）も訳される。
#   「（…）」でかこんだ文は、中身だけ訳して ( ) でかこみなおす（ヒントのひとりごと用）。

static var lang := "ja"  # "ja" / "en"
static var en := {}
static var missing := {}
static var _jp := RegEx.create_from_string("[\\x{3040}-\\x{30ff}\\x{3400}-\\x{9fff}\\x{ff01}-\\x{ff5e}\\x{3001}-\\x{3002}\\x{300c}-\\x{300d}]")


static func has_jp(s: String) -> bool:
	return _jp.search(s) != null


static func t(s: String) -> String:
	if lang == "ja" or s == "":
		return s
	if en.is_empty():
		_load()
	if en.has(s):
		return en[s]
	if s.begins_with("（") and s.ends_with("）"):
		var inner := s.substr(1, s.length() - 2)
		if en.has(inner):
			return "(" + en[inner] + ")"
	if not has_jp(s):
		return s.replace("　", " ")
	missing[s] = true
	return s


static func f(fmt: String, args) -> String:
	var a: Array = args if args is Array else [args]
	if lang == "ja":
		return fmt % a
	var b: Array = []
	for v in a:
		b.append(t(v) if v is String else v)
	return t(fmt) % b


static func _load() -> void:
	var fa := FileAccess.open("res://lang/en.txt", FileAccess.READ)
	if fa == null:
		return
	var ja := ""
	while not fa.eof_reached():
		var l := fa.get_line()
		if l.begins_with("ja: "):
			ja = l.substr(4).replace("\\n", "\n")
		elif l.begins_with("en: ") and ja != "":
			en[ja] = l.substr(4).replace("\\n", "\n")
			ja = ""
