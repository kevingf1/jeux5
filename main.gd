extends Node2D
## Night Train Tycoon : Express des Âmes — MVP (étapes 0-2).
## Boucle courte : fusion d'ingrédients -> servir les passagers.
## Boucle longue : gagner des pièces -> débloquer des wagons -> gare suivante.
## Tout est dessiné par code (2D, pas d'assets externes).

const W := 1152.0
const H := 648.0
const TAU := PI * 2.0
const SAVE_PATH := "user://save.json"
const GRID_N := 4
const CELL := 72.0
const BOARD_RECT := Rect2(417, 236, 318, 318)
const HAND_POS := Vector2(750, 250)
const HAND_SLOT := 68.0
const HAND_GAP := 8.0
const SHOP_POS := Vector2(932, 250)
const SHOP_SIZE := Vector2(196, 352)
const MAX_HAND := 6
const STATION_TIME := 60.0
const MAX_OFFLINE := 28800  # 8 h de gains hors-ligne max
const BASES := ["herbe", "poisson", "pain", "lune"]

const ITEMS := {
	"herbe":    {"name": "Herbe",    "lvl": 1, "color": Color("#7cf29c"), "shape": "leaf"},
	"poisson":  {"name": "Poisson",  "lvl": 1, "color": Color("#6ee7ff"), "shape": "fish"},
	"pain":     {"name": "Pain",     "lvl": 1, "color": Color("#ffd166"), "shape": "loaf"},
	"lune":     {"name": "Lune",     "lvl": 1, "color": Color("#c9b3ff"), "shape": "moon"},
	"the":      {"name": "Thé",      "lvl": 2, "color": Color("#a7f3d0"), "shape": "tea"},
	"sandwich": {"name": "Sandwich", "lvl": 2, "color": Color("#ffb066"), "shape": "sandwich"},
	"roule":    {"name": "Roulé",    "lvl": 3, "color": Color("#7dd3fc"), "shape": "roll"},
	"nuit":     {"name": "Nuit",     "lvl": 4, "color": Color("#a78bfa"), "shape": "night"},
	"soupe":    {"name": "Soupe",    "lvl": 3, "color": Color("#ffc98a"), "shape": "bowl"},
	"etoile":   {"name": "Étoile",   "lvl": 4, "color": Color("#ffe066"), "shape": "star"},
	"festin":   {"name": "Festin",   "lvl": 4, "color": Color("#ff9f6b"), "shape": "cloche"},
	"reve":     {"name": "Rêve",     "lvl": 5, "color": Color("#e9a6ff"), "shape": "cloud"},
}
const RECIPES := {
	"herbe+lune": "the",
	"poisson+pain": "sandwich",
	"the+poisson": "roule",
	"lune+sandwich": "nuit",
	"the+pain": "soupe",
	"roule+lune": "etoile",
	"sandwich+roule": "festin",
	"nuit+etoile": "reve",
}
const REWARDS := {"the": 14, "sandwich": 14, "roule": 24, "nuit": 38, "soupe": 22, "etoile": 34, "festin": 34, "reve": 50}

const REGIONS := [
	{"name": "La Forêt d'Automne", "sky_top": Color("#070a1f"), "sky_bot": Color("#2a2f6b"), "hill1": Color("#101838"), "hill2": Color("#0c122b"), "moon": Color("#f4e8c8"), "crater": Color(0.85, 0.79, 0.62, 0.6), "fog": Color(0.62, 0.7, 1.0), "motes": [Color("#ffd166"), Color("#ffb066"), Color("#8fe3ff")]},
	{"name": "Les Cimes Enneigées", "sky_top": Color("#081226"), "sky_bot": Color("#3c5590"), "hill1": Color("#22345c"), "hill2": Color("#16264a"), "moon": Color("#eaf4ff"), "crater": Color(0.7, 0.8, 0.95, 0.55), "fog": Color(0.8, 0.9, 1.0), "motes": [Color("#ffffff"), Color("#bfe3ff"), Color("#eaf4ff")]},
	{"name": "La Côte Solaire", "sky_top": Color("#1c1038"), "sky_bot": Color("#a8553f"), "hill1": Color("#3a1f4f"), "hill2": Color("#2a163c"), "moon": Color("#ffd9a0"), "crater": Color(0.9, 0.7, 0.5, 0.55), "fog": Color(1.0, 0.75, 0.6), "motes": [Color("#ffd166"), Color("#ff8a8a"), Color("#ffb066")]},
]

const WAGONS := [
	{"id": "resto",  "name": "Wagon-resto",   "short": "Resto",        "cost": 0,   "income": 0.0, "color": Color("#2f4a8f")},
	{"id": "serre",  "name": "Wagon-serre",   "short": "Serre",        "cost": 50,  "income": 0.5, "color": Color("#2f7d5b")},
	{"id": "biblio", "name": "Bibliothèque",  "short": "Bibliothèque", "cost": 120, "income": 1.0, "color": Color("#6a4a9e")},
	{"id": "spa",    "name": "Spa thermal",   "short": "Spa thermal",  "cost": 200, "income": 2.0, "color": Color("#2a7f96")},
]
const SKIN_COST := 80
const SKINS := [Color("#4b63d6"), Color("#e05a8a"), Color("#1f9d8b"), Color("#d98a2b")]

const PASSENGER_TYPES := [
	{"name": "Mina",     "hair": Color("#ff8a5c"), "want": ["sandwich", "the", "soupe", "roule", "nuit", "etoile"], "time": 34.0},
	{"name": "Vieux Jo", "hair": Color("#c9d6f2"), "want": ["the", "soupe", "roule"], "time": 30.0},
	{"name": "Luna",     "hair": Color("#c084fc"), "want": ["the", "sandwich", "nuit", "etoile", "reve"], "time": 36.0},
	{"name": "Gus",      "hair": Color("#7cf29c"), "want": ["sandwich", "roule", "festin"], "time": 28.0},
	{"name": "Pivoine",  "hair": Color("#ff5b8b"), "want": ["nuit", "soupe", "festin", "reve"], "time": 40.0},
	{"name": "Céleste",  "hair": Color("#5eead4"), "want": ["soupe", "etoile", "festin", "reve"], "time": 40.0},
]

# ---------- état ----------
var coins := 20
var station := 1
var station_t := STATION_TIME
var owned: Array = ["resto"]
var skin_idx := 0
var grid: Array = []          # 16 cases : "" ou id d'item
var hand: Array = []          # max 6 ids
var sel_kind := ""            # "" | "board" | "hand"
var sel_idx := -1
var passengers: Array = [null, null, null]
var spawn_timers: Array = [0.6, 1.8, 3.0]
var toast_text := ""
var toast_life := 0.0
var floaties: Array = []
var particles: Array = []
var stars: Array = []
var time_sec := 0.0
var train_dist := 0.0
var autosave_t := 0.0
var streak_good := 0   # capteurs de difficulté
var streak_bad := 0

# ---------- rendu / UI ----------
var font_bold: SystemFont
var font_black: SystemFont
var sb_card: StyleBoxFlat
var sb_panel: StyleBoxFlat
var sb_bar_bg: StyleBoxFlat
var ui: Control
var coins_lbl: Label
var shop_buttons: Array = []
var skin_button: Button
var add_button: Button
var hand_tex: StyleBoxFlat
# --- phase 3 : idle / turbo ---
var turbo_t := 0.0
var turbo_cd := 0.0
var claim_pending := 0
var idle_acc := 0.0
var turbo_button: Button
var claim_layer: Control
var claim_lbl: Label
var last_coins_shown := -1
# --- phase 4 : ambiance ---
var cell_pop: Array = []
var motes: Array = []
var vignette_tex: ImageTexture


func _buzz(ms: int = 18) -> void:
	# retour haptique uniquement sur mobile (sans effet sur PC)
	if OS.has_feature("android") or OS.has_feature("ios"):
		Input.vibrate_handheld(ms)


