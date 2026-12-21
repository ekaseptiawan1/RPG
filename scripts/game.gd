extends Node2D
## Dawn of Eldoria - expanded RPG prototype.
## Godot 4.x, self-contained procedural pixel-art visuals.

const SAVE_PATH := "user://eldoria_save.json"
const WORLD_SIZE := Vector2(1600, 1100)
const PLAYER_SPEED := 205.0
const ENEMY_SPEED := 70.0

var player_pos := Vector2(420, 520)
var player_hp := 120
var max_hp := 120
var player_level := 1
var player_xp := 0
var gold := 35
var potions := 3
var weapon_level := 1
var armor_level := 0
var helm_level := 0
var accessory_level := 0
var max_mana := 100.0
var mana := 100.0
var mana_regen := 8.0
var fireball_level := 1
var heal_level := 1
var skill_points := 0
var fireball_cooldown := 0.0
var heal_cooldown := 0.0
var spell_flash := 0.0
var spell_target_pos := Vector2.ZERO
var equipment := {"weapon":"Pedang Karatan", "armor":"Baju Petualang", "helm":"Tanpa Helm", "accessory":"Tanpa Aksesori"}
var inventory := {"Potion": 3, "Slime Gel": 0, "Forest Herb": 0, "Boss Core": 0}
var enemies: Array[Dictionary] = []
var npc_pos := Vector2(650, 500)
var merchant_pos := Vector2(850, 500)
var zone := "village"
var move_touch := Vector2.ZERO
var attack_touch := false
var move_touch_index := -1
var attack_touch_index := -1
var attack_cooldown := 0.0
var hurt_cooldown := 0.0
var attack_flash := 0.0
var anim_time := 0.0
var attack_anim_timer := 0.0
var player_anim_state := "idle"
var facing := Vector2.DOWN
var message := "Temui Tetua Desa. Tekan E untuk berbicara."
var message_timer := 5.0
var dialogue_open := false
var inventory_open := false
var skill_tree_open := false
var merchant_open := false
var game_finished := false
var boss_defeated := false
var crystal_boss_defeated := false
var inferno_boss_defeated := false
var quest_kills := 0
var quest_complete := false
var reward_claimed := false
var rng := RandomNumberGenerator.new()
var dialogue_text := ""
var boss_spawned := false
var music_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_index := 0
var impact_timer := 0.0
var impact_pos := Vector2.ZERO
var impact_color := Color(1.0,0.82,0.38)


func _setup_audio() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.name = "ProceduralMusic"
	music_player.volume_db = -20.0
	add_child(music_player)
	music_player.stream = _make_music_stream()
	music_player.play()
	for i in range(3):
		var player := AudioStreamPlayer.new()
		player.name = "SFXPlayer%d" % i
		player.volume_db = -8.0
		add_child(player)
		sfx_players.append(player)

func _make_music_stream() -> AudioStreamWAV:
	var rate := 22050
	var count := rate * 8
	var samples := PackedByteArray()
	samples.resize(count * 2)
	var notes := [220.0,261.63,329.63,392.0,329.63,261.63,196.0,246.94]
	for i in range(count):
		var t := float(i)/float(rate)
		var beat := int(t/0.5)%notes.size()
		var local_t := fmod(t,0.5)
		var env := minf(1.0,local_t*12.0)*(0.72+0.28*cos(local_t*PI))
		var note := notes[beat]
		var tone := sin(TAU*note*t)*0.12 + sin(TAU*note*0.5*t)*0.08
		var bass := sin(TAU*[110.0,130.81,98.0,146.83][int(t/2.0)%4]*t)*0.10
		samples.encode_s16(i*2,int(clampf((tone*env+bass)*0.72,-1.0,1.0)*32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = samples
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	return stream

func _make_sfx_stream(frequency: float, duration: float, style: String) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate*duration)
	var samples := PackedByteArray()
	samples.resize(count*2)
	for i in range(count):
		var t := float(i)/float(rate)
		var progress := float(i)/float(maxi(1,count))
		var freq := frequency
		if style == "fireball": freq *= 1.0+progress*1.8
		elif style == "heal": freq *= 1.0-progress*0.35
		var wave := sin(TAU*freq*t)
		if style == "hit": wave = signf(wave)*0.65+wave*0.35
		var envelope := (1.0-progress)*(1.0-progress)
		samples.encode_s16(i*2,int(clampf(wave*envelope*0.42,-1.0,1.0)*32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = samples
	return stream

func _play_sfx(kind: String) -> void:
	if sfx_players.is_empty():
		return
	var frequency := 180.0
	var duration := 0.12
	if kind == "fireball":
		frequency = 260.0
		duration = 0.28
	elif kind == "heal":
		frequency = 620.0
		duration = 0.42
	elif kind == "level":
		frequency = 740.0
		duration = 0.55
	var style := kind if kind in ["hit","fireball","heal"] else "tone"
	var player := sfx_players[sfx_index]
	sfx_index = (sfx_index+1)%sfx_players.size()
	player.stop()
	player.stream = _make_sfx_stream(frequency,duration,style)
	player.play()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_save_game()

func _ready() -> void:
	rng.randomize()
	_setup_audio()
	_spawn_zone_enemies()
	_load_game()

func _process(delta: float) -> void:
	anim_time += delta
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	fireball_cooldown = maxf(0.0, fireball_cooldown - delta)
	heal_cooldown = maxf(0.0, heal_cooldown - delta)
	spell_flash = maxf(0.0, spell_flash - delta)
	impact_timer = maxf(0.0, impact_timer - delta)
	mana = minf(max_mana, mana + mana_regen * delta)
	hurt_cooldown = maxf(0.0, hurt_cooldown - delta)
	attack_flash = maxf(0.0, attack_flash - delta)
	attack_anim_timer = maxf(0.0, attack_anim_timer - delta)
	message_timer = maxf(0.0, message_timer - delta)
	if game_finished:
		queue_redraw()
		return

	if not dialogue_open and not inventory_open and not skill_tree_open and not merchant_open:
		var direction := Vector2.ZERO
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): direction.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): direction.x += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): direction.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): direction.y += 1.0
		if move_touch.length() > 0.12:
			direction = move_touch
		if direction.length() > 1.0:
			direction = direction.normalized()
		if direction.length() > 0.05:
			facing = direction.normalized()
			player_anim_state = "walk"
			player_pos += direction.normalized() * PLAYER_SPEED * delta
			player_pos.x = clampf(player_pos.x, 30.0, WORLD_SIZE.x - 30.0)
			player_pos.y = clampf(player_pos.y, 30.0, WORLD_SIZE.y - 30.0)
		elif attack_anim_timer <= 0.0:
			player_anim_state = "idle"
		if Input.is_key_pressed(KEY_SPACE) or attack_touch:
			_attack()
		_check_zone_gate()
		_update_enemies(delta)
	queue_redraw()

