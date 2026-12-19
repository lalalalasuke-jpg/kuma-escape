extends Control
# 金庫のダイヤルの数字の輪（晩ステージの戸棚）。rotation で回す。中心は size/2。
# いちばん上（▼の下）にある数字は top_number() でわかる。

var n := 20
var radius := 120.0
var font_size := 22


func _ready() -> void:
	pivot_offset = size / 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c := size / 2.0
	var font := get_theme_default_font()
	draw_circle(c, radius + 18, Color(0.93, 0.89, 0.8, 0.92))
	draw_arc(c, radius + 18, 0, TAU, 64, Color("6a5030"), 3.0)
	draw_arc(c, radius - 18, 0, TAU, 64, Color("6a5030"), 2.0)
	for i in n:
		var a := i * TAU / n - PI / 2.0
		var dir := Vector2(cos(a), sin(a))
		draw_line(c + dir * (radius + 6), c + dir * (radius + 16), Color("3a2a20"), 2.0)
		var s := str(i)
		var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var p := c + dir * (radius - 6)
		# 数字は輪といっしょに回るので、文字の向きも外向きにそろえる
		draw_set_transform(p, a + PI / 2.0)
		draw_string(font, Vector2(-w / 2.0, font_size * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("3a2a20"))
		draw_set_transform(Vector2.ZERO, 0)
	draw_circle(c, radius - 34, Color("b89850"))
	draw_circle(c, radius - 44, Color("d8bc78"))


func top_number() -> int:
	var step := TAU / n
	return posmod(-roundi(rotation / step), n)
