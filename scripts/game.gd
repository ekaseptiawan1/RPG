extends Node2D

const SAVE_PATH := "user://eldoria_save.json"
const WORLD_SIZE := Vector2(1600, 1100)
const PLAYER_SPEED := 220.0
const ENEMY_SPEED := 76.0

var player_pos := Vector2(420, 520)
var player_hp := 100
var max_hp := 100
var player_level := 1
var player_xp := 0
var gold := 0
var potions := 2
var quest_kills := 0
var quest_complete := false
var enemies: Array[Dictionary] = []
var npc_pos := Vector2(650, 500)
var move_touch := Vector2.ZERO
var attack_touch := false
var attack_cooldown := 0.0
var hurt_cooldown := 0.0
var message := "Temukan tetua desa dan bantu bersihkan hutan!"
var message_timer := 5.0
var dialogue_open := false
var game_finished := false
var rng := RandomNumberGenerator.new()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_save_game()

func _ready() -> void:
	rng.randomize()
	_spawn_enemies()
	_load_game()
	queue_redraw()

func _process(delta: float) -> void:
	if game_finished:
		queue_redraw()
		return

	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	hurt_cooldown = maxf(0.0, hurt_cooldown - delta)
	message_timer = maxf(0.0, message_timer - delta)

	if not dialogue_open:
		var direction := Vector2.ZERO
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): direction.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): direction.x += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): direction.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): direction.y += 1.0
		if move_touch.length() > 0.12:
			direction = move_touch
		if direction.length() > 1.0:
			direction = direction.normalized()
		player_pos += direction * PLAYER_SPEED * delta
		player_pos.x = clampf(player_pos.x, 36.0, WORLD_SIZE.x - 36.0)
		player_pos.y = clampf(player_pos.y, 36.0, WORLD_SIZE.y - 36.0)

		if Input.is_key_pressed(KEY_SPACE) or attack_touch:
			_attack()


	_update_enemies(delta)
	queue_redraw()

func _spawn_enemies() -> void:
	enemies.clear()
	var spots := [
		Vector2(900, 400), Vector2(1080, 570), Vector2(1220, 360),
		Vector2(950, 790), Vector2(1320, 760), Vector2(760, 850),
		Vector2(1180, 940), Vector2(1420, 560)
	]
	for spot in spots:
		enemies.append({"pos": spot, "hp": 3, "hit_timer": 0.0, "alive": true})

func _update_enemies(delta: float) -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var enemy: Dictionary = enemies[i]
		if not enemy["alive"]:
			continue
		enemy["hit_timer"] = maxf(0.0, float(enemy["hit_timer"]) - delta)
		var pos: Vector2 = enemy["pos"]
		var distance := pos.distance_to(player_pos)
		if distance < 330.0 and distance > 30.0:
			pos += (player_pos - pos).normalized() * ENEMY_SPEED * delta
		elif distance <= 34.0 and enemy["hit_timer"] <= 0.0 and hurt_cooldown <= 0.0:
			player_hp -= 8
			hurt_cooldown = 0.65
			enemy["hit_timer"] = 1.0
			_set_message("Aduh! Kamu terkena serangan Slime.")
			if player_hp <= 0:
				player_hp = 0
				game_finished = true
				_set_message("Kamu tumbang! Tekan R untuk mencoba lagi.")
		enemy["pos"] = pos
		enemies[i] = enemy

func _attack() -> void:
	if attack_cooldown > 0.0 or dialogue_open:
		return
	attack_cooldown = 0.42
	var hit_any := false
	for i in range(enemies.size() - 1, -1, -1):
		var enemy: Dictionary = enemies[i]
		if enemy["alive"] and player_pos.distance_to(enemy["pos"]) < 92.0:
			enemy["hp"] = int(enemy["hp"]) - 1
			hit_any = true
			if int(enemy["hp"]) <= 0:
				enemy["alive"] = false
				gold += 5
				player_xp += 20
				_save_game()
				quest_kills += 1
				_set_message("Slime dikalahkan! +5 gold, +20 XP.")
				_check_level()
				if quest_kills >= 5 and not quest_complete:
					quest_complete = true
					_set_message("Quest selesai! Kembali bicara dengan Tetua.")
			else:
				_set_message("Serangan mengenai Slime!")
			enemies[i] = enemy
			break
	if not hit_any:
		_set_message("Tidak ada musuh dalam jangkauan.")