func _spawn_zone_enemies() -> void:
	enemies.clear()
	if zone == "village":
		return
	if zone == "forest":
		var spots := [Vector2(900,400), Vector2(1080,570), Vector2(1220,360), Vector2(950,790), Vector2(1320,760), Vector2(760,850), Vector2(1180,940), Vector2(1420,560)]
		for p in spots:
			enemies.append({"pos":p, "hp":3, "max_hp":3, "alive":true, "kind":"slime", "hit_timer":0.0})
	elif zone == "dungeon":
		var spots := [Vector2(360,330), Vector2(580,720), Vector2(1040,330), Vector2(1250,760)]
		for p in spots:
			enemies.append({"pos":p, "hp":5, "max_hp":5, "alive":true, "kind":"shade", "hit_timer":0.0})
		if not boss_defeated:
			enemies.append({"pos":Vector2(1250,520), "hp":40, "max_hp":40, "alive":true, "kind":"boss", "hit_timer":0.0})
	elif zone == "crystal_dungeon":
		var spots := [Vector2(350,360), Vector2(650,760), Vector2(980,350), Vector2(1180,820), Vector2(1420,500)]
		for p in spots:
			enemies.append({"pos":p, "hp":24, "max_hp":24, "alive":true, "kind":"crystal_wisp", "hit_timer":0.0})
		if not crystal_boss_defeated:
			enemies.append({"pos":Vector2(1280,520), "hp":125, "max_hp":125, "alive":true, "kind":"crystal_boss", "hit_timer":0.0})
	elif zone == "lava_dungeon":
		var spots := [Vector2(350,350), Vector2(620,760), Vector2(950,330), Vector2(1180,790), Vector2(1420,500)]
		for p in spots:
			enemies.append({"pos":p, "hp":38, "max_hp":38, "alive":true, "kind":"ember_hound", "hit_timer":0.0})
		if not inferno_boss_defeated:
			enemies.append({"pos":Vector2(1280,520), "hp":210, "max_hp":210, "alive":true, "kind":"inferno_boss", "hit_timer":0.0})

func _defeat_enemy_reward(target: Dictionary) -> void:
	var kind := str(target.get("kind",""))
	if kind == "boss":
		boss_defeated = true
		inventory["Boss Core"] = int(inventory.get("Boss Core",0)) + 1
		gold += 100
		player_xp += 150
		_set_message("BOSS BAYANGAN TUMBANG! +100 Gold, Boss Core, +150 XP!")
	elif kind == "crystal_boss":
		crystal_boss_defeated = true
		inventory["Crystal Heart"] = int(inventory.get("Crystal Heart",0)) + 1
		gold += 220
		player_xp += 300
		max_mana += 25.0
		mana = max_mana
		_set_message("PENJAGA KRISTAL TUMBANG! +220 Gold, Crystal Heart, +25 Max MP!")
	elif kind == "inferno_boss":
		inferno_boss_defeated = true
		inventory["Inferno Sigil"] = int(inventory.get("Inferno Sigil",0)) + 1
		gold += 400
		player_xp += 500
		max_hp += 30
		player_hp = max_hp
		_set_message("RAJA INFERNO TUMBANG! +400 Gold, Inferno Sigil, +30 Max HP!")
	else:
		gold += 7 if kind == "shade" else (12 if kind == "crystal_wisp" else (16 if kind == "ember_hound" else 5))
		player_xp += 25 if kind == "shade" else (40 if kind == "crystal_wisp" else (55 if kind == "ember_hound" else 20))
		if kind == "slime":
			inventory["Slime Gel"] = int(inventory.get("Slime Gel",0)) + 1
		if kind == "crystal_wisp" and rng.randf() < 0.55:
			inventory["Crystal Shard"] = int(inventory.get("Crystal Shard",0)) + 1
		if kind == "ember_hound" and rng.randf() < 0.55:
			inventory["Ember Scale"] = int(inventory.get("Ember Scale",0)) + 1
		if kind == "shade" and rng.randf() < 0.25:
			inventory["Forest Herb"] = int(inventory.get("Forest Herb",0)) + 1
		quest_kills += 1 if kind == "slime" else 0
		_set_message("Musuh dikalahkan! Loot dan XP didapat.")
	_check_level()
	if quest_kills >= 5:
		quest_complete = true
	_save_game()

func _update_enemies(delta: float) -> void:
	for i in range(enemies.size()):
		var e: Dictionary = enemies[i]
		if not e["alive"]:
			continue
		e["hit_timer"] = maxf(0.0, float(e["hit_timer"]) - delta)
		e["flash"] = maxf(0.0,float(e.get("flash",0.0))-delta)
		var pos: Vector2 = e["pos"]
		var dist := pos.distance_to(player_pos)
		var kind := str(e["kind"])
		var is_boss := kind.ends_with("_boss") or kind == "boss"
		var speed := ENEMY_SPEED
		if is_boss: speed = 42.0
		elif kind == "ember_hound": speed = 105.0
		elif kind == "crystal_wisp": speed = 82.0
		if dist < 390.0 and dist > 34.0:
			pos += (player_pos - pos).normalized() * speed * delta
		elif dist <= 38.0 and e["hit_timer"] <= 0.0 and hurt_cooldown <= 0.0:
			var damage := 9 if not is_boss else (20 if kind == "boss" else (25 if kind == "crystal_boss" else 32))
			if kind == "ember_hound": damage = 15
			var reduced_damage := maxi(1, damage - armor_level * 3 - accessory_level * 2)
			player_hp -= reduced_damage
			hurt_cooldown = 0.75
			e["hit_timer"] = 1.1
			_set_message("Kamu terkena serangan! -%d HP" % reduced_damage)
			if player_hp <= 0:
				player_hp = 0
				game_finished = true
				_save_game()
		e["pos"] = pos
		enemies[i] = e

func _attack() -> void:
	if attack_cooldown > 0.0 or dialogue_open or inventory_open or skill_tree_open or merchant_open:
		return
	attack_cooldown = 0.38
	attack_flash = 0.16
	attack_anim_timer = 0.24
	player_anim_state = "attack"
	var best_index := -1
	var best_dist := 105.0
	for i in range(enemies.size()):
		var e: Dictionary = enemies[i]
		if e["alive"]:
			var d: float = player_pos.distance_to(e["pos"])
			if d < best_dist:
				best_dist = d
				best_index = i
	if best_index < 0:
		_set_message("Tidak ada musuh dalam jangkauan.")
		return
	var target: Dictionary = enemies[best_index]
	var damage := 1 + weapon_level + helm_level
	target["hp"] = int(target["hp"]) - damage
	if int(target["hp"]) <= 0:
		target["alive"] = false
		_defeat_enemy_reward(target)
	else:
		_set_message("Serangan mengenai musuh! -%d HP" % damage)
	target["flash"] = 0.18
	impact_pos = target["pos"]
	impact_timer = 0.22
	impact_color = Color(1.0,0.82,0.38)
	_play_sfx("hit")
	enemies[best_index] = target

func _check_level() -> void:
	while player_xp >= player_level * 100:
		player_xp -= player_level * 100
		player_level += 1
		_play_sfx("level")
		max_hp += 15
		player_hp = max_hp
		max_mana += 10.0
		mana = max_mana
		skill_points += 1
		_set_message("LEVEL UP! Level %d. +1 Poin Skill!" % player_level)

