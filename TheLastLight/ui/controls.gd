extends Control
const GREEN := Color("9bc6a1")
const ROWS := [
	["W A S D","Move"],["Mouse","Look Around"],["Left Click","Shoot"],
	["R","Reload"],["F","Flashlight ON/OFF"],["Shift","Sprint"],
	["Ctrl","Crouch"],["Hold Q","Spray Left"],["Hold E","Spray Right"],
	["Esc","Pause"],["F5","Restart"],["H","Hide Controls"]
]
var online := false
var opened := true
var panel := ColorRect.new()
var prompt: Label
var fade: Tween

func _ready() -> void:
	position = Vector2(32,112)
	mouse_filter = MOUSE_FILTER_IGNORE
	panel.color = Color(0.005,0.018,0.012,0.7)
	panel.size = Vector2(245,394)
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(panel)
	rule(0,0,3,47,GREEN)
	rule(16,46,213,1,Color(0.5,0.7,0.56,0.38))
	text_at(panel,"C O N T R O L S",16,13,GREEN,15)
	var rows := ROWS.duplicate(true)
	if online:
		rows[9] = ["X","Hold to assist"]
		rows[10] = ["Esc","Release mouse"]
	for i in rows.size():
		var y := 58+i*27
		text_at(panel,rows[i][0],16,y,GREEN)
		text_at(panel,rows[i][1],104,y,Color.WHITE)
	prompt = text_at(self,"[H] Show Controls",0,0,GREEN)
	prompt.add_theme_constant_override("outline_size",4)
	prompt.add_theme_color_override("font_outline_color",Color(0,0,0,0.8))
	prompt.modulate.a = 0
	panel.modulate.a = 0
	transition()

func text_at(parent: Control, value: String, x: int, y: int, color: Color, font := 14) -> Label:
	var label := Label.new()
	label.text = value
	label.position = Vector2(x,y)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color",color)
	label.add_theme_font_size_override("font_size",font)
	parent.add_child(label)
	return label

func rule(x: int, y: int, w: int, h: int, color: Color) -> void:
	var bar := ColorRect.new()
	bar.position = Vector2(x,y)
	bar.size = Vector2(w,h)
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	bar.color = color
	panel.add_child(bar)

func toggle() -> void:
	opened = not opened
	transition()

func transition() -> void:
	if fade:
		fade.kill()
	fade = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	fade.tween_property(panel,"modulate:a",1.0 if opened else 0.0,0.23)
	fade.tween_property(prompt,"modulate:a",0.0 if opened else 1.0,0.23)