func _check_level() -> void:
	var needed := player_level * 100
	if player_xp >= needed:
		player_xp -= needed
		player_level += 1
		max_hp += 20
		player_hp = max_hp
		_set_message("LEVEL UP! Kamu sekarang level %d." % player_level)

func _interact() -> void:
	if player_pos.distance_to(npc_pos) > 115.0:
		_set_message("Dekati Tetua Desa untuk berbicara.")
		return
	dialogue_open = true
	if quest_complete:
		dialogue_text = "Hebat, pahlawan! Hutan kini lebih aman. Terimalah 50 gold sebagai hadiah.\n\nKetuk LANJUT untuk menutup."
		if not reward_claimed:
			gold += 50
			reward_claimed = true
	else:
		dialogue_text = "Salam, petualang! Slime mengganggu hutan di sebelah timur.\nKalahkan 5 Slime lalu kembali kepadaku.\n\nKetuk LANJUT untuk menutup."
	_set_message("")

var dialogue_text := ""
var reward_claimed := false

func _close_dialogue() -> void:
	dialogue_open = false
	_set_message("Jelajahi hutan dan kalahkan Slime!")

func _set_message(text: String) -> void:
	message = text
	message_timer = 3.2

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R and game_finished:
			_restart()
		if event.keycode == KEY_E and not dialogue_open and not game_finished:
			_interact()
		if event.keycode == KEY_F5:
			_save_game()
		if event.keycode == KEY_ESCAPE and dialogue_open:
			_close_dialogue()
	if event is InputEventScreenTouch:
		if event.pressed:
			var p: Vector2 = event.position
			if dialogue_open:
				if Rect2(340, 330, 280, 70).has_point(p):
					_close_dialogue()
			elif game_finished:
				if Rect2(340, 330, 280, 70).has_point(p):
					_restart()
			elif p.x > 745 and p.y > 330:
				attack_touch = true
			elif p.x > 745 and p.y < 190:
				_interact()
			elif p.x < 270 and p.y > 280:
				move_touch = (p - Vector2(130, 420)).normalized()
		else:
			attack_touch = false
			move_touch = Vector2.ZERO
	if event is InputEventScreenDrag:
		var p: Vector2 = event.position
		if p.x < 290 and p.y > 260:
			move_touch = (p - Vector2(130, 420)).normalized()

func _restart() -> void:
	player_pos = Vector2(420, 520)
	player_hp = max_hp
	player_level = 1
	player_xp = 0
	gold = 0
	potions = 2
	quest_kills = 0
	quest_complete = false
	reward_claimed = false
	game_finished = false
	dialogue_open = false
	_spawn_enemies()
	_set_message("Petualangan baru dimulai!")