func _cast_fireball() -> void:
	if dialogue_open or inventory_open or skill_tree_open or merchant_open:
		return
	if fireball_cooldown > 0.0:
		_set_message("Fireball belum siap.")
		return
	var cost := 25.0
	if mana < cost:
		_set_message("Mana tidak cukup untuk Fireball.")
		return
	var best_index := -1
	var best_dist := 520.0
	for i in range(enemies.size()):
		var e: Dictionary = enemies[i]
		if e["alive"]:
			var d: float = player_pos.distance_to(e["pos"])
			if d < best_dist:
				best_dist = d
				best_index = i
	if best_index < 0:
		_set_message("Tidak ada target dalam jangkauan sihir.")
		return
	mana -= cost
	fireball_cooldown = 2.5
	var target: Dictionary = enemies[best_index]
	var damage := 8 + fireball_level * 5
	target["hp"] = int(target["hp"]) - damage
	spell_target_pos = target["pos"]
	spell_flash = 0.45
	target["flash"] = 0.24
	impact_pos = target["pos"]
	impact_timer = 0.32
	impact_color = Color(0.30,0.68,1.0)
	_play_sfx("fireball")
	if int(target["hp"]) <= 0:
		target["alive"] = false
		_defeat_enemy_reward(target)
	else:
		_set_message("FIREBALL! -%d HP" % damage)
	enemies[best_index] = target
	_save_game()

func _cast_heal() -> void:
	if dialogue_open or inventory_open or skill_tree_open or merchant_open:
		return
	if heal_cooldown > 0.0:
		_set_message("Heal belum siap.")
		return
	if player_hp >= max_hp:
		_set_message("HP masih penuh.")
		return
	var cost := 30.0
	if mana < cost:
		_set_message("Mana tidak cukup untuk Heal.")
		return
	mana -= cost
	heal_cooldown = 5.0
	var restored := 35 + heal_level * 10
	player_hp = mini(max_hp, player_hp + restored)
	spell_flash = 0.35
	spell_target_pos = player_pos
	_set_message("HEAL! +%d HP." % restored)
	_play_sfx("heal")
	_save_game()

func _upgrade_skill(skill: String) -> void:
	if skill_points <= 0:
		_set_message("Poin skill tidak cukup. Naikkan level karakter.")
		return
	if skill == "fireball":
		if fireball_level >= 5:
			_set_message("Fireball sudah mencapai level maksimum.")
			return
		fireball_level += 1
	else:
		if heal_level >= 5:
			_set_message("Heal sudah mencapai level maksimum.")
			return
		heal_level += 1
	skill_points -= 1
	_set_message("Skill ditingkatkan! Sisa poin: %d" % skill_points)
	_save_game()

func _interact() -> void:
	if zone == "village" and player_pos.distance_to(merchant_pos) < 135.0:
		merchant_open = true
		_set_message("Selamat datang! Beli perlengkapan atau jual hasil buruanmu.")
	elif zone == "village" and player_pos.distance_to(npc_pos) < 130.0:
		dialogue_open = true
		if quest_complete and not reward_claimed:
			dialogue_text = "Luar biasa! Hutan kembali aman. Terima 60 Gold sebagai hadiah.\nMisi berikutnya: jelajahi gerbang dungeon di utara."
			gold += 60
			reward_claimed = true
		elif quest_complete:
			dialogue_text = "Terima kasih, pahlawan. Gerbang dungeon di utara desa kini terbuka. Hati-hati!"
		else:
			dialogue_text = "Slime menyerang hutan timur! Kalahkan 5 Slime lalu kembali kepadaku.\nKamu bisa menemukan Potion dari peti dan monster."
	elif zone == "village":
		_set_message("Dekati Tetua Desa untuk berbicara.")
	else:
		_set_message("Jelajahi area ini. Cari jalan kembali ke desa.")

func _check_zone_gate() -> void:
	if zone == "village" and player_pos.x > 1490.0 and player_pos.y > 430.0 and player_pos.y < 680.0:
		_change_zone("forest", Vector2(90,520))
	elif zone == "forest" and player_pos.x < 55.0:
		_change_zone("village", Vector2(1450,550))
	elif zone == "village" and player_pos.y < 55.0 and player_pos.x > 700.0 and player_pos.x < 1000.0:
		if quest_complete:
			_change_zone("dungeon", Vector2(100,520))
		else:
			_set_message("Gerbang dungeon terkunci. Selesaikan misi Tetua dahulu.")
	elif zone == "dungeon" and player_pos.x > 1490.0 and player_pos.y > 430.0 and player_pos.y < 680.0:
		if boss_defeated:
			_change_zone("crystal_dungeon", Vector2(100,520))
		else:
			_set_message("Segel kristal belum terbuka. Kalahkan Penjaga Bayangan!")
	elif zone == "crystal_dungeon" and player_pos.x > 1490.0 and player_pos.y > 430.0 and player_pos.y < 680.0:
		if crystal_boss_defeated:
			_change_zone("lava_dungeon", Vector2(100,520))
		else:
			_set_message("Gerbang bara terkunci. Kalahkan Penjaga Kristal!")
	elif zone in ["dungeon","crystal_dungeon","lava_dungeon"] and player_pos.y > 1040.0:
		_change_zone("village", Vector2(850,100))
	elif zone == "lava_dungeon" and player_pos.x < 55.0:
		_change_zone("crystal_dungeon", Vector2(1450,550))
	elif zone == "crystal_dungeon" and player_pos.x < 55.0:
		_change_zone("dungeon", Vector2(1450,550))

func _change_zone(next_zone: String, spawn: Vector2) -> void:
	zone = next_zone
	player_pos = spawn
	_spawn_zone_enemies()
	_set_message("Memasuki area: " + zone.to_upper())
	_save_game()

func _close_dialogue() -> void:
	dialogue_open = false
	_set_message("Petualangan menanti!")

func _use_potion() -> void:
	if potions <= 0:
		_set_message("Potion habis!")
		return
	if player_hp >= max_hp:
		_set_message("HP masih penuh.")
		return
	potions -= 1
	inventory["Potion"] = potions
	player_hp = mini(max_hp, player_hp + 55)
	_set_message("Potion digunakan. +55 HP.")
	_save_game()

func _buy_weapon() -> void:
	var cost := weapon_level * 50
	if gold < cost:
		_set_message("Gold tidak cukup. Butuh %d." % cost)
		return
	gold -= cost
	weapon_level += 1
	equipment["weapon"] = "Pedang +" + str(weapon_level)
	_set_message("Senjata ditingkatkan ke level %d!" % weapon_level)
	_save_game()

func _buy_armor() -> void:
	var cost := (armor_level + 1) * 45
	if gold < cost:
		_set_message("Gold tidak cukup. Butuh %d." % cost)
		return
	gold -= cost
	armor_level += 1
	equipment["armor"] = "Armor +" + str(armor_level)
	_set_message("Armor ditingkatkan ke level %d!" % armor_level)
	_save_game()

func _buy_helm() -> void:
	var cost := (helm_level + 1) * 65
	if gold < cost:
		_set_message("Gold tidak cukup. Butuh %d." % cost)
		return
	gold -= cost
	helm_level += 1
	equipment["helm"] = ["Tanpa Helm", "Helm Kulit", "Helm Penjaga", "Mahkota Baja"][mini(helm_level, 3)]
	_set_message("Helm dipasang: %s. Serangan meningkat!" % equipment["helm"])
	_save_game()