func _ready() -> void:
	Engine.max_fps = 60
	font_bold = _make_font(700, false)
	font_black = _make_font(900, true)
	sb_card = StyleBoxFlat.new()
	sb_card.bg_color = Color(0.03, 0.047, 0.125, 0.66)
	sb_card.border_color = Color(1, 1, 1, 0.14)
	sb_card.set_border_width_all(1)
	sb_card.set_corner_radius_all(14)
	sb_card.shadow_color = Color(0, 0, 0, 0.35)
	sb_card.shadow_size = 8
	sb_panel = StyleBoxFlat.new()
	sb_panel.bg_color = Color(0.03, 0.047, 0.125, 0.55)
	sb_panel.border_color = Color(1, 1, 1, 0.13)
	sb_panel.set_border_width_all(1)
	sb_panel.set_corner_radius_all(16)
	sb_panel.shadow_color = Color(0, 0, 0, 0.3)
	sb_panel.shadow_size = 8
	sb_bar_bg = StyleBoxFlat.new()
	sb_bar_bg.bg_color = Color(1, 1, 1, 0.1)
	sb_bar_bg.border_color = Color(1, 1, 1, 0.18)
	sb_bar_bg.set_border_width_all(1)
	sb_bar_bg.set_corner_radius_all(6)
	hand_tex = StyleBoxFlat.new()
	hand_tex.bg_color = Color(0.3, 0.45, 1.0, 0.1)
	hand_tex.set_corner_radius_all(12)
	for i in 70:
		stars.append({"pos": Vector2(randf_range(0, W), randf_range(0, 210)), "r": randf_range(0.6, 1.8), "ph": randf() * TAU})
	vignette_tex = _radial_texture(Color(0, 0, 0, 0), Color(0, 0, 0, 0.55))
	for i in 26:
		motes.append({"x": randf_range(0, W), "y": randf_range(60, 610), "r": randf_range(1.2, 3.0), "sp": randf_range(6.0, 20.0), "ph": randf() * TAU, "idx": i % 3})
	for i in GRID_N * GRID_N:
		cell_pop.append(0.0)
	_build_ui()
	_load_game()
	_reset_board()
	_refresh_ui()
	_refresh_shop()


func _make_font(weight: int, italic: bool) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Segoe UI", "Arial", "DejaVu Sans"])
	f.font_weight = weight
	f.font_italic = italic
	return f


func _radial_texture(inner: Color, outer: Color) -> ImageTexture:
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size * 0.5, size * 0.5)
	for y in size:
		for x in size:
			var t := clampf(Vector2(x, y).distance_to(c) / c.x, 0.0, 1.0)
			img.set_pixel(x, y, inner.lerp(outer, t))
	return ImageTexture.create_from_image(img)


func _btn(text: String, size := 13) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font_bold)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color("#eaf1ff"))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.7, 0.78, 0.92, 0.5))
	var mk := func(bg: Color, border: Color) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = border
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(12)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		return sb
	b.add_theme_stylebox_override("normal", mk.call(Color(0.14, 0.19, 0.42, 0.9), Color(1, 1, 1, 0.16)))
	b.add_theme_stylebox_override("hover", mk.call(Color(0.2, 0.27, 0.56, 0.95), Color(1, 1, 1, 0.34)))
	b.add_theme_stylebox_override("pressed", mk.call(Color(0.11, 0.15, 0.34, 0.95), Color(1, 1, 1, 0.28)))
	b.add_theme_stylebox_override("disabled", mk.call(Color(0.1, 0.13, 0.26, 0.55), Color(1, 1, 1, 0.08)))
	return b


