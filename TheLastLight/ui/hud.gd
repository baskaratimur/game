extends CanvasLayer
const R = preload("res://rules.gd")
const CREAM := Color("e6e2c9")
const GOLD := Color("edbf73")
var hp := []
var bullets: Label
var count: Label
var hint: Label
var cross: Label
var banner: Label
var blood := ColorRect.new()
var controls := preload("res://ui/controls.gd").new()
var stopped := false

func caption(at: Vector2, size: Vector2, text: String, font: int, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	add_child(l)
	l.position = at
	l.size = size
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text = text
	l.add_theme_font_size_override("font_size",font)
	l.add_theme_color_override("font_color",CREAM)
	l.add_theme_color_override("font_outline_color",Color(0,0,0,0.62))
	l.add_theme_constant_override("outline_size",4)
	return l

func _ready() -> void:
	add_child(controls)
	add_child(blood)
	blood.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blood.color = Color(0.6,0.04,0,0)
	blood.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption(Vector2(44,27),Vector2(350,30),"T H E   L A S T   L I G H T",16,HORIZONTAL_ALIGNMENT_LEFT).modulate = GOLD
	count = caption(Vector2(954,26),Vector2(280,30),"SI AKAR     /     01",17,HORIZONTAL_ALIGNMENT_RIGHT)
	caption(Vector2(46,617),Vector2(200,30),"K O N D I S I",13,HORIZONTAL_ALIGNMENT_LEFT)
	for i in 3:
		var bar := ColorRect.new()
		bar.position = Vector2(46+46*i,654)
		bar.size = Vector2(40,7)
		add_child(bar)
		hp.append(bar)
	bullets = caption(Vector2(972,614),Vector2(260,60),"",30,HORIZONTAL_ALIGNMENT_RIGHT)
	cross = caption(Vector2(620,340),Vector2(40,40),"•",21)
	hint = caption(Vector2(156,578),Vector2(968,100),"",17)
	banner = caption(Vector2(0,237),Vector2(1280,246),"",31)
	banner.modulate = GOLD

func hit() -> void:
	blood.color.a = 0.56
	create_tween().tween_property(blood,"color:a",0,0.6)

func message(title: String) -> void:
	banner.text = title
	stopped = not title.is_empty()
	cross.visible = not stopped
	hint.visible = not stopped

func update(p, root, _dt: float) -> void:
	for i in hp.size():
		hp[i].color = (GOLD if p.hp==1 else CREAM) if i<p.hp else Color("4a4142")
	bullets.text = "%d   /   ∞"%p.ammo
	count.text = "SI AKAR     /     0%d"%int(root.hp>0)
	cross.text = "×" if p.confirm>0 else "•"
	cross.modulate = GOLD if p.confirm>0 else Color.WHITE
	if p.reload_left>0:
		hint.text = "Mengisi magasin   %.1f dtk"%p.reload_left
	elif p.status:
		hint.text = p.status
	elif not p.ammo:
		hint.text = "Magasin kosong    •    R untuk isi ulang"
	else:
		hint.text = ""