func _buy_accessory() -> void:
	var cost := (accessory_level + 1) * 80
	if gold < cost:
		_set_message("Gold tidak cukup. Butuh %d." % cost)
		return
	gold -= cost
	accessory_level += 1
	equipment["accessory"] = ["Tanpa Aksesori", "Liontin Perunggu", "Jimat Hutan", "Kristal Bayangan"][mini(accessory_level, 3)]
	_set_message("Aksesori dipasang: %s. Pertahanan meningkat!" % equipment["accessory"])
	_save_game()

func _merchant_buy_potion() -> void:
	var cost := 25
	if gold < cost:
		_set_message("Gold tidak cukup. Butuh %d." % cost)
		return
	gold -= cost
	potions += 1
	inventory["Potion"] = potions
	_set_message("Potion dibeli seharga 25 Gold.")
	_save_game()

func _merchant_sell_item(item_name: String, price: int) -> void:
	var amount := int(inventory.get(item_name, 0))
	if amount <= 0:
		_set_message("Kamu tidak punya %s untuk dijual." % item_name)
		return
	inventory[item_name] = amount - 1
	gold += price
	_set_message("%s terjual. +%d Gold." % [item_name, price])
	_save_game()

func _set_message(value: String) -> void:
	message = value
	message_timer = 3.5

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E:
				if dialogue_open: _close_dialogue()
				elif merchant_open: merchant_open = false
				elif not inventory_open: _interact()
			KEY_I:
				inventory_open = not inventory_open
			KEY_ESCAPE:
				if dialogue_open: _close_dialogue()
				elif inventory_open: inventory_open = false
				elif merchant_open: merchant_open = false
				elif skill_tree_open: skill_tree_open = false
			KEY_H:
				_use_potion()
			KEY_1:
				_buy_weapon()
			KEY_2:
				_buy_armor()
			KEY_3:
				_buy_helm()
			KEY_4:
				_buy_accessory()
			KEY_K:
				skill_tree_open = not skill_tree_open
			KEY_Q:
				_cast_fireball()
			KEY_F:
				_cast_heal()
			KEY_F5:
				_save_game()
			KEY_R:
				if game_finished: _restart()
	if event is InputEventScreenTouch:
		if event.pressed:
			var p: Vector2 = event.position
			if dialogue_open:
				_close_dialogue()
			elif skill_tree_open:
				if p.x > get_viewport_rect().size.x*0.5+250 and p.y < 100.0: skill_tree_open = false
				elif p.y >= 125.0 and p.y < 205.0: _upgrade_skill("fireball")
				elif p.y >= 205.0 and p.y < 285.0: _upgrade_skill("heal")
			elif merchant_open:
				if p.x > get_viewport_rect().size.x*0.5+260 and p.y < 100.0: merchant_open = false
				elif p.y >= 112.0 and p.y < 158.0: _merchant_buy_potion()
				elif p.y >= 158.0 and p.y < 204.0: _buy_weapon()
				elif p.y >= 204.0 and p.y < 250.0: _buy_armor()
				elif p.y >= 250.0 and p.y < 296.0: _buy_helm()
				elif p.y >= 296.0 and p.y < 342.0: _buy_accessory()
				elif p.y >= 342.0 and p.y < 388.0: _merchant_sell_item("Slime Gel", 4)
				elif p.y >= 388.0 and p.y < 434.0: _merchant_sell_item("Forest Herb", 8)
				elif p.y >= 434.0 and p.y < 480.0: _merchant_sell_item("Boss Core", 75)
			elif inventory_open:
				if p.x > get_viewport_rect().size.x*0.5+250 and p.y < 100.0: inventory_open = false
				elif p.y >= 116.0 and p.y < 164.0: _buy_weapon()
				elif p.y >= 164.0 and p.y < 212.0: _buy_armor()
				elif p.y >= 212.0 and p.y < 260.0: _buy_helm()
				elif p.y >= 260.0 and p.y < 308.0: _buy_accessory()
				elif p.y > get_viewport_rect().size.y-105.0: _use_potion()
			elif game_finished:
				_restart()
			elif p.distance_to(Vector2(get_viewport_rect().size.x-205.0,get_viewport_rect().size.y-80.0)) < 38.0:
				inventory_open = true
			elif p.distance_to(Vector2(get_viewport_rect().size.x-390.0,get_viewport_rect().size.y-100.0)) < 42.0:
				_cast_fireball()
			elif p.distance_to(Vector2(get_viewport_rect().size.x-300.0,get_viewport_rect().size.y-100.0)) < 42.0:
				_cast_heal()
			elif Rect2(330.0,0.0,150.0,85.0).has_point(p):
				skill_tree_open = true
			elif p.distance_to(Vector2(get_viewport_rect().size.x-105.0,get_viewport_rect().size.y-105.0)) < 54.0:
				attack_touch = true
				attack_touch_index = event.index
			elif p.distance_to(Vector2(get_viewport_rect().size.x-95.0,105.0)) < 36.0:
				_interact()
			elif p.x < 270 and p.y > 280:
				move_touch = (p - Vector2(130,420)).normalized()
				move_touch_index = event.index
		else:
			if event.index == attack_touch_index:
				attack_touch = false
				attack_touch_index = -1
			if event.index == move_touch_index:
				move_touch = Vector2.ZERO
				move_touch_index = -1
	if event is InputEventScreenDrag:
		var p: Vector2 = event.position
		if event.index == move_touch_index and p.x < 290 and p.y > 260:
			move_touch = (p - Vector2(130,420)).normalized()

func _restart() -> void:
	player_pos = Vector2(420,520)
	player_hp = max_hp
	game_finished = false
	_set_message("Kamu kembali bangkit!")
	_save_game()