func _label(text: String, size: int, color: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)

	# pastille pièces (haut droite)
	var coin_panel := Panel.new()
	var cp_style := sb_panel.duplicate() as StyleBoxFlat
	cp_style.content_margin_left = 0
	cp_style.content_margin_right = 0
	cp_style.bg_color = Color(0.03, 0.047, 0.125, 0.7)
	coin_panel.add_theme_stylebox_override("panel", cp_style)
	coin_panel.position = Vector2(992, 16)
	coin_panel.size = Vector2(136, 44)
	coin_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(coin_panel)
	var dot := ColorRect.new()
	dot.color = Color("#ffd166")
	dot.position = Vector2(16, 14)
	dot.size = Vector2(16, 16)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.rotation = PI * 0.25
	coin_panel.add_child(dot)
	coins_lbl = _label("20", 24, Color.WHITE, font_black)
	coins_lbl.position = Vector2(42, 3)
	coins_lbl.size = Vector2(86, 38)
	coins_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	coins_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	coin_panel.add_child(coins_lbl)

	# bouton ajouter ingrédient
	add_button = _btn("+ Ingrédient", 14)
	add_button.position = Vector2(HAND_POS.x, HAND_POS.y + 244)
	add_button.size = Vector2(168, 36)
	add_button.pressed.connect(_add_ingredient)
	ui.add_child(add_button)

	# boutique
	for i in WAGONS.size():
		var w: Dictionary = WAGONS[i]
		if w["cost"] <= 0:
			continue
		var b := _btn("%s · %d" % [w["short"], int(w["cost"])], 13)
		b.position = Vector2(SHOP_POS.x + 12, SHOP_POS.y + 40 + shop_buttons.size() * 62)
		b.size = Vector2(SHOP_SIZE.x - 24, 54)
		b.pressed.connect(_buy_wagon.bind(w["id"]))
		ui.add_child(b)
		shop_buttons.append(b)
	skin_button = _btn("Skin loco · %d" % SKIN_COST, 13)
	skin_button.position = Vector2(SHOP_POS.x + 12, SHOP_POS.y + 40 + shop_buttons.size() * 62)
	skin_button.size = Vector2(SHOP_SIZE.x - 24, 36)
	skin_button.pressed.connect(_buy_skin)
	ui.add_child(skin_button)

	# turbo local (phase 3)
	turbo_button = _btn("Turbo ×2 · 15s", 12)
	turbo_button.position = Vector2(992, 66)
	turbo_button.size = Vector2(136, 32)
	turbo_button.pressed.connect(_activate_turbo)
	ui.add_child(turbo_button)

	# popup de récolte hors-ligne
	claim_layer = Control.new()
	claim_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	claim_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	claim_layer.visible = false
	ui.add_child(claim_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.08, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	claim_layer.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	claim_layer.add_child(cc)
	var cpanel := PanelContainer.new()
	var cstyle := sb_panel.duplicate() as StyleBoxFlat
	cstyle.bg_color = Color(0.04, 0.06, 0.16, 0.97)
	cstyle.content_margin_left = 36
	cstyle.content_margin_right = 36
	cstyle.content_margin_top = 24
	cstyle.content_margin_bottom = 26
	cpanel.add_theme_stylebox_override("panel", cstyle)
	cc.add_child(cpanel)
	var ccol := VBoxContainer.new()
	ccol.alignment = BoxContainer.ALIGNMENT_CENTER
	ccol.add_theme_constant_override("separation", 10)
	cpanel.add_child(ccol)
	var c1 := _label("LE TRAIN A ROULÉ SANS TOI", 13, Color("#8fa3c8"), font_bold)
	c1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ccol.add_child(c1)
	claim_lbl = _label("+0 pièces", 44, Color("#ffd166"), font_black)
	claim_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ccol.add_child(claim_lbl)
	var c3 := _label("Gains de croisière accumulés", 13, Color(0.8, 0.86, 0.95), font_bold)
	c3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ccol.add_child(c3)
	var cbtn := _btn("RÉCOLTER", 16)
	cbtn.custom_minimum_size = Vector2(220, 46)
	cbtn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cbtn.pressed.connect(_claim_offline)
	ccol.add_child(cbtn)


func _refresh_ui() -> void:
	coins_lbl.text = str(coins)
	if last_coins_shown >= 0 and coins != last_coins_shown:
		coins_lbl.pivot_offset = coins_lbl.size * 0.5
		coins_lbl.scale = Vector2(1.22, 1.22)
		var tw := create_tween()
		tw.tween_property(coins_lbl, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	last_coins_shown = coins


func _mult() -> float:
	return 2.0 if turbo_t > 0.0 else 1.0


func _activate_turbo() -> void:
	if turbo_t > 0.0 or turbo_cd > 0.0:
		return
	turbo_t = 15.0
	turbo_cd = 45.0
	_push_toast("Turbo ×2 activé pendant 15 s !")
	_fx_buy(Vector2(1060, 84))
	_refresh_turbo()


func _refresh_turbo() -> void:
	if turbo_t > 0.0:
		turbo_button.text = "×2 · %ds" % int(ceil(turbo_t))
		turbo_button.disabled = true
		turbo_button.add_theme_color_override("font_disabled_color", Color("#ffd166"))
	elif turbo_cd > 0.0:
		turbo_button.text = "Turbo · %ds" % int(ceil(turbo_cd))
		turbo_button.disabled = true
		turbo_button.add_theme_color_override("font_disabled_color", Color(0.7, 0.78, 0.92, 0.55))
	else:
		turbo_button.text = "Turbo ×2 · 15s"
		turbo_button.disabled = false


func _show_claim() -> void:
	claim_lbl.text = "+%d pièces" % claim_pending
	claim_layer.visible = true


func _claim_offline() -> void:
	if claim_pending <= 0:
		return
	coins += claim_pending
	claim_pending = 0
	claim_layer.visible = false
	_refresh_ui()
	_refresh_shop()
	_save_game()


func _refresh_shop() -> void:
	var k := 0
	for w in WAGONS:
		if w["cost"] <= 0:
			continue
		var b: Button = shop_buttons[k]
		k += 1
		if owned.has(w["id"]):
			b.text = "✓ " + w["short"]
			b.disabled = true
		else:
			b.text = "%s · %d" % [w["short"], int(w["cost"])]
			b.disabled = coins < int(w["cost"])
	add_button.disabled = hand.size() >= MAX_HAND
	skin_button.disabled = coins < SKIN_COST


# =====================================================================
#  SAUVEGARDE / CHARGEMENT (idle minimal : revenus hors-ligne plafonnés)
# =====================================================================
func _income_per_sec() -> float:
	var inc := 0.0
	for w in WAGONS:
		if owned.has(w["id"]):
			inc += float(w["income"])
	return inc


func _load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	coins = int(data.get("coins", 20))
	station = maxi(1, int(data.get("station", 1)))
	skin_idx = int(data.get("skin", 0)) % SKINS.size()
	owned = ["resto"]
	for id in data.get("owned", []):
		var s := str(id)
		if s != "resto" and not owned.has(s):
			owned.append(s)
	var now := int(Time.get_unix_time_from_system())
	var elapsed := clampi(now - int(data.get("last_seen", now)), 0, MAX_OFFLINE)
	var gain := int(floor(elapsed * _income_per_sec()))
	if gain > 0:
		claim_pending = gain
		_show_claim()


func _save_game() -> void:
	var data := {
		"coins": coins,
		"station": station,
		"owned": owned,
		"skin": skin_idx,
		"last_seen": int(Time.get_unix_time_from_system()),
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == MainLoop.NOTIFICATION_APPLICATION_PAUSED:
		_save_game()


# =====================================================================
#  LOGIQUE DE JEU
# =====================================================================
func _reset_board() -> void:
	grid.clear()
	for i in GRID_N * GRID_N:
		grid.append("")
	hand.clear()
	sel_kind = ""
	sel_idx = -1


func _merge(a: String, b: String) -> String:
	var k := a + "+" + b
	if RECIPES.has(k):
		return RECIPES[k]
	k = b + "+" + a
	if RECIPES.has(k):
		return RECIPES[k]
	return ""


func _add_ingredient() -> void:
	if hand.size() >= MAX_HAND:
		return
	hand.append(BASES[randi() % BASES.size()])
	_refresh_shop()


func _sel_item() -> String:
	if sel_kind == "board" and sel_idx >= 0 and sel_idx < grid.size():
		return grid[sel_idx]
	if sel_kind == "hand" and sel_idx >= 0 and sel_idx < hand.size():
		return hand[sel_idx]
	return ""


func _clear_sel() -> void:
	sel_kind = ""
	sel_idx = -1


func _fx_merge(pos: Vector2, item: String) -> void:
	var it: Dictionary = ITEMS[item]
	_push_floaty(pos + Vector2(0, -18), it["name"] + " !", it["color"], 20.0)
	var col: Color = it["color"]
	for i in 14:
		var a := randf() * TAU
		var sp := randf_range(60.0, 260.0)
		particles.append({"pos": pos, "vel": Vector2(cos(a), sin(a)) * sp, "life": 0.0, "max": randf_range(0.35, 0.65), "size": randf_range(4.0, 8.0), "color": col if i % 3 != 0 else Color.WHITE, "rot": randf() * TAU, "vr": randf_range(-9.0, 9.0)})


func _click_board(i: int) -> void:
	if i < 0 or i >= grid.size():
		return
	var c := _cell_center(i)
	if sel_kind == "":
		if grid[i] != "":
			sel_kind = "board"
			sel_idx = i
		return
	if sel_kind == "board":
		if sel_idx == i:
			_clear_sel()
			return
		if grid[i] == "":
			grid[i] = grid[sel_idx]
			grid[sel_idx] = ""
			_clear_sel()
			return
		var res := _merge(grid[sel_idx], grid[i])
		if res != "":
			grid[i] = res
			grid[sel_idx] = ""
			_clear_sel()
			cell_pop[i] = 1.0
			_fx_merge(c, res)
			_buzz(12)
		else:
			sel_idx = i
		return
	# sélection depuis la main
	var held: String = hand[sel_idx]
	if grid[i] == "":
		grid[i] = held
		hand.remove_at(sel_idx)
		_clear_sel()
		_refresh_shop()
		return
	var res2 := _merge(held, grid[i])
	if res2 != "":
		grid[i] = res2
		hand.remove_at(sel_idx)
		_clear_sel()
		cell_pop[i] = 1.0
		_fx_merge(c, res2)
		_buzz(12)
		_refresh_shop()
	else:
		_push_toast("Ces deux ingrédients ne se fusionnent pas")


func _click_hand(j: int) -> void:
	if j < 0:
		return
	if j >= hand.size():
		_clear_sel()
		return
	if sel_kind == "hand" and sel_idx == j:
		_clear_sel()
		return
	if sel_kind == "board":
		if hand.size() >= MAX_HAND:
			_push_toast("Main pleine (6 max)")
			return
		hand.append(grid[sel_idx])
		grid[sel_idx] = ""
		_clear_sel()
		_refresh_shop()
		return
	sel_kind = "hand"
	sel_idx = j


func _serve_passenger(slot: int) -> void:
	if slot < 0 or slot >= passengers.size():
		return
	var p = passengers[slot]
	if p == null or p["state"] != "in":
		return
	var item := _sel_item()
	if item == "":
		_push_toast("Sélectionne d'abord un plat ou une boisson")
		return
	if item != p["order"]:
		_push_toast("%s demande : %s" % [p["name"], ITEMS[p["order"]]["name"]])
		return
	# retirer l'objet de sa source
	if sel_kind == "board":
		grid[sel_idx] = ""
	else:
		hand.remove_at(sel_idx)
	_clear_sel()
	var gain := int(round(float(p["reward"]) * _mult()))
	coins += gain
	_refresh_ui()
	_refresh_shop()
	var pos := Vector2(220, 252 + slot * 70 + 31)
	_push_floaty(pos + Vector2(60, -16), "+%d pièces" % gain, Color("#ffd166"), 20.0)
	for i in 16:
		var a := randf() * TAU
		var sp := randf_range(60.0, 280.0)
		particles.append({"pos": pos, "vel": Vector2(cos(a), sin(a)) * sp, "life": 0.0, "max": randf_range(0.35, 0.7), "size": randf_range(4.0, 7.0), "color": [Color("#ffd166"), Color("#7cf29c"), Color("#6ee7ff"), Color.WHITE][i % 4], "rot": randf() * TAU, "vr": randf_range(-9.0, 9.0)})
	streak_good += 1
	streak_bad = 0
	_buzz(22)
	p["state"] = "out"
	p["anim"] = 0.0
	spawn_timers[slot] = randf_range(1.6, 3.0)
	_save_game()


func _click_passenger(slot: int) -> void:
	if slot < 0 or slot >= passengers.size():
		return
	var p = passengers[slot]
	if p == null or p["state"] != "in":
		return
	var r := Rect2(24, 252 + slot * 70, 384, 62)
	if not r.has_point(get_viewport().get_mouse_position()):
		return
	_serve_passenger(slot)


func _max_order_lvl() -> int:
	if station >= 10:
		return 5
	if station >= 6:
		return 4
	if station >= 3:
		return 3
	return 2


func _spawn_passenger(slot: int) -> void:
	# les plats niveau 3+ n'apparaissent qu'avec la progression des gares :
	# on ne garde que les passagers ayant au moins une commande débloquée
	var max_lvl := _max_order_lvl()
	var types: Array = []
	for tt in PASSENGER_TYPES:
		for w in tt["want"]:
			if int(ITEMS[w]["lvl"]) <= max_lvl:
				types.append(tt)
				break
	var t: Dictionary = types[randi() % types.size()]
	var pool: Array = []
	for w in t["want"]:
		if int(ITEMS[w]["lvl"]) <= max_lvl:
			pool.append(w)
	var order: String = pool[randi() % pool.size()]
	var lvl := int(ITEMS[order]["lvl"])
	# capteurs de difficulté : 2 échecs d'affilée -> plus de temps, 4 réussites -> un peu moins
	var bias := 0.0
	if streak_bad >= 2:
		bias = 6.0
	elif streak_good >= 4:
		bias = -3.0
	var time_s := float(t["time"]) + (lvl - 2) * 3.0 - minf(6.0, station * 0.4) + bias
	time_s = clampf(time_s, 14.0, 60.0)
	var p := {
		"name": t["name"], "hair": t["hair"], "order": order,
		"reward": int(REWARDS[order]) + (station - 1) * 2,
		"time": time_s, "max": time_s,
		"state": "in", "anim": 0.0,
	}
	passengers[slot] = p


func _buy_wagon(id: String) -> void:
	if owned.has(id):
		return
	for w in WAGONS:
		if w["id"] == id:
			if coins < int(w["cost"]):
				return
			coins -= int(w["cost"])
			owned.append(id)
			_push_toast("%s débloqué ! +%s pièces/s" % [w["name"], str(w["income"])])
			_fx_buy(Vector2(SHOP_POS.x + 98, SHOP_POS.y + 80))
			_refresh_ui()
			_refresh_shop()
			_save_game()
			return


func _buy_skin() -> void:
	if coins < SKIN_COST:
		return
	coins -= SKIN_COST
	skin_idx = (skin_idx + 1) % SKINS.size()
	_push_toast("Nouvelle couleur de locomotive !")
	_fx_buy(Vector2(SHOP_POS.x + 98, SHOP_POS.y + 300))
	_refresh_ui()
	_refresh_shop()
	_save_game()


func _fx_buy(pos: Vector2) -> void:
	for i in 22:
		var a := randf() * TAU
		var sp := randf_range(60.0, 320.0)
		particles.append({"pos": pos, "vel": Vector2(cos(a), sin(a)) * sp, "life": 0.0, "max": randf_range(0.4, 0.8), "size": randf_range(4.0, 8.0), "color": [Color("#ffd166"), Color("#7cf29c"), Color.WHITE][i % 3], "rot": randf() * TAU, "vr": randf_range(-10.0, 10.0)})


func _push_toast(text: String) -> void:
	toast_text = text
	toast_life = 2.4


func _push_floaty(pos: Vector2, text: String, color: Color, size: float) -> void:
	floaties.append({"pos": pos, "text": text, "color": color, "size": size, "life": 0.0, "max": 1.0})


func _region_index() -> int:
	return clampi((station - 1) / 6, 0, REGIONS.size() - 1)


func _station_event() -> void:
	var prev_region := _region_index()
	station += 1
	station_t = STATION_TIME
	var bonus := int(round((15 + station * 10) * _mult()))
	coins += bonus
	if _region_index() != prev_region:
		_push_toast("Nouvelle région : %s ! +%d pièces" % [REGIONS[_region_index()]["name"], bonus])
	else:
		_push_toast("Gare suivante ! Bonus de gare : +%d pièces" % bonus)
	_push_floaty(Vector2(576, 150), "+%d" % bonus, Color("#ffd166"), 26.0)
	_fx_buy(Vector2(576, 130))
	_refresh_ui()
	_refresh_shop()
	_save_game()


# =====================================================================
#  BOUCLE
# =====================================================================
func _physics_process(delta: float) -> void:
	time_sec += delta
	train_dist += delta * 110.0

	# turbo local
	if turbo_cd > 0.0:
		turbo_cd = maxf(0.0, turbo_cd - delta)
	if turbo_t > 0.0:
		turbo_t = maxf(0.0, turbo_t - delta)
		if turbo_t == 0.0:
			_push_toast("Turbo terminé")
	_refresh_turbo()

	for i in GRID_N * GRID_N:
		cell_pop[i] = maxf(0.0, cell_pop[i] - delta * 4.0)

	if claim_pending == 0:
		# revenu passif (idle) qui s'égrène en direct
		var inc := _income_per_sec()
		if inc > 0.0:
			idle_acc += inc * _mult() * delta
			if idle_acc >= 1.0:
				var whole := int(floor(idle_acc))
				idle_acc -= whole
				coins += whole
				_refresh_ui()
				_refresh_shop()

		# gare
		station_t -= delta
		if station_t <= 0.0:
			_station_event()

		# passagers
		for i in 3:
			var p = passengers[i]
			if p == null:
				spawn_timers[i] -= delta
				if spawn_timers[i] <= 0.0:
					_spawn_passenger(i)
			else:
				p["anim"] = float(p["anim"]) + delta
				if p["state"] == "in":
					p["time"] = float(p["time"]) - delta
					if p["time"] <= 0.0:
						_push_toast("%s est descendu sans son plat..." % p["name"])
						streak_bad += 1
						streak_good = 0
						p["state"] = "out"
						p["anim"] = 0.0
						spawn_timers[i] = randf_range(1.8, 3.2)
				elif float(p["anim"]) >= 0.42:
					passengers[i] = null

	# fx
	for i in range(particles.size() - 1, -1, -1):
		var q: Dictionary = particles[i]
		q["life"] = float(q["life"]) + delta
		if q["life"] >= float(q["max"]):
			particles.pop_at(i)
			continue
		q["vel"] = q["vel"] * maxf(0.0, 1.0 - 2.2 * delta)
		q["pos"] = q["pos"] + q["vel"] * delta
		q["rot"] = float(q["rot"]) + float(q["vr"]) * delta
	for i in range(floaties.size() - 1, -1, -1):
		var f: Dictionary = floaties[i]
		f["life"] = float(f["life"]) + delta
		f["pos"] = f["pos"] + Vector2(0, -42.0 * delta)
		if f["life"] >= float(f["max"]):
			floaties.pop_at(i)
	if toast_life > 0.0:
		toast_life = maxf(0.0, toast_life - delta)

	autosave_t += delta
	if autosave_t >= 15.0:
		autosave_t = 0.0
		_save_game()

	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var m := event as InputEventMouseButton
		if m.pressed and m.button_index == MOUSE_BUTTON_LEFT:
			_handle_click(m.position)
	elif event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			if k.keycode >= KEY_1 and k.keycode <= KEY_6:
				_click_hand(k.keycode - KEY_1)


func _handle_click(pos: Vector2) -> void:
	# passagers
	for i in 3:
		if passengers[i] != null and Rect2(24, 252 + i * 70, 384, 62).has_point(pos):
			_click_passenger(i)
			return
	# plateau
	if BOARD_RECT.has_point(pos):
		var col := int((pos.x - BOARD_RECT.position.x - 6.0) / (CELL + 6.0))
		var row := int((pos.y - BOARD_RECT.position.y - 6.0) / (CELL + 6.0))
		if col >= 0 and col < GRID_N and row >= 0 and row < GRID_N:
			_click_board(row * GRID_N + col)
			return
	# main
	var hand_rect := Rect2(HAND_POS.x, HAND_POS.y, 168, 240)
	if hand_rect.has_point(pos):
		var col2 := int((pos.x - HAND_POS.x - 12.0) / (HAND_SLOT + HAND_GAP))
		var row2 := int((pos.y - HAND_POS.y - 10.0) / (HAND_SLOT + HAND_GAP))
		if col2 >= 0 and col2 < 2 and row2 >= 0 and row2 < 3:
			_click_hand(row2 * 2 + col2)
		return
	# clic dans le vide : désélection
	_clear_sel()


# =====================================================================
#  DESSIN
# =====================================================================
func _cell_rect(i: int) -> Rect2:
	var col := i % GRID_N
	var row := i / GRID_N
	return Rect2(BOARD_RECT.position.x + 6.0 + col * (CELL + 6.0), BOARD_RECT.position.y + 6.0 + row * (CELL + 6.0), CELL, CELL)


func _cell_center(i: int) -> Vector2:
	return _cell_rect(i).get_center()


func _hand_slot_rect(j: int) -> Rect2:
	var col := j % 2
	var row := j / 2
	return Rect2(HAND_POS.x + 12.0 + col * (HAND_SLOT + HAND_GAP), HAND_POS.y + 10.0 + row * (HAND_SLOT + HAND_GAP), HAND_SLOT, HAND_SLOT)


func _text_center(font: Font, text: String, pos: Vector2, size: int, color: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, Vector2(pos.x - w * 0.5, pos.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _text_right(font: Font, text: String, pos: Vector2, size: int, color: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, Vector2(pos.x - w, pos.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _draw() -> void:
	_draw_sky()
	_draw_train()
	_draw_motes()
	_draw_board()
	_draw_hand()
	_draw_shop_bg()
	_draw_passengers()
	_draw_particles()
	_draw_floaties()
	_draw_toast()
	_draw_drag()
	_draw_top_hud()
	draw_texture_rect(vignette_tex, Rect2(0, 0, W, H), false)


func _draw_sky() -> void:
	var reg: Dictionary = REGIONS[_region_index()]
	var top: Color = reg["sky_top"]
	var bot: Color = reg["sky_bot"]
	var bands := 14
	for i in bands:
		var t0 := float(i) / bands
		var t1 := float(i + 1) / bands
		var y0 := lerpf(0.0, 230.0, t0 * t0 * 0.4 + t0 * 0.6)
		var y1 := lerpf(0.0, 230.0, t1 * t1 * 0.4 + t1 * 0.6)
		draw_rect(Rect2(0, y0, W, y1 - y0 + 1.0), top.lerp(bot, t0))
	draw_rect(Rect2(0, 230, W, H - 230), Color("#080d1d"))
	# étoiles (parallaxe lente avec le train)
	for s in stars:
		var sx := fposmod(float(s["pos"].x) - train_dist * 0.02, W)
		var a := 0.3 + 0.5 * sin(time_sec * 2.0 + float(s["ph"]))
		draw_circle(Vector2(sx, s["pos"].y), s["r"], Color(0.9, 0.94, 1.0, a))
	# lune (halo qui respire)
	var mc := Vector2(1030, 86)
	var pulse := 1.0 + 0.07 * sin(time_sec * 0.8)
	var moon: Color = reg["moon"]
	var crater: Color = reg["crater"]
	draw_circle(mc, 60.0 * pulse, Color(moon.r, moon.g, moon.b, 0.055))
	draw_circle(mc, 42.0 * pulse, Color(moon.r, moon.g, moon.b, 0.11))
	draw_circle(mc, 27, moon)
	draw_circle(mc + Vector2(-8, -6), 5, crater)
	draw_circle(mc + Vector2(9, 8), 7, crater)
	# nappes de brume en parallaxe
	var fog: Color = reg["fog"]
	for i in 6:
		var fx := fposmod(i * 230.0 + time_sec * (4.0 + i) - train_dist * 0.03, W + 520.0) - 260.0
		var fy := 148.0 + (i % 3) * 26.0
		draw_set_transform(Vector2(fx, fy), 0.0, Vector2(2.8, 0.55))
		draw_circle(Vector2.ZERO, 46.0, Color(fog.r, fog.g, fog.b, 0.06))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# collines lointaines
	var hill1 := PackedVector2Array([Vector2(0, 210), Vector2(0, 172), Vector2(120, 138), Vector2(260, 170), Vector2(400, 132), Vector2(560, 172), Vector2(700, 140), Vector2(860, 176), Vector2(1000, 146), Vector2(1152, 176), Vector2(1152, 210)])
	draw_colored_polygon(hill1, reg["hill1"])
	var hill2 := PackedVector2Array([Vector2(0, 214), Vector2(0, 192), Vector2(170, 168), Vector2(330, 196), Vector2(500, 172), Vector2(680, 198), Vector2(840, 170), Vector2(1010, 196), Vector2(1152, 180), Vector2(1152, 214)])
	draw_colored_polygon(hill2, reg["hill2"])


func _draw_wheel(c: Vector2, r: float) -> void:
	draw_circle(c, r, Color("#171d36"))
	draw_circle(c, r * 0.62, Color("#2a355c"))
	var a := -train_dist / r
	draw_line(c + Vector2(cos(a), sin(a)) * r * 0.15, c + Vector2(cos(a), sin(a)) * r * 0.58, Color("#7f8fc4"), 2.5)
	draw_circle(c, r * 0.16, Color("#ffd166"))


var rr_cache: Dictionary = {}


func _round_rect(rect: Rect2, radius: int, color: Color, border := Color(0, 0, 0, 0), bw := 0) -> void:
	# cache : évite de recréer un StyleBoxFlat à chaque image (perf mobile)
	var key := "%d|%s|%s|%d" % [radius, color.to_html(true), border.to_html(true), bw]
	var sb: StyleBoxFlat = rr_cache.get(key)
	if sb == null:
		if rr_cache.size() > 400:
			rr_cache.clear()
		sb = StyleBoxFlat.new()
		sb.bg_color = color
		sb.set_corner_radius_all(radius)
		if bw > 0:
			sb.border_color = border
			sb.set_border_width_all(bw)
		rr_cache[key] = sb
	draw_style_box(sb, rect)


func _draw_train() -> void:
	# faux 2.5D : face latérale + toit + face avant, décalés par un vecteur de profondeur
	var D := Vector2(15, -10)
	var rail_y := 188.0
	var ly := 134.0
	var lh := 42.0

	# lit de la voie, traverses, rail
	draw_rect(Rect2(24, rail_y - 4, 1104, 20), Color(0.04, 0.055, 0.12, 0.85))
	for x in range(30, 1128, 34):
		draw_rect(Rect2(x, rail_y - 2, 5, 15), Color("#1b2344"))
	draw_rect(Rect2(24, rail_y + 9, 1104, 4), Color("#2a355c"))
	draw_rect(Rect2(24, rail_y + 9, 1104, 1.5), Color("#54639c"))
	# ombre portée douce sous le train
	draw_set_transform(Vector2(570, rail_y + 14), 0.0, Vector2(5.4, 0.16))
	draw_circle(Vector2.ZERO, 100.0, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# --- locomotive (face vers la gauche) ---
	var skin: Color = SKINS[skin_idx]
	var lx := 58.0
	var lw := 184.0
	# faisceau chaud du phare
	draw_colored_polygon(PackedVector2Array([Vector2(lx + 8, ly + 14), Vector2(lx - 150, ly - 24), Vector2(lx - 150, ly + 52)]), Color(1.0, 0.88, 0.58, 0.055))
	draw_colored_polygon(PackedVector2Array([Vector2(lx + 8, ly + 14), Vector2(lx - 90, ly + 2), Vector2(lx - 90, ly + 26)]), Color(1.0, 0.88, 0.58, 0.06))
	# toit (parallélogramme) + face droite
	draw_colored_polygon(PackedVector2Array([Vector2(lx + 4, ly), Vector2(lx + 4 + D.x, ly + D.y), Vector2(lx + lw + D.x, ly + D.y), Vector2(lx + lw, ly)]), skin.lightened(0.24))
	draw_colored_polygon(PackedVector2Array([Vector2(lx + lw, ly), Vector2(lx + lw + D.x, ly + D.y), Vector2(lx + lw + D.x, ly + D.y + lh), Vector2(lx + lw, ly + lh)]), skin.darkened(0.38))
	# cabine (à droite)
	_round_rect(Rect2(lx + lw - 58, ly - 21, 50, 30), 8, skin.lightened(0.06), Color(0, 0, 0, 0.35), 2)
	draw_colored_polygon(PackedVector2Array([Vector2(lx + lw - 58, ly - 21), Vector2(lx + lw - 58 + D.x, ly - 21 + D.y), Vector2(lx + lw - 8 + D.x, ly - 21 + D.y), Vector2(lx + lw - 8, ly - 21)]), skin.lightened(0.28))
	draw_circle(Vector2(lx + lw - 33, ly - 6), 16, Color(1.0, 0.85, 0.55, 0.18))
	_round_rect(Rect2(lx + lw - 47, ly - 14, 26, 16), 5, Color("#ffe2a0"), Color(0.15, 0.12, 0.2, 0.5), 2)
	# caisse de la chaudière
	_round_rect(Rect2(lx, ly, lw - 4, lh), 10, skin, Color(0, 0, 0, 0.35), 2)
	draw_rect(Rect2(lx + 6, ly + lh - 11, lw - 16, 6), Color(0.1, 0.13, 0.24))
	draw_rect(Rect2(lx + 16, ly + 22, 100, 4), skin.lightened(0.35))
	# cheminée sur le toit
	var fx := lx + 72.0
	draw_rect(Rect2(fx - 8, ly - 27, 16, 27), Color("#1b2340"))
	draw_rect(Rect2(fx - 12, ly - 31, 24, 6), Color("#2a355c"))
	draw_set_transform(Vector2(fx, ly - 31), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 11.0, Color("#3a4670"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# dôme + phare
	draw_circle(Vector2(lx + 126, ly + 1), 9, Color("#2a355c"))
	draw_circle(Vector2(lx + 8, ly + 14), 9, Color("#ffe9a8"))
	draw_circle(Vector2(lx + 8, ly + 14), 24, Color(1.0, 0.9, 0.6, 0.18))
	# roues
	_draw_wheel(Vector2(lx + 34, ly + lh - 2), 12)
	_draw_wheel(Vector2(lx + 96, ly + lh - 5), 16)
	_draw_wheel(Vector2(lx + 150, ly + lh - 5), 16)
	# fumée
	for i in 6:
		var ph := fmod(time_sec * 0.5 + i * 0.17, 1.0)
		var sx := fx + 4.0 - ph * 52.0 + sin(time_sec * 2.0 + i) * 5.0
		var sy := ly - 36.0 - ph * 70.0
		draw_circle(Vector2(sx, sy), 5.0 + ph * 13.0, Color(0.82, 0.86, 1.0, 0.24 * (1.0 - ph)))
	_text_center(font_black, "NTT", Vector2(lx + 88, ly + 36), 12, Color(1, 1, 1, 0.5))

	# --- wagons possédés ---
	var wx := 252.0
	for w in WAGONS:
		if not owned.has(w["id"]):
			continue
		var col: Color = w["color"]
		# toit + face droite
		draw_colored_polygon(PackedVector2Array([Vector2(wx + 4, ly), Vector2(wx + 4 + D.x, ly + D.y), Vector2(wx + 200 + D.x, ly + D.y), Vector2(wx + 200, ly)]), col.lightened(0.26))
		draw_colored_polygon(PackedVector2Array([Vector2(wx + 200, ly), Vector2(wx + 200 + D.x, ly + D.y), Vector2(wx + 200 + D.x, ly + D.y + lh), Vector2(wx + 200, ly + lh)]), col.darkened(0.4))
		# caisse
		_round_rect(Rect2(wx, ly + 3, 200, lh - 3), 10, col, Color(0, 0, 0, 0.35), 2)
		draw_rect(Rect2(wx + 6, ly + lh - 10, 188, 5), Color(0.1, 0.13, 0.24))
		# fenêtres chaudes + halo
		for k in 4:
			var wcx := wx + 36 + k * 45.0
			draw_circle(Vector2(wcx, ly + 20), 21, Color(1.0, 0.82, 0.5, 0.10))
			_round_rect(Rect2(wcx - 13, ly + 11, 26, 16), 5, Color("#ffe2a0"), Color(0.15, 0.12, 0.2, 0.5), 2)
		# aérateurs sur le toit
		for k in 2:
			var vx := wx + 40 + k * 84.0
			draw_colored_polygon(PackedVector2Array([Vector2(vx, ly - 1), Vector2(vx + D.x * 0.6, ly - 1 + D.y * 0.6), Vector2(vx + D.x * 0.6 + 26, ly - 1 + D.y * 0.6), Vector2(vx + 26, ly - 1)]), col.lightened(0.42))
		_draw_wheel(Vector2(wx + 40, ly + lh - 1), 12)
		_draw_wheel(Vector2(wx + 158, ly + lh - 1), 12)
		_text_center(font_bold, w["short"], Vector2(wx + 100, ly + 38), 11, Color(1, 1, 1, 0.75))
		wx += 206.0
	# emplacement verrouillé suivant
	if owned.size() < WAGONS.size():
		var locked: Dictionary = WAGONS[owned.size()]
		_round_rect(Rect2(wx, ly + 3, 200, lh - 3), 10, Color(1, 1, 1, 0.025), Color(1, 1, 1, 0.14), 2)
		_text_center(font_bold, "+ " + locked["short"], Vector2(wx + 100, ly + 28), 12, Color(1, 1, 1, 0.35))


func _draw_motes() -> void:
	# poussières lumineuses qui flottent (fond vivant)
	for m in motes:
		var mx := fposmod(float(m["x"]) + sin(time_sec * 0.4 + float(m["ph"])) * 26.0, W)
		var my := fposmod(float(m["y"]) - time_sec * float(m["sp"]), 620.0) + 10.0
		var a := 0.25 + 0.25 * sin(time_sec * 1.6 + float(m["ph"]))
		var cols: Array = REGIONS[_region_index()]["motes"]
		var c: Color = cols[int(m["idx"])]
		draw_circle(Vector2(mx, my), float(m["r"]) * 2.4, Color(c.r, c.g, c.b, a * 0.25))
		draw_circle(Vector2(mx, my), float(m["r"]), Color(c.r, c.g, c.b, a))


func _draw_item(id: String, c: Vector2, radius: float) -> void:
	if id == "":
		return
	var it: Dictionary = ITEMS[id]
	var col: Color = it["color"]
	draw_circle(c + Vector2(0, radius * 0.14), radius, Color(0, 0, 0, 0.32))
	draw_circle(c, radius, Color(0.07, 0.1, 0.24))
	draw_circle(c, radius - 3.0, col.darkened(0.76))
	draw_arc(c, 0.0, TAU, 36, radius - 1.5, col, 2.5)
	var s := radius * 0.52
	match it["shape"]:
		"leaf":
			draw_set_transform(c + Vector2(-s * 0.1, s * 0.15), -0.7, Vector2.ONE)
			draw_colored_polygon(PackedVector2Array([Vector2(-s, 0), Vector2(0, -s * 0.62), Vector2(s, 0), Vector2(0, s * 0.62)]), col)
			draw_line(Vector2(-s * 0.9, 0), Vector2(s * 0.9, 0), col.darkened(0.45), 2.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"fish":
			draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.75, 0), c + Vector2(s * 1.5, -s * 0.65), c + Vector2(s * 1.5, s * 0.65)]), col.darkened(0.2))
			draw_circle(c + Vector2(-s * 0.1, 0), s * 0.82, col)
			draw_circle(c + Vector2(s * 0.28, -s * 0.22), s * 0.15, Color(0.07, 0.1, 0.22))
		"loaf":
			draw_circle(c + Vector2(0, -s * 0.05), s * 0.92, col)
			draw_rect(Rect2(c.x - s * 0.92, c.y - s * 0.02, s * 1.84, s * 0.8), col)
			draw_line(c + Vector2(-s * 0.45, -s * 0.35), c + Vector2(-s * 0.2, -s * 0.62), col.darkened(0.45), 2.5)
			draw_line(c + Vector2(s * 0.1, -s * 0.35), c + Vector2(s * 0.35, -s * 0.62), col.darkened(0.45), 2.5)
		"moon":
			draw_circle(c, s * 0.95, col)
			draw_circle(c + Vector2(s * 0.46, -s * 0.2), s * 0.8, Color(0.085, 0.115, 0.27))
		"tea":
			_round_rect(Rect2(c.x - s * 0.72, c.y - s * 0.25, s * 1.25, s * 0.95), 6, col)
			draw_arc(c + Vector2(s * 0.68, s * 0.2), 0.0, TAU, 20, s * 0.3, col.darkened(0.15), 3.5)
			draw_arc(c + Vector2(-s * 0.28, -s * 0.68), -2.4, -0.7, 10, s * 0.3, Color(1, 1, 1, 0.65), 2.0)
			draw_arc(c + Vector2(s * 0.22, -s * 0.72), -2.4, -0.7, 10, s * 0.28, Color(1, 1, 1, 0.55), 2.0)
		"sandwich":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s, s * 0.62), c + Vector2(s, s * 0.62), c + Vector2(0, -s * 0.85)]), col)
			draw_line(c + Vector2(-s * 0.72, s * 0.2), c + Vector2(s * 0.72, s * 0.2), col.darkened(0.5), 3.0)
			draw_line(c + Vector2(-s * 0.45, -s * 0.22), c + Vector2(s * 0.45, -s * 0.22), col.lightened(0.35), 3.0)
		"roll":
			draw_circle(c, s, Color("#f2efe4"))
			draw_circle(c, s * 0.58, col)
			draw_rect(Rect2(c.x - s * 0.34, c.y - s, s * 0.68, s * 2.0), Color("#243044"))
		"night":
			draw_circle(c, s, Color("#3b2f7a"))
			draw_circle(c + Vector2(-s * 0.32, -s * 0.3), s * 0.34, Color("#f4e8c8"))
			draw_circle(c + Vector2(s * 0.4, -s * 0.4), s * 0.1, Color.WHITE)
			draw_circle(c + Vector2(s * 0.5, s * 0.15), s * 0.08, Color.WHITE)
			draw_circle(c + Vector2(s * 0.05, s * 0.5), s * 0.09, Color.WHITE)
		"bowl":
			var bowl := PackedVector2Array()
			for k in 15:
				var a := PI * float(k) / 14.0
				bowl.append(c + Vector2(cos(a) * s * 0.95, sin(a) * s * 0.72 + s * 0.15))
			draw_colored_polygon(bowl, col)
			draw_line(c + Vector2(-s * 1.0, s * 0.15), c + Vector2(s * 1.0, s * 0.15), col.lightened(0.35), 3.0)
			draw_arc(c + Vector2(-s * 0.3, -s * 0.5), -2.4, -0.7, 8, s * 0.26, Color(1, 1, 1, 0.65), 2.0)
			draw_arc(c + Vector2(s * 0.2, -s * 0.55), -2.4, -0.7, 8, s * 0.24, Color(1, 1, 1, 0.55), 2.0)
		"star":
			var pts := PackedVector2Array()
			for k in 10:
				var a2 := -PI * 0.5 + float(k) * PI / 5.0
				var rr := s if k % 2 == 0 else s * 0.46
				pts.append(c + Vector2(cos(a2), sin(a2)) * rr)
			draw_colored_polygon(pts, col)
			draw_circle(c, s * 0.2, col.lightened(0.5))
		"cloche":
			var dome := PackedVector2Array()
			for k in 15:
				var a3 := PI + PI * float(k) / 14.0
				dome.append(c + Vector2(cos(a3) * s * 0.9, sin(a3) * s * 0.85 + s * 0.42))
			draw_colored_polygon(dome, col)
			draw_rect(Rect2(c.x - s * 1.02, c.y + s * 0.38, s * 2.04, s * 0.2), col.lightened(0.25))
			draw_circle(c + Vector2(0, -s * 0.5), s * 0.17, col.lightened(0.4))
		"cloud":
			draw_circle(c + Vector2(-s * 0.55, s * 0.1), s * 0.55, col)
			draw_circle(c + Vector2(s * 0.1, -s * 0.2), s * 0.68, col)
			draw_circle(c + Vector2(s * 0.68, s * 0.18), s * 0.48, col)
			draw_rect(Rect2(c.x - s * 1.05, c.y + s * 0.15, s * 2.15, s * 0.5), col)
			draw_circle(c + Vector2(-s * 0.45, s * 0.2), s * 0.1, Color(0.25, 0.15, 0.4))
			draw_circle(c + Vector2(s * 0.35, s * 0.2), s * 0.1, Color(0.25, 0.15, 0.4))


func _draw_board() -> void:
	draw_style_box(sb_panel, BOARD_RECT)
	for i in GRID_N * GRID_N:
		var r := _cell_rect(i)
		var hover := r.has_point(get_viewport().get_mouse_position())
		_round_rect(r, 10, Color(1, 1, 1, 0.045 if not hover else 0.075), Color(1, 1, 1, 0.08), 1)
		var id: String = grid[i]
		if id != "":
			var c := r.get_center()
			var is_sel := sel_kind == "board" and sel_idx == i
			if is_sel:
				draw_arc(c, 0.0, TAU, 36, CELL * 0.46 + sin(time_sec * 6.0) * 2.0, Color("#ffd166"), 3.5)
				_round_rect(r, 10, Color(1, 0.82, 0.4, 0.1), Color("#ffd166"), 2)
				draw_circle(c, 27, Color(0, 0, 0, 0.55))
			else:
				_draw_item(id, c, 27.0 * (1.0 + 0.3 * float(cell_pop[i])))
	# compteur d'objets sur le plateau
	_text_center(font_bold, "PLATEAU DE FUSION", Vector2(BOARD_RECT.get_center().x, BOARD_RECT.position.y - 8.0), 11, Color(0.56, 0.64, 0.78))


func _draw_hand() -> void:
	var r := Rect2(HAND_POS.x, HAND_POS.y, 168, 240)
	draw_style_box(sb_panel, r)
	for j in 6:
		var sr := _hand_slot_rect(j)
		draw_style_box(hand_tex, sr)
		if j < hand.size():
			var c := sr.get_center()
			if sel_kind == "hand" and sel_idx == j:
				draw_arc(c, 0.0, TAU, 36, CELL * 0.44 + sin(time_sec * 6.0) * 2.0, Color("#ffd166"), 3.5)
				draw_circle(c, 25, Color(0, 0, 0, 0.55))
			else:
				_draw_item(hand[j], c, 25)
	_text_center(font_bold, "MAIN (max 6)", Vector2(HAND_POS.x + 84, HAND_POS.y - 8.0), 11, Color(0.56, 0.64, 0.78))


func _draw_shop_bg() -> void:
	draw_style_box(sb_panel, Rect2(SHOP_POS.x, SHOP_POS.y, SHOP_SIZE.x, SHOP_SIZE.y))
	_text_center(font_bold, "BOUTIQUE", Vector2(SHOP_POS.x + SHOP_SIZE.x * 0.5, SHOP_POS.y + 26), 12, Color(0.56, 0.64, 0.78))
	# rappel des recettes sous les passagers (2 colonnes)
	draw_string(font_bold, Vector2(30, 470), "FUSIONS", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.56, 0.64, 0.78, 0.95))
	var col1 := ["Herbe + Lune = Thé", "Poisson + Pain = Sandwich", "Thé + Pain = Soupe", "Thé + Poisson = Roulé"]
	var col2 := ["Roulé + Lune = Étoile", "Lune + Sandwich = Nuit", "Sandwich + Roulé = Festin", "Nuit + Étoile = Rêve"]
	for i in 4:
		var c := Color(0.56, 0.64, 0.78, 0.75)
		draw_string(font_bold, Vector2(30, 489 + i * 17), col1[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, c)
		draw_string(font_bold, Vector2(214, 489 + i * 17), col2[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, c)


func _draw_passengers() -> void:
	_text_center(font_bold, "PASSAGERS", Vector2(216, 238), 11, Color(0.56, 0.64, 0.78))
	for slot in 3:
		var p = passengers[slot]
		if p == null:
			continue
		var anim := clampf(float(p["anim"]) / (0.34 if p["state"] == "in" else 0.42), 0.0, 1.0)
		var slide := 1.0 - (1.0 - anim) * (1.0 - anim)
		if p["state"] == "out":
			slide = 1.0 - anim
		var ox := -430.0 * (1.0 - slide)
		var hover: bool = p["state"] == "in" and Rect2(24, 252 + slot * 70, 384, 62).has_point(get_viewport().get_mouse_position())
		var x := 24.0 + ox
		var y := 252.0 + slot * 70.0 - (3.0 if hover else 0.0) + (sin(time_sec * 1.8 + slot * 1.3) * 0.8 if p["state"] == "in" else 0.0)
		var rect := Rect2(x, y, 384, 62)
		var ratio := clampf(float(p["time"]) / float(p["max"]), 0.0, 1.0)
		var urgent: bool = ratio < 0.28 and p["state"] == "in"
		if urgent:
			sb_card.border_color = Color(1.0, 0.4, 0.45, 0.55 + 0.4 * sin(time_sec * 10.0))
		elif hover:
			sb_card.border_color = Color(1.0, 0.86, 0.55, 0.55)
		else:
			sb_card.border_color = Color(1, 1, 1, 0.14)
		draw_style_box(sb_card, rect)
		# avatar
		var ac := Vector2(x + 34, y + 31)
		draw_circle(ac, 21, Color("#1a2145"))
		draw_circle(ac + Vector2(0, -4), 16, p["hair"])
		draw_circle(ac + Vector2(0, 3), 12.5, Color("#f1c9a0"))
		draw_circle(ac + Vector2(0, -8), 14, p["hair"])
		draw_circle(ac + Vector2(-4.5, 2), 1.7, Color("#1a1226"))
		draw_circle(ac + Vector2(4.5, 2), 1.7, Color("#1a1226"))
		draw_arc(ac + Vector2(0, 6), 7.0, 0.25, PI - 0.25, 10, Color("#8a4b3a"), 1.8)
		# nom
		draw_string(font_bold, Vector2(x + 64, y + 22), p["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
		# commande
		var oid: String = p["order"]
		var ocol: Color = ITEMS[oid]["color"]
		_round_rect(Rect2(x + 64, y + 28, 152, 22), 8, Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.1), 1)
		draw_circle(Vector2(x + 77, y + 39), 6, ocol)
		draw_string(font_bold, Vector2(x + 88, y + 43), ITEMS[oid]["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#eaf1ff"))
		# récompense
		draw_circle(Vector2(x + 330, y + 20), 8, Color("#ffd166"))
		draw_circle(Vector2(x + 330, y + 20), 4, Color("#c98a1f"))
		_text_right(font_black, str(int(p["reward"])), Vector2(x + 374, y + 26), 18, Color("#ffd166"))
		# barre de temps
		_round_rect(Rect2(x + 64, y + 53, 250, 5), 3, Color(1, 1, 1, 0.1))
		var bar_col := Color("#7cf29c") if ratio > 0.5 else Color("#ffd166") if ratio > 0.28 else Color("#ff5b6b")
		if p["state"] == "in":
			_round_rect(Rect2(x + 64, y + 53, maxf(4.0, 250.0 * ratio), 5), 3, bar_col)
		draw_string(font_bold, Vector2(x + 322, y + 59), "%ds" % int(ceil(float(p["time"]))), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.7, 0.78, 0.94))
		if p["state"] == "out" and p["time"] > 0.0:
			_text_center(font_black, "SERVED !", Vector2(x + 250, y + 40), 18, Color("#7cf29c"))


func _draw_particles() -> void:
	for q in particles:
		var a := clampf((1.0 - float(q["life"]) / float(q["max"])) * 1.8, 0.0, 1.0)
		var c: Color = q["color"]
		var sz: float = q["size"]
		draw_set_transform(q["pos"], float(q["rot"]), Vector2.ONE)
		draw_rect(Rect2(-sz * 0.5, -sz * 0.5, sz, sz), Color(c.r, c.g, c.b, a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_floaties() -> void:
	for f in floaties:
		var k := clampf(float(f["life"]) / float(f["max"]), 0.0, 1.0)
		var a := clampf(minf((1.0 - k) * 3.0, float(f["life"]) * 10.0), 0.0, 1.0)
		var txt: String = f["text"]
		var size := int(f["size"])
		var c: Color = f["color"]
		var w := font_black.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var p: Vector2 = Vector2(f["pos"].x - w * 0.5, f["pos"].y)
		var dark := Color(0.03, 0.04, 0.09, 0.85 * a)
		draw_string(font_black, p + Vector2(-2, -2), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, dark)
		draw_string(font_black, p + Vector2(2, 2), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, dark)
		draw_string(font_black, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(c.r, c.g, c.b, a))


func _draw_toast() -> void:
	if toast_life <= 0.0:
		return
	var a := clampf(minf(toast_life * 3.0, (2.4 - toast_life) * 6.0), 0.0, 1.0)
	var size := 16
	var w := font_bold.get_string_size(toast_text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var rect := Rect2(576.0 - w * 0.5 - 22.0, 572.0, w + 44.0, 36.0)
	_round_rect(rect, 18, Color(0.03, 0.047, 0.125, 0.86 * a), Color(1, 1, 1, 0.18 * a), 1)
	_text_center(font_bold, toast_text, Vector2(576, 596), size, Color(0.93, 0.96, 1.0, a))


func _draw_drag() -> void:
	if sel_kind == "":
		return
	var item := _sel_item()
	if item == "":
		return
	var m := get_viewport().get_mouse_position()
	draw_circle(m, 30.0 + sin(time_sec * 6.0) * 2.0, Color(1, 0.82, 0.4, 0.12))
	draw_arc(m, 0.0, TAU, 36, 30.0, Color("#ffd166"), 2.0)
	_draw_item(item, m, 27)


func _draw_top_hud() -> void:
	# titre
	draw_string(font_black, Vector2(24, 46), "NIGHT TRAIN TYCOON", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
	draw_string(font_bold, Vector2(26, 65), "Express des Âmes", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.56, 0.64, 0.78))
	_text_center(font_bold, "Revenu : +%.1f pièces/s" % _income_per_sec(), Vector2(576, 70), 12, Color(0.7, 0.77, 0.92))
	# gare + région + barre de progression
	var label := "GARE %d · %s" % [station, str(REGIONS[_region_index()]["name"]).to_upper()]
	_text_center(font_black, label, Vector2(576, 32), 15, Color("#ffd166"))
	_round_rect(Rect2(436, 42, 280, 10), 5, Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.16), 1)
	var prog := clampf(1.0 - station_t / STATION_TIME, 0.0, 1.0)
	_round_rect(Rect2(438, 44, maxf(4.0, 276.0 * prog), 6), 3, Color("#6ee7ff"))