func _save_game() -> void:
	var data := {
		"player_pos": [player_pos.x, player_pos.y],
		"player_hp": player_hp, "max_hp": max_hp,
		"player_level": player_level, "player_xp": player_xp,
		"gold": gold, "potions": potions,
		"quest_kills": quest_kills, "quest_complete": quest_complete,
		"reward_claimed": reward_claimed
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		_set_message("Progress berhasil disimpan!")

func _load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	var saved_pos = data.get("player_pos", [420.0, 520.0])
	if saved_pos is Array and saved_pos.size() == 2:
		player_pos = Vector2(float(saved_pos[0]), float(saved_pos[1]))
	player_hp = int(data.get("player_hp", 100))
	max_hp = int(data.get("max_hp", 100))
	player_level = int(data.get("player_level", 1))
	player_xp = int(data.get("player_xp", 0))
	gold = int(data.get("gold", 0))
	potions = int(data.get("potions", 2))
	quest_kills = int(data.get("quest_kills", 0))
	quest_complete = bool(data.get("quest_complete", false))
	reward_claimed = bool(data.get("reward_claimed", false))

func _draw() -> void:
	var screen := get_viewport_rect().size
	var camera := player_pos - screen * 0.5
	_draw_world(camera, screen)
	_draw_character(player_pos - camera, Color(0.28, 0.72, 0.95), "KAMU")
	_draw_character(npc_pos - camera, Color(0.95, 0.78, 0.32), "TETUA")
	for enemy in enemies:
		if enemy["alive"]:
			_draw_enemy(enemy, camera)
	_draw_hud(screen)
	_draw_touch_controls(screen)
	if dialogue_open:
		_draw_dialogue(screen)
	if game_finished:
		_draw_game_over(screen)

func _draw_world(camera: Vector2, screen: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, screen), Color(0.12, 0.25, 0.17))
	var tile := 64
	var start_x := int(maxf(0.0, camera.x) / tile) * tile
	var start_y := int(maxf(0.0, camera.y) / tile) * tile
	for x in range(start_x, mini(int(camera.x + screen.x + tile), int(WORLD_SIZE.x)), tile):
		for y in range(start_y, mini(int(camera.y + screen.y + tile), int(WORLD_SIZE.y)), tile):
			var shade := 0.015 if ((x / tile + y / tile) % 2 == 0) else 0.0
			draw_rect(Rect2(Vector2(x, y) - camera, Vector2(tile - 2, tile - 2)), Color(0.19 + shade, 0.34 + shade, 0.21 + shade))
	# Stone path leading from the village to the forest.
	for i in range(13):
		var path_pos := Vector2(450 + i * 42, 520 + sin(float(i) * 0.4) * 22) - camera
		draw_rect(Rect2(path_pos, Vector2(36, 28)), Color(0.43, 0.39, 0.29))
	# Trees are decorative landmarks around the map.
	for tree in [Vector2(250,250), Vector2(340,330), Vector2(520,250), Vector2(730,280), Vector2(850,220), Vector2(1030,260), Vector2(1450,300), Vector2(300,780), Vector2(520,900), Vector2(850,980), Vector2(1450,900), Vector2(1500,700)]:
		var p := tree - camera
		draw_circle(p + Vector2(0, 13), 22, Color(0.10, 0.16, 0.10))
		draw_circle(p, 25, Color(0.12, 0.39, 0.20))
		draw_circle(p + Vector2(-7, -8), 12, Color(0.20, 0.50, 0.25))
	draw_rect(Rect2(-camera, WORLD_SIZE), Color(0,0,0,0), false, 5.0)

func _draw_character(pos: Vector2, tint: Color, label: String) -> void:
	draw_circle(pos + Vector2(0, 14), 15, Color(0, 0, 0, 0.25))
	draw_circle(pos, 13, tint.darkened(0.25))
	draw_circle(pos + Vector2(0, -4), 10, tint)
	draw_circle(pos + Vector2(-4, -6), 2, Color(0.08, 0.08, 0.1))
	draw_circle(pos + Vector2(4, -6), 2, Color(0.08, 0.08, 0.1))
	draw_string(ThemeDB.fallback_font, pos + Vector2(-28, -25), label, HORIZONTAL_ALIGNMENT_CENTER, 56, 10, Color.WHITE)

func _draw_enemy(enemy: Dictionary, camera: Vector2) -> void:
	var p: Vector2 = enemy["pos"] - camera
	draw_circle(p + Vector2(0, 9), 14, Color(0,0,0,0.25))
	draw_circle(p, 13, Color(0.35, 0.78, 0.35))
	draw_circle(p + Vector2(-5,-3), 2, Color(0.08,0.12,0.08))
	draw_circle(p + Vector2(5,-3), 2, Color(0.08,0.12,0.08))
	draw_rect(Rect2(p + Vector2(-14,-23), Vector2(28,4)), Color(0.18,0.08,0.08))
	draw_rect(Rect2(p + Vector2(-14,-23), Vector2(28.0 * float(enemy["hp"]) / 3.0,4)), Color(0.9,0.25,0.2))