func _save_game() -> void:
	var data := {
		"save_version":2, "game_finished":game_finished,
		"player_pos":[player_pos.x,player_pos.y], "player_hp":player_hp, "max_hp":max_hp,
		"player_level":player_level, "player_xp":player_xp, "gold":gold, "potions":potions,
		"weapon_level":weapon_level, "armor_level":armor_level, "helm_level":helm_level, "accessory_level":accessory_level, "equipment":equipment, "inventory":inventory,
		"max_mana":max_mana, "mana":mana, "fireball_level":fireball_level, "heal_level":heal_level, "skill_points":skill_points,
		"zone":zone, "quest_kills":quest_kills, "quest_complete":quest_complete,
		"reward_claimed":reward_claimed, "boss_defeated":boss_defeated,
		"crystal_boss_defeated":crystal_boss_defeated, "inferno_boss_defeated":inferno_boss_defeated
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		_set_message("Progress tersimpan.")

func _load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH): return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null: return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY: return
	var d: Dictionary = parsed
	var p = d.get("player_pos",[420.0,520.0])
	if p is Array and p.size() == 2: player_pos = Vector2(float(p[0]),float(p[1]))
	player_hp = int(d.get("player_hp",120))
	max_hp = int(d.get("max_hp",120))
	player_level = int(d.get("player_level",1))
	player_xp = int(d.get("player_xp",0))
	gold = int(d.get("gold",35))
	potions = int(d.get("potions",3))
	weapon_level = int(d.get("weapon_level",1))
	armor_level = int(d.get("armor_level",0))
	helm_level = int(d.get("helm_level",0))
	accessory_level = int(d.get("accessory_level",0))
	max_mana = float(d.get("max_mana",100.0 + max(0, player_level-1)*10.0))
	mana = clampf(float(d.get("mana",max_mana)),0.0,max_mana)
	fireball_level = int(d.get("fireball_level",1))
	heal_level = int(d.get("heal_level",1))
	skill_points = int(d.get("skill_points",max(0,player_level-1)))
	equipment = d.get("equipment",equipment)
	inventory = d.get("inventory",inventory)
	zone = str(d.get("zone","village"))
	if zone not in ["village","forest","dungeon","crystal_dungeon","lava_dungeon"]:
		zone = "village"
	player_hp = clampi(player_hp,0,max_hp)
	player_pos.x = clampf(player_pos.x,30.0,WORLD_SIZE.x-30.0)
	player_pos.y = clampf(player_pos.y,30.0,WORLD_SIZE.y-30.0)
	game_finished = bool(d.get("game_finished",false))
	quest_kills = int(d.get("quest_kills",0))
	quest_complete = bool(d.get("quest_complete",false))
	reward_claimed = bool(d.get("reward_claimed",false))
	boss_defeated = bool(d.get("boss_defeated",false))
	crystal_boss_defeated = bool(d.get("crystal_boss_defeated",false))
	inferno_boss_defeated = bool(d.get("inferno_boss_defeated",false))
	_spawn_zone_enemies()

func _draw() -> void:
	var screen := get_viewport_rect().size
	var camera := player_pos - screen * 0.5
	_draw_world(camera,screen)
	if zone == "village":
		_draw_pixel_character(npc_pos-camera,Color(0.95,0.72,0.30),false)
		_draw_merchant_character(merchant_pos-camera)
	for e in enemies:
		if e["alive"]: _draw_enemy(e,camera)
	_draw_pixel_character(player_pos-camera,Color(0.28,0.68,0.96),true)
	_draw_hud(screen)
	_draw_touch_controls(screen)
	if dialogue_open: _draw_dialogue(screen)
	if inventory_open: _draw_inventory(screen)
	if merchant_open: _draw_merchant(screen)
	if skill_tree_open: _draw_skill_tree(screen)
	if game_finished: _draw_game_over(screen)

func _draw_world(camera: Vector2, screen: Vector2) -> void:
	var base := Color(0.20,0.34,0.22)
	if zone == "village": base = Color(0.30,0.36,0.24)
	elif zone == "dungeon": base = Color(0.16,0.15,0.21)
	elif zone == "crystal_dungeon": base = Color(0.10,0.20,0.29)
	elif zone == "lava_dungeon": base = Color(0.30,0.12,0.08)
	draw_rect(Rect2(Vector2.ZERO,screen),base)
	var tile := 48
	var sx := int(maxf(0.0,camera.x)/tile)*tile
	var sy := int(maxf(0.0,camera.y)/tile)*tile
	for x in range(sx,mini(int(camera.x+screen.x+tile),int(WORLD_SIZE.x)),tile):
		for y in range(sy,mini(int(camera.y+screen.y+tile),int(WORLD_SIZE.y)),tile):
			var v := 0.025 if ((x/tile+y/tile)%2==0) else 0.0
			var c := base.lightened(v)
			draw_rect(Rect2(Vector2(x,y)-camera,Vector2(tile-2,tile-2)),c)
	if zone == "village":
		draw_rect(Rect2(Vector2(270,350)-camera,Vector2(260,210)),Color(0.46,0.32,0.20))
		draw_rect(Rect2(Vector2(300,300)-camera,Vector2(200,65)),Color(0.55,0.19,0.16))
		draw_rect(Rect2(Vector2(320,390)-camera,Vector2(55,85)),Color(0.20,0.14,0.12))
		draw_string(ThemeDB.fallback_font,Vector2(320,285)-camera,"PONDOK TETUA",HORIZONTAL_ALIGNMENT_LEFT,200,14,Color.WHITE)
		_draw_gate(Vector2(1510,550)-camera,"HUTAN")
		_draw_gate(Vector2(850,25)-camera,"DUNGEON")
	elif zone == "forest":
		for t in [Vector2(250,250),Vector2(340,330),Vector2(520,250),Vector2(730,280),Vector2(850,220),Vector2(1030,260),Vector2(1450,300),Vector2(300,780),Vector2(520,900),Vector2(850,980),Vector2(1450,900),Vector2(1500,700)]:
			_draw_tree(t-camera)
		draw_rect(Rect2(Vector2(0,490)-camera,Vector2(1600,90)),Color(0.39,0.32,0.22))
		_draw_gate(Vector2(25,550)-camera,"DESA")
	elif zone == "dungeon":
		for x in range(150,1500,180):
			draw_rect(Rect2(Vector2(x,150)-camera,Vector2(35,800)),Color(0.25,0.23,0.31))
		for c in [Vector2(400,400),Vector2(800,300),Vector2(1100,800),Vector2(1350,350)]:
			draw_circle(c-camera,22,Color(0.30,0.65,0.95,0.25))
		draw_string(ThemeDB.fallback_font,Vector2(550,100)-camera,"KUIL BAYANGAN",HORIZONTAL_ALIGNMENT_CENTER,400,24,Color(0.75,0.65,0.95))
	elif zone == "crystal_dungeon":
		for c in [Vector2(280,300),Vector2(520,760),Vector2(780,350),Vector2(1050,780),Vector2(1390,300)]:
			draw_colored_polygon(PackedVector2Array([c+Vector2(0,-52)-camera,c+Vector2(30,0)-camera,c+Vector2(0,52)-camera,c+Vector2(-30,0)-camera]),Color(0.22,0.75,0.95,0.72))
		draw_string(ThemeDB.fallback_font,Vector2(550,100)-camera,"GUA KRISTAL",HORIZONTAL_ALIGNMENT_CENTER,400,24,Color(0.55,0.88,1.0))
		_draw_gate(Vector2(1510,550)-camera,"GUA BARA")
	elif zone == "lava_dungeon":
		for c in [Vector2(300,320),Vector2(620,720),Vector2(900,350),Vector2(1180,760),Vector2(1400,330)]:
			draw_rect(Rect2(c-Vector2(42,15)-camera,Vector2(84,30)),Color(0.95,0.25,0.04,0.7),true,8)
			draw_circle(c-camera,12,Color(1.0,0.68,0.12,0.85))
		draw_string(ThemeDB.fallback_font,Vector2(550,100)-camera,"KAWAH INFERNO",HORIZONTAL_ALIGNMENT_CENTER,400,24,Color(1.0,0.55,0.25))
	draw_rect(Rect2(-camera,WORLD_SIZE),Color(0,0,0,0),false,5.0)

func _draw_tree(p: Vector2) -> void:
	draw_rect(Rect2(p+Vector2(-5,8),Vector2(10,25)),Color(0.31,0.18,0.10))
	draw_rect(Rect2(p+Vector2(-20,-12),Vector2(40,28)),Color(0.08,0.29,0.15))
	draw_rect(Rect2(p+Vector2(-14,-22),Vector2(28,18)),Color(0.15,0.42,0.20))
	draw_rect(Rect2(p+Vector2(-5,-26),Vector2(10,8)),Color(0.22,0.53,0.25))

func _draw_gate(p: Vector2, label: String) -> void:
	draw_rect(Rect2(p+Vector2(-24,-35),Vector2(48,70)),Color(0.42,0.30,0.18))
	draw_rect(Rect2(p+Vector2(-15,-25),Vector2(30,60)),Color(0.12,0.10,0.13))
	draw_string(ThemeDB.fallback_font,p+Vector2(-45,52),label,HORIZONTAL_ALIGNMENT_CENTER,90,12,Color.WHITE)

func _draw_pixel_character(p: Vector2, tint: Color, is_player: bool) -> void:
	# Four-direction procedural animation. Kept lightweight for Android's GL Compatibility renderer.
	var moving := is_player and player_anim_state == "walk"
	var attacking := is_player and player_anim_state == "attack" and attack_anim_timer > 0.0
	var frame := int(anim_time * (10.0 if moving else 5.0)) % 4
	var stride := 0.0
	if moving:
		stride = [-3.0, 0.0, 3.0, 0.0][frame]
	var bob := -2.0 if moving and frame % 2 == 1 else 0.0
	var body := p + Vector2(0, bob)
	draw_rect(Rect2(p+Vector2(-11,13),Vector2(22,5)),Color(0,0,0,0.30))
	# Alternating legs form a compact four-frame walk cycle.
	draw_rect(Rect2(body+Vector2(-8,7+stride),Vector2(6,9)),Color(0.20,0.13,0.10))
	draw_rect(Rect2(body+Vector2(2,7-stride),Vector2(6,9)),Color(0.20,0.13,0.10))
	draw_rect(Rect2(body+Vector2(-9,-5),Vector2(18,15)),tint.darkened(0.18))
	draw_rect(Rect2(body+Vector2(-7,-11),Vector2(14,9)),tint)
	draw_rect(Rect2(body+Vector2(-6,-21),Vector2(12,11)),Color(0.83,0.62,0.43))
	draw_rect(Rect2(body+Vector2(-8,-23),Vector2(16,5)),Color(0.25,0.16,0.12))
	if is_player:
		if armor_level > 0:
			var armor_tint := Color(0.42,0.48,0.58) if armor_level == 1 else Color(0.68,0.55,0.30)
			draw_rect(Rect2(body+Vector2(-10,-6),Vector2(20,13)),armor_tint)
			draw_rect(Rect2(body+Vector2(-12,-4),Vector2(4,10)),armor_tint.lightened(0.15))
			draw_rect(Rect2(body+Vector2(8,-4),Vector2(4,10)),armor_tint.lightened(0.15))
		if helm_level > 0:
			var helm_tint := Color(0.45,0.50,0.58) if helm_level == 1 else Color(0.78,0.68,0.40)
			draw_rect(Rect2(body+Vector2(-8,-24),Vector2(16,8)),helm_tint)
			draw_rect(Rect2(body+Vector2(-10,-19),Vector2(20,3)),helm_tint.darkened(0.15))
		if accessory_level > 0:
			draw_circle(body+Vector2(0,1),3.0,Color(0.30,0.85,0.95) if accessory_level == 1 else Color(0.75,0.45,0.95))
	if not is_player or facing.y >= 0.0:
		draw_rect(Rect2(body+Vector2(-5,-15),Vector2(2,2)),Color(0.08,0.08,0.08))
		draw_rect(Rect2(body+Vector2(3,-15),Vector2(2,2)),Color(0.08,0.08,0.08))
	if is_player:
		# Weapon direction follows the last movement/facing direction.
		var weapon_dir := facing.normalized()
		if attacking:
			weapon_dir = facing.rotated(-0.85 if facing.x >= 0.0 else 0.85).normalized()
			draw_arc(p,34.0,weapon_dir.angle()-0.75,weapon_dir.angle()+0.75,12,Color(1.0,0.84,0.42,0.85),3.0)
		var hand := body + weapon_dir * 11.0 + Vector2(0,-2)
		draw_line(hand,hand+weapon_dir*19.0,Color(0.78,0.82,0.90),4.0)
		draw_line(hand+weapon_dir*15.0,hand+weapon_dir*22.0,Color(0.98,0.79,0.35),2.0)
	else:
		draw_rect(Rect2(body+Vector2(-11,-8),Vector2(22,3)),Color(0.85,0.65,0.24))
	draw_string(ThemeDB.fallback_font,p+Vector2(-35,-29),"KAMU" if is_player else "TETUA",HORIZONTAL_ALIGNMENT_CENTER,70,10,Color.WHITE)

func _draw_merchant_character(p: Vector2) -> void:
	draw_rect(Rect2(p+Vector2(-10,-5),Vector2(20,24)),Color(0.22,0.42,0.38))
	draw_rect(Rect2(p+Vector2(-7,-21),Vector2(14,16)),Color(0.82,0.61,0.42))
	draw_rect(Rect2(p+Vector2(-12,-25),Vector2(24,7)),Color(0.65,0.38,0.16))
	draw_rect(Rect2(p+Vector2(-13,-18),Vector2(26,4)),Color(0.65,0.38,0.16))
	draw_string(ThemeDB.fallback_font,p+Vector2(-38,-32),"PEDAGANG",HORIZONTAL_ALIGNMENT_CENTER,76,10,Color(1.0,0.88,0.55))

func _draw_enemy(e: Dictionary, camera: Vector2) -> void:
	var p: Vector2 = e["pos"]-camera
	var kind := str(e["kind"])
	var is_boss := kind.ends_with("_boss") or kind == "boss"
	if is_boss:
		var boss_color := Color(0.34,0.15,0.43)
		if kind == "crystal_boss": boss_color = Color(0.10,0.65,0.82)
		elif kind == "inferno_boss": boss_color = Color(0.85,0.22,0.06)
		draw_rect(Rect2(p+Vector2(-28,-30),Vector2(56,56)),boss_color)
		draw_rect(Rect2(p+Vector2(-21,-42),Vector2(42,18)),boss_color.lightened(0.25))
		draw_rect(Rect2(p+Vector2(-17,-16),Vector2(9,7)),Color(1.0,0.25,0.35))
		draw_rect(Rect2(p+Vector2(8,-16),Vector2(9,7)),Color(1.0,0.25,0.35))
	else:
		var tint := Color(0.35,0.78,0.35)
		if kind == "shade": tint = Color(0.45,0.43,0.65)
		elif kind == "crystal_wisp": tint = Color(0.20,0.78,0.95)
		elif kind == "ember_hound": tint = Color(0.95,0.30,0.08)
		draw_rect(Rect2(p+Vector2(-15,-12),Vector2(30,25)),tint)
		draw_rect(Rect2(p+Vector2(-9,-19),Vector2(18,9)),tint.lightened(0.18))
		draw_rect(Rect2(p+Vector2(-6,-6),Vector2(3,3)),Color.BLACK)
		draw_rect(Rect2(p+Vector2(4,-6),Vector2(3,3)),Color.BLACK)
	if float(e.get("flash",0.0)) > 0.0:
		draw_circle(p,34.0 if is_boss else 20.0,Color(1.0,0.95,0.72,float(e["flash"])*3.2))
	var w := 58.0 if is_boss else 32.0
	draw_rect(Rect2(p+Vector2(-w/2,-43),Vector2(w,5)),Color(0.12,0.06,0.08))
	draw_rect(Rect2(p+Vector2(-w/2,-43),Vector2(w*float(e["hp"])/float(e["max_hp"]),5)),Color(0.9,0.22,0.20))