func _draw_hud(screen: Vector2) -> void:
	draw_rect(Rect2(14, 14, 300, 94), Color(0.035,0.055,0.065,0.88), true, 12)
	draw_string(ThemeDB.fallback_font, Vector2(28, 39), "DAWN OF ELDORIA", HORIZONTAL_ALIGNMENT_LEFT, 260, 17, Color(0.95,0.82,0.48))
	draw_string(ThemeDB.fallback_font, Vector2(28, 62), "LV %d   HP %d/%d" % [player_level, player_hp, max_hp], HORIZONTAL_ALIGNMENT_LEFT, 260, 14, Color.WHITE)
	draw_rect(Rect2(28, 72, 180, 9), Color(0.22,0.12,0.12))
	draw_rect(Rect2(28, 72, 180.0 * float(player_hp) / float(max_hp), 9), Color(0.85,0.22,0.22))
	draw_string(ThemeDB.fallback_font, Vector2(28, 98), "XP %d/%d    GOLD %d" % [player_xp, player_level * 100, gold], HORIZONTAL_ALIGNMENT_LEFT, 270, 12, Color(0.95,0.85,0.55))
	draw_rect(Rect2(screen.x - 260, 14, 246, 70), Color(0.035,0.055,0.065,0.88), true, 10)
	draw_string(ThemeDB.fallback_font, Vector2(screen.x - 246, 39), "MISI: BERSIHKAN HUTAN", HORIZONTAL_ALIGNMENT_LEFT, 220, 13, Color(0.95,0.82,0.48))
	draw_string(ThemeDB.fallback_font, Vector2(screen.x - 246, 62), "Slime: %d/5" % mini(quest_kills, 5), HORIZONTAL_ALIGNMENT_LEFT, 220, 14, Color.WHITE)
	if message_timer > 0.0 and message != "":
		draw_rect(Rect2(screen.x * 0.5 - 260, 112, 520, 36), Color(0.02,0.04,0.05,0.82), true, 8)
		draw_string(ThemeDB.fallback_font, Vector2(screen.x * 0.5 - 244, 136), message, HORIZONTAL_ALIGNMENT_LEFT, 488, 13, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(18, screen.y - 16), "WASD/ARROW: GERAK   SPACE: SERANG   E: BICARA   AUTO-SAVE", HORIZONTAL_ALIGNMENT_LEFT, 700, 11, Color(1,1,1,0.7))

func _draw_touch_controls(screen: Vector2) -> void:
	draw_circle(Vector2(130, 420), 58, Color(0.03,0.05,0.06,0.35))
	draw_circle(Vector2(130, 420) + move_touch * 27.0, 23, Color(0.78,0.86,0.9,0.48))
	draw_circle(Vector2(screen.x - 105, screen.y - 105), 48, Color(0.75,0.18,0.15,0.65))
	draw_string(ThemeDB.fallback_font, Vector2(screen.x - 140, screen.y - 98), "SERANG", HORIZONTAL_ALIGNMENT_CENTER, 70, 13, Color.WHITE)
	draw_circle(Vector2(screen.x - 95, 105), 30, Color(0.85,0.68,0.25,0.65))
	draw_string(ThemeDB.fallback_font, Vector2(screen.x - 127, 110), "BICARA", HORIZONTAL_ALIGNMENT_CENTER, 64, 10, Color.WHITE)

func _draw_dialogue(screen: Vector2) -> void:
	draw_rect(Rect2(0, 0, screen.x, screen.y), Color(0,0,0,0.48))
	draw_rect(Rect2(170, 170, 620, 220), Color(0.055,0.075,0.09,0.98), true, 16)
	draw_string(ThemeDB.fallback_font, Vector2(200, 210), "TETUA DESA", HORIZONTAL_ALIGNMENT_LEFT, 540, 22, Color(0.95,0.82,0.48))
	var lines := dialogue_text.split("\n")
	for i in range(lines.size()):
		draw_string(ThemeDB.fallback_font, Vector2(200, 252 + i * 25), lines[i], HORIZONTAL_ALIGNMENT_LEFT, 550, 15, Color.WHITE)
	draw_rect(Rect2(340, 330, 280, 54), Color(0.55,0.36,0.13), true, 10)
	draw_string(ThemeDB.fallback_font, Vector2(340, 364), "LANJUT", HORIZONTAL_ALIGNMENT_CENTER, 280, 18, Color.WHITE)

func _draw_game_over(screen: Vector2) -> void:
	draw_rect(Rect2(0,0,screen.x,screen.y), Color(0,0,0,0.65))
	draw_string(ThemeDB.fallback_font, Vector2(0, 235), "PETUALANGAN BERAKHIR", HORIZONTAL_ALIGNMENT_CENTER, screen.x, 30, Color(0.95,0.45,0.35))
	draw_string(ThemeDB.fallback_font, Vector2(0, 275), "Tekan R atau tombol di bawah untuk mencoba lagi", HORIZONTAL_ALIGNMENT_CENTER, screen.x, 16, Color.WHITE)
	draw_rect(Rect2(340, 330, 280, 70), Color(0.45,0.25,0.12), true, 12)
	draw_string(ThemeDB.fallback_font, Vector2(340, 374), "ULANGI", HORIZONTAL_ALIGNMENT_CENTER, 280, 22, Color.WHITE)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F5:
		_save_game()