func _draw_hud(screen: Vector2) -> void:
	draw_rect(Rect2(12,12,310,145),Color(0.025,0.035,0.055,0.92),true,10)
	draw_string(ThemeDB.fallback_font,Vector2(26,37),"DAWN OF ELDORIA",HORIZONTAL_ALIGNMENT_LEFT,280,17,Color(0.96,0.80,0.43))
	draw_string(ThemeDB.fallback_font,Vector2(26,60),"LV %d   HP %d/%d" % [player_level,player_hp,max_hp],HORIZONTAL_ALIGNMENT_LEFT,280,14,Color.WHITE)
	draw_rect(Rect2(26,70,190,9),Color(0.22,0.10,0.12))
	draw_rect(Rect2(26,70,190.0*float(player_hp)/float(max_hp),9),Color(0.86,0.22,0.20))
	draw_string(ThemeDB.fallback_font,Vector2(26,98),"XP %d/%d   GOLD %d" % [player_xp,player_level*100,gold],HORIZONTAL_ALIGNMENT_LEFT,280,12,Color(0.98,0.84,0.50))
	draw_rect(Rect2(26,109,190,7),Color(0.08,0.12,0.22))
	draw_rect(Rect2(26,109,190.0*mana/max_mana,7),Color(0.20,0.55,0.95))
	draw_string(ThemeDB.fallback_font,Vector2(224,118),"MP %d/%d" % [int(mana),int(max_mana)],HORIZONTAL_ALIGNMENT_LEFT,90,10,Color(0.60,0.78,1.0))
	draw_string(ThemeDB.fallback_font,Vector2(26,140),"AREA: "+zone.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,280,11,Color(0.72,0.82,0.90))
	draw_rect(Rect2(screen.x-250,12,238,86),Color(0.025,0.035,0.055,0.92),true,10)
	draw_string(ThemeDB.fallback_font,Vector2(screen.x-236,37),"MISI HUTAN: %d/5" % mini(quest_kills,5),HORIZONTAL_ALIGNMENT_LEFT,220,13,Color(0.96,0.80,0.43))
	draw_string(ThemeDB.fallback_font,Vector2(screen.x-236,59),"Wpn %d Arm %d Helm %d Aks %d" % [weapon_level,armor_level,helm_level,accessory_level],HORIZONTAL_ALIGNMENT_LEFT,220,12,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(screen.x-236,81),"Potion: %d  (H)" % potions,HORIZONTAL_ALIGNMENT_LEFT,220,12,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(350,35),"SKILL [K]  Poin: %d" % skill_points,HORIZONTAL_ALIGNMENT_LEFT,150,12,Color(0.70,0.82,1.0))
	if message_timer>0 and message!="":
		draw_rect(Rect2(screen.x*0.5-250,112,500,34),Color(0.02,0.03,0.05,0.88),true,8)
		draw_string(ThemeDB.fallback_font,Vector2(screen.x*0.5-235,134),message,HORIZONTAL_ALIGNMENT_LEFT,470,12,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(18,screen.y-15),"WASD: GERAK  SPACE: SERANG  E: INTERAKSI  I: TAS  H: POTION  1/2: UPGRADE",HORIZONTAL_ALIGNMENT_LEFT,850,10,Color(1,1,1,0.72))

func _draw_touch_controls(screen: Vector2) -> void:
	draw_circle(Vector2(130,420),58,Color(0.03,0.05,0.06,0.36))
	draw_circle(Vector2(130,420)+move_touch*27,22,Color(0.8,0.88,0.95,0.48))
	draw_circle(Vector2(screen.x-105,screen.y-105),47,Color(0.75,0.18,0.15,0.68))
	draw_string(ThemeDB.fallback_font,Vector2(screen.x-140,screen.y-98),"SERANG",HORIZONTAL_ALIGNMENT_CENTER,70,13,Color.WHITE)
	draw_circle(Vector2(screen.x-95,105),30,Color(0.85,0.68,0.25,0.68))
	draw_string(ThemeDB.fallback_font,Vector2(screen.x-127,110),"BICARA",HORIZONTAL_ALIGNMENT_CENTER,64,10,Color.WHITE)
	draw_circle(Vector2(screen.x-205,screen.y-80),28,Color(0.25,0.45,0.75,0.68))
	draw_string(ThemeDB.fallback_font,Vector2(screen.x-231,screen.y-75),"TAS",HORIZONTAL_ALIGNMENT_CENTER,52,11,Color.WHITE)
	# Dua tombol sihir di sisi kanan bawah, terpisah dari tombol serang dan tas.
	draw_circle(Vector2(screen.x-390,screen.y-100),34,Color(0.25,0.38,0.82,0.78))
	draw_string(ThemeDB.fallback_font,Vector2(screen.x-426,screen.y-95),"API",HORIZONTAL_ALIGNMENT_CENTER,72,12,Color.WHITE)
	draw_circle(Vector2(screen.x-300,screen.y-100),34,Color(0.22,0.68,0.58,0.78))
	draw_string(ThemeDB.fallback_font,Vector2(screen.x-336,screen.y-95),"HEAL",HORIZONTAL_ALIGNMENT_CENTER,72,12,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(screen.x-445,screen.y-145),"MP %d" % int(mana),HORIZONTAL_ALIGNMENT_CENTER,90,10,Color(0.75,0.85,1.0))
	var camera := player_pos - screen * 0.5
	if spell_flash > 0.0:
		var effect_pos := spell_target_pos - camera
		draw_circle(effect_pos,24.0 * (1.0-spell_flash),Color(0.35,0.65,1.0,spell_flash*1.8))
	if impact_timer > 0.0:
		var radius := 12.0+(1.0-impact_timer/0.32)*30.0
		draw_arc(impact_pos-camera,radius,0.0,TAU,24,Color(impact_color.r,impact_color.g,impact_color.b,impact_timer*3.0),3.0)

func _draw_dialogue(screen: Vector2) -> void:
	draw_rect(Rect2(0,0,screen.x,screen.y),Color(0,0,0,0.55))
	draw_rect(Rect2(140,150,680,240),Color(0.045,0.06,0.09,0.98),true,14)
	draw_string(ThemeDB.fallback_font,Vector2(175,195),"TETUA DESA",HORIZONTAL_ALIGNMENT_LEFT,600,22,Color(0.96,0.80,0.43))
	var lines := dialogue_text.split("\n")
	for i in range(lines.size()):
		draw_string(ThemeDB.fallback_font,Vector2(175,240+i*27),lines[i],HORIZONTAL_ALIGNMENT_LEFT,610,15,Color.WHITE)
	draw_rect(Rect2(360,330,240,48),Color(0.55,0.36,0.13),true,9)
	draw_string(ThemeDB.fallback_font,Vector2(360,361),"LANJUT",HORIZONTAL_ALIGNMENT_CENTER,240,17,Color.WHITE)

func _draw_inventory(screen: Vector2) -> void:
	draw_rect(Rect2(0,0,screen.x,screen.y),Color(0,0,0,0.68))
	var panel := Rect2(screen.x*0.5-300,32,600,screen.y-64)
	draw_rect(panel,Color(0.055,0.07,0.10,0.98),true,14)
	draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+28,68),"PERLENGKAPAN & TAS",HORIZONTAL_ALIGNMENT_LEFT,540,22,Color(0.96,0.80,0.43))
	draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+28,96),"ATK %d   DEF %d   HP %d" % [1+weapon_level+helm_level,armor_level*3+accessory_level*2,max_hp],HORIZONTAL_ALIGNMENT_LEFT,540,14,Color.WHITE)
	var rows := [
		["SENJATA",str(equipment.get("weapon","Pedang Karatan")),weapon_level*50],
		["ARMOR",str(equipment.get("armor","Baju Petualang")),(armor_level+1)*45],
		["HELM",str(equipment.get("helm","Tanpa Helm")),(helm_level+1)*65],
		["AKSESORI",str(equipment.get("accessory","Tanpa Aksesori")),(accessory_level+1)*80]
	]
	for i in range(rows.size()):
		var y := 116.0 + i*48.0
		draw_rect(Rect2(panel.position.x+24,y,552,40),Color(0.13,0.17,0.23),true,7)
		draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+36,y+25),"%s: %s" % [rows[i][0],rows[i][1]],HORIZONTAL_ALIGNMENT_LEFT,335,13,Color.WHITE)
		draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+375,y+25),"BELI %d G" % int(rows[i][2]),HORIZONTAL_ALIGNMENT_LEFT,170,12,Color(0.98,0.82,0.45))
	var item_y := panel.position.y + panel.size.y - 68
	draw_rect(Rect2(panel.position.x+24,item_y,260,42),Color(0.18,0.42,0.28),true,8)
	draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+24,item_y+27),"POTION x%d  (+55 HP)" % potions,HORIZONTAL_ALIGNMENT_CENTER,260,13,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+310,item_y+27),"GOLD: %d  | Ketuk kanan atas untuk tutup" % gold,HORIZONTAL_ALIGNMENT_LEFT,260,12,Color(0.80,0.84,0.90))

func _draw_merchant(screen: Vector2) -> void:
	draw_rect(Rect2(0,0,screen.x,screen.y),Color(0,0,0,0.74))
	var panel := Rect2(screen.x*0.5-325,24,650,screen.y-48)
	draw_rect(panel,Color(0.055,0.075,0.095,0.99),true,14)
	draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+24,58),"TOKO PEDAGANG",HORIZONTAL_ALIGNMENT_LEFT,560,22,Color(0.96,0.80,0.43))
	draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+24,83),"GOLD: %d  | Beli perlengkapan, jual material satu per satu." % gold,HORIZONTAL_ALIGNMENT_LEFT,590,13,Color.WHITE)
	var rows := [
		["BELI Potion (+55 HP)", "25 G  | Stok: %d" % potions],
		["UPGRADE Senjata", "%d G  | Lv %d" % [weapon_level*50,weapon_level]],
		["UPGRADE Armor", "%d G  | Lv %d" % [(armor_level+1)*45,armor_level]],
		["UPGRADE Helm", "%d G  | Lv %d" % [(helm_level+1)*65,helm_level]],
		["UPGRADE Aksesori", "%d G  | Lv %d" % [(accessory_level+1)*80,accessory_level]],
		["JUAL Slime Gel x%d" % int(inventory.get("Slime Gel",0)), "+4 G / buah"],
		["JUAL Forest Herb x%d" % int(inventory.get("Forest Herb",0)), "+8 G / buah"],
		["JUAL Boss Core x%d" % int(inventory.get("Boss Core",0)), "+75 G / buah"]
	]
	for i in range(rows.size()):
		var y := 104.0 + i*46.0
		draw_rect(Rect2(panel.position.x+20,y,610,40),Color(0.13,0.18,0.22),true,7)
		draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+34,y+25),rows[i][0],HORIZONTAL_ALIGNMENT_LEFT,365,13,Color.WHITE)
		draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+420,y+25),rows[i][1],HORIZONTAL_ALIGNMENT_LEFT,195,12,Color(0.98,0.82,0.45))
	draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+24,screen.y-34),"Ketuk baris untuk transaksi. Penjualan mengurangi stok material 1 buah.",HORIZONTAL_ALIGNMENT_LEFT,600,11,Color(0.78,0.84,0.88))

func _draw_skill_tree(screen: Vector2) -> void:
	draw_rect(Rect2(0,0,screen.x,screen.y),Color(0,0,0,0.72))
	var panel := Rect2(screen.x*0.5-280,32,560,screen.y-64)
	draw_rect(panel,Color(0.055,0.07,0.12,0.99),true,14)
	draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+28,72),"POHON SKILL SIHIR",HORIZONTAL_ALIGNMENT_LEFT,500,22,Color(0.72,0.82,1.0))
	draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+28,101),"Poin tersedia: %d  | Maksimum skill: Lv 5" % skill_points,HORIZONTAL_ALIGNMENT_LEFT,500,14,Color.WHITE)
	draw_rect(Rect2(panel.position.x+24,125,512,72),Color(0.14,0.19,0.30),true,8)
	draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+40,153),"FIREBALL  Lv %d/5" % fireball_level,HORIZONTAL_ALIGNMENT_LEFT,290,15,Color(0.85,0.72,1.0))
	draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+40,178),"Damage %d | Biaya 25 MP | Cooldown 2.5 dtk" % (8+fireball_level*5),HORIZONTAL_ALIGNMENT_LEFT,480,12,Color.WHITE)
	draw_rect(Rect2(panel.position.x+24,205,512,72),Color(0.13,0.25,0.24),true,8)
	draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+40,233),"HEAL  Lv %d/5" % heal_level,HORIZONTAL_ALIGNMENT_LEFT,290,15,Color(0.55,0.95,0.78))
	draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+40,258),"Pulih %d HP | Biaya 30 MP | Cooldown 5 dtk" % (35+heal_level*10),HORIZONTAL_ALIGNMENT_LEFT,480,12,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(panel.position.x+40,302),"Ketuk baris skill untuk upgrade (1 poin). Ketuk kanan atas untuk tutup.",HORIZONTAL_ALIGNMENT_LEFT,490,11,Color(0.82,0.86,0.93))

func _draw_game_over(screen: Vector2) -> void:
	draw_rect(Rect2(0,0,screen.x,screen.y),Color(0,0,0,0.72))
	draw_string(ThemeDB.fallback_font,Vector2(0,235),"KAMU TUMBANG",HORIZONTAL_ALIGNMENT_CENTER,screen.x,32,Color(0.95,0.42,0.34))
	draw_string(ThemeDB.fallback_font,Vector2(0,278),"Tekan R atau layar untuk bangkit kembali",HORIZONTAL_ALIGNMENT_CENTER,screen.x,16,Color.WHITE)
