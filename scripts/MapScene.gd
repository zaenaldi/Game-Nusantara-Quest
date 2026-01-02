extends Control

# Dialog sequence untuk NPC
var npc_dialogs = [
	"Selamat datang, Penjelajah aku senang kamu sudah sampai di sini.",
	"Sebelum memulai petualangan, izinkan aku menjelaskan sedikit...",
	"Kamu akan menjelajahi Nusantara, dimulai dari pulau Sumatera.",
	"Setiap pulau memiliki tantangan dan pengetahuan yang unik.",
	"Selesaikan kuis disetiap pulau untuk mendapatkan kunci ke pulau berikutnya.",
	"Sekarang pilih pulau Sumatera untuk memulai petualanganmu!"
]

var completion_dialog = [
	"Selamat! Kamu telah menyalakan cahaya pengetahuan di seluruh Nusantara.",
	"Cintailah Negeri ini, karena disinilah akar dan jati dirimu."
]

var current_dialog = 0
var is_dialog_active = true
var is_completion_dialog = false
var is_all_completed = false
var has_shown_completion_dialog = false

# Node references dengan @onready
@onready var dialog_container = $NPCContainer/DialogContainer
@onready var dialog_text = $NPCContainer/DialogContainer/DialogText
@onready var continue_button = $NPCContainer/DialogContainer/ContinueButton
@onready var interactive_areas = $InteractiveAreas
@onready var island_overlay = $IslandsOverlay
@onready var status_container = $UILayer/StatusContainer
@onready var npc_sprite = $NPCContainer/NPCSprite
@onready var npc_container = $NPCContainer

# VARIABLE UNTUK MAIN NODE
var main_node = null

# 🆕 VARIABLE BARU: Status scene
var is_scene_loaded_properly = false
var is_in_standalone_mode = false

func _ready():
	print("🗺️ MapScene Loaded")
	print("📍 Scene Name:", name)
	print("📍 Parent:", get_parent().name if get_parent() else "No parent")
	
	# 🎯 PERBAIKAN: Cek scene path dengan lebih aman
	var current_scene = get_tree().current_scene
	if current_scene:
		print("📍 Scene File Path:", current_scene.scene_file_path)
	else:
		print("📍 No current scene detected")
	
	# Debug struktur tree
	print_complete_scene_tree()
	
	call_deferred("initialize_scene")

func print_complete_scene_tree():
	print("🌳 COMPLETE SCENE TREE STRUCTURE ===")
	print_scene_tree_recursive(get_tree().root, 0)
	print("======================================")

func print_scene_tree_recursive(node: Node, depth: int):
	var indent = "  ".repeat(depth)
	var node_info = indent + "📁 " + node.name + " (" + node.get_class() + ")"
	
	if node == self:
		node_info += " 👈 CURRENT SCENE"
	
	print(node_info)
	
	for child in node.get_children():
		print_scene_tree_recursive(child, depth + 1)

func find_main_node_advanced():
	print("🔍 Advanced Main node search...")
	
	# Method 1: Dari root langsung (paling umum)
	main_node = get_node_or_null("/root/Main")
	if main_node:
		print("✅ Main node found at /root/Main")
		return true
	
	# Method 2: Dari parent node dengan nama SceneContainer
	print("🔍 Checking parent structure...")
	var current_parent = get_parent()
	while current_parent:
		if current_parent.name == "Main" or current_parent.name.begins_with("Main"):
			main_node = current_parent
			print("✅ Main node found in parent:", current_parent.name)
			return true
		current_parent = current_parent.get_parent()
	
	# Method 3: Cek tree root children
	print("🔍 Checking tree root children...")
	for child in get_tree().root.get_children():
		if child.name == "Main" or (child.has_method("show_map") and child.has_method("get_player_data")):
			main_node = child
			print("✅ Main node found in root children:", child.name)
			return true
		elif child.name.begins_with("Main"):
			main_node = child
			print("✅ Main-like node found:", child.name)
			return true
	
	# Method 4: Cari node dengan SceneContainer
	print("🔍 Looking for SceneContainer pattern...")
	var scene_container = get_node_or_null("/root/Main/SceneContainer")
	if scene_container and scene_container.get_parent().name == "Main":
		main_node = scene_container.get_parent()
		print("✅ Main node found via SceneContainer")
		return true
	
	print("❌ Main node not found with advanced search")
	return false

func initialize_scene():
	print("\n🔧 Initializing scene...")
	
	# Cari Main node
	if not find_main_node_advanced():
		print("⚠️ WARNING: Running in standalone mode - Main node not found")
		is_in_standalone_mode = true
		show_standalone_mode_message()
	else:
		print("✅ Main node successfully connected")
		is_in_standalone_mode = false
	
	setup_required_nodes()
	setup_interactions()
	setup_status_display()
	
	# 🌟 PERBAIKAN: Panggil fungsi untuk memposisikan NPC ke kanan bawah
	reposition_npc_to_bottom_right()
	
	# Cek status completion
	check_completion_status()
	
	await get_tree().create_timer(0.1).timeout
	update_islands_status()
	
	print_scene_structure()
	
	# 🎯 Tandai scene sudah selesai loading
	is_scene_loaded_properly = true

func reposition_npc_to_bottom_right():
	print("🔄 Memposisikan NPC ke kanan bawah...")
	
	if not npc_sprite:
		print("❌ NPC sprite tidak ditemukan")
		return
	
	# Jika menggunakan TextureRect di dalam Container
	if npc_sprite is TextureRect:
		var screen_size = get_viewport_rect().size
		
		# 🌟 POSISI KANAN BAWAH untuk sprite
		npc_sprite.anchor_left = 0.7
		npc_sprite.anchor_top = 0.7
		npc_sprite.anchor_right = 0.95
		npc_sprite.anchor_bottom = 0.95
		npc_sprite.expand_mode = TextureRect.EXPAND_FIT_WIDTH
		npc_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		
		print("✅ NPC sprite diposisikan ke kanan bawah")
	
	# 🌟 Atur juga NPC container jika ada
	if npc_container:
		# Atur NPC container lebih kecil dan di kanan bawah
		npc_container.anchor_left = 0.6
		npc_container.anchor_top = 0.65
		npc_container.anchor_right = 1.0
		npc_container.anchor_bottom = 1.0
		npc_container.offset_left = 10
		npc_container.offset_top = 10
		npc_container.offset_right = -10
		npc_container.offset_bottom = -10
		
		print("✅ NPC container diposisikan ke kanan bawah")

func check_completion_status():
	print("\n🎯 Checking completion status...")
	
	if is_in_standalone_mode:
		print("⚠️ Skipping completion check - standalone mode")
		start_npc_dialog()
		return
	
	# Cek semua pulau sudah selesai
	is_all_completed = check_all_islands_completed()
	print("🎯 All islands completed:", is_all_completed)
	
	# Tentukan dialog yang akan ditampilkan
	var should_show_dialog = true
	
	if main_node and main_node.has_method("get_is_first_visit"):
		should_show_dialog = main_node.get_is_first_visit()
		print("💡 First visit check:", should_show_dialog)
	else:
		print("⚠️ Can't check first visit, assuming not first visit")
		should_show_dialog = false
	
	# 🎯 LOGIKA UTAMA: Tampilkan completion dialog jika semua selesai
	if is_all_completed and not has_shown_completion_dialog:
		print("🎉 SEMUA PULAU TELAH SELESAI! Menampilkan dialog penyelesaian...")
		start_completion_dialog()
		has_shown_completion_dialog = true
	elif should_show_dialog:
		start_npc_dialog()
		print("💬 Starting NPC dialog - first visit")
	else:
		if dialog_container:
			dialog_container.visible = false
		is_dialog_active = false
		print("💬 Skipping NPC dialog - not first visit")

func check_all_islands_completed():
	if not main_node:
		print("❌ Main node not found, cannot check completion")
		return false
	
	var completed_islands = []
	var player_data = null
	
	# Coba beberapa metode untuk mendapatkan data
	if main_node.has_method("get_player_data"):
		player_data = main_node.get_player_data()
		if player_data:
			completed_islands = player_data.get("completed_islands", [])
			print("📊 Data dari get_player_data():")
			print("   Completed islands:", completed_islands)
		else:
			print("❌ Player data is null from get_player_data()")
			return false
	elif main_node.has_method("get_game_data"):
		var game_data = main_node.get_game_data()
		if game_data:
			completed_islands = game_data.get("completed_islands", [])
			print("📊 Data dari get_game_data():")
			print("   Completed islands:", completed_islands)
		else:
			print("❌ Game data is null from get_game_data()")
			return false
	else:
		print("❌ Main node doesn't have required data methods")
		return false
	
	# Daftar semua pulau yang harusnya ada
	var all_islands = ["sumatra", "jawa", "kalimantan", "sulawesi", "papua"]
	
	# Cek apakah semua pulau ada di completed_islands
	var all_completed = true
	for island in all_islands:
		if island not in completed_islands:
			print("❌ Pulau", island, "belum selesai")
			all_completed = false
	
	if all_completed:
		print("✅ SEMUA PULAU TELAH SELESAI!")
		for island in all_islands:
			print("   ", island.capitalize(), ":", island in completed_islands)
	else:
		print("⚠️ Not all islands completed yet")
	
	return all_completed

func setup_required_nodes():
	print("\n🔧 Setting up required nodes...")
	
	# Cek dan setup background
	if not has_node("Background"):
		create_background()
	
	# Cek dan setup interactive areas
	if not has_node("InteractiveAreas"):
		create_interactive_areas()
	
	# Cek dan setup NPC container
	if not has_node("NPCContainer"):
		create_npc_container()
	
	# Cek dan setup UI layer
	if not has_node("UILayer"):
		create_ui_layer()
	
	# Setup NPC sprite jika ada
	if npc_sprite:
		setup_npc_sprite()
	
	print("✅ All required nodes setup complete")

func create_background():
	print("🎨 Creating background...")
	var bg = TextureRect.new()
	bg.name = "Background"
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	bg.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	
	var bg_texture = load("res://assets/images/backgrounds/map_background.png")
	if bg_texture:
		bg.texture = bg_texture
		print("✅ Background texture loaded")
	else:
		bg.texture = null
		bg.color = Color("#1a2a6c")
		print("✅ Background color set (texture not found)")
	
	add_child(bg)
	move_child(bg, 0)

func create_interactive_areas():
	print("🗺️ Creating interactive areas...")
	var areas = Node2D.new()
	areas.name = "InteractiveAreas"
	add_child(areas)
	interactive_areas = areas

func setup_npc_sprite():
	print("👤 Setting up NPC sprite...")
	if npc_sprite:
		# Load NPC texture
		var npc_texture = load("res://assets/images/characters/npc_guide.png")
		if npc_texture:
			npc_sprite.texture = npc_texture
			print("✅ NPC texture loaded")
		else:
			print("⚠️ NPC texture not found")
		
		# 🌟 PERBAIKAN: Posisikan NPC ke kanan bawah dari awal
		npc_sprite.anchor_left = 0.7
		npc_sprite.anchor_top = 0.7
		npc_sprite.anchor_right = 0.95
		npc_sprite.anchor_bottom = 0.95
		npc_sprite.expand_mode = TextureRect.EXPAND_FIT_WIDTH
		npc_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		
		print("✅ NPC sprite setup complete (posisi: kanan bawah)")

func create_npc_container():
	print("💬 Creating NPC container...")
	var new_npc_container = Panel.new()
	new_npc_container.name = "NPCContainer"
	
	# 🌟 PERBAIKAN: NPC Container di kanan bawah
	new_npc_container.anchor_left = 0.6
	new_npc_container.anchor_top = 0.65
	new_npc_container.anchor_right = 1.0
	new_npc_container.anchor_bottom = 1.0
	new_npc_container.offset_left = 10
	new_npc_container.offset_top = 10
	new_npc_container.offset_right = -10
	new_npc_container.offset_bottom = -10
	
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.1, 0.1, 0.2, 0.9)
	panel_style.border_color = Color.GOLD
	panel_style.border_width_left = 3
	panel_style.border_width_top = 3
	panel_style.border_width_right = 3
	panel_style.border_width_bottom = 3
	panel_style.corner_radius_top_left = 15
	panel_style.corner_radius_top_right = 15
	panel_style.corner_radius_bottom_right = 15
	panel_style.corner_radius_bottom_left = 15
	new_npc_container.add_theme_stylebox_override("panel", panel_style)
	
	add_child(new_npc_container)
	npc_container = new_npc_container
	
	# Create NPC sprite
	var new_npc_sprite = TextureRect.new()
	new_npc_sprite.name = "NPCSprite"
	
	# 🌟 PERBAIKAN: Anchor NPC sprite di kanan bawah
	new_npc_sprite.anchor_left = 0.7
	new_npc_sprite.anchor_top = 0.7
	new_npc_sprite.anchor_right = 0.95
	new_npc_sprite.anchor_bottom = 0.95
	new_npc_sprite.expand_mode = TextureRect.EXPAND_FIT_WIDTH
	new_npc_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	new_npc_container.add_child(new_npc_sprite)
	npc_sprite = new_npc_sprite
	
	var new_dialog_container = Panel.new()
	new_dialog_container.name = "DialogContainer"
	
	# 🌟 PERBAIKAN: Dialog container di sebelah kiri NPC
	new_dialog_container.anchor_left = 0.02
	new_dialog_container.anchor_top = 0.05
	new_dialog_container.anchor_right = 0.65
	new_dialog_container.anchor_bottom = 0.95
	new_npc_container.add_child(new_dialog_container)
	
	var dialog_bg_style = StyleBoxFlat.new()
	dialog_bg_style.bg_color = Color(0.15, 0.15, 0.25, 0.8)
	dialog_bg_style.corner_radius_top_left = 10
	dialog_bg_style.corner_radius_top_right = 10
	dialog_bg_style.corner_radius_bottom_right = 10
	dialog_bg_style.corner_radius_bottom_left = 10
	new_dialog_container.add_theme_stylebox_override("panel", dialog_bg_style)
	
	var new_dialog_text = Label.new()
	new_dialog_text.name = "DialogText"
	new_dialog_text.anchor_right = 1.0
	new_dialog_text.anchor_bottom = 0.7
	new_dialog_text.offset_left = 20
	new_dialog_text.offset_top = 20
	new_dialog_text.offset_right = -20
	new_dialog_text.offset_bottom = -60
	new_dialog_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	new_dialog_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	new_dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	new_dialog_text.text = "Selamat datang, Penjelajah aku senang kamu sudah sampai di sini."
	new_dialog_text.add_theme_font_size_override("font_size", 18)
	new_dialog_text.add_theme_color_override("font_color", Color.WHITE)
	new_dialog_container.add_child(new_dialog_text)
	
	var new_continue_button = Button.new()
	new_continue_button.name = "ContinueButton"
	new_continue_button.anchor_left = 0.5
	new_continue_button.anchor_top = 0.8
	new_continue_button.anchor_right = 0.5
	new_continue_button.anchor_bottom = 0.95
	new_continue_button.offset_left = -60
	new_continue_button.offset_top = -35
	new_continue_button.offset_right = 60
	new_continue_button.offset_bottom = 35
	new_continue_button.text = "Lanjutkan"
	
	var button_style = StyleBoxFlat.new()
	button_style.bg_color = Color(0.2, 0.6, 0.2)
	button_style.border_color = Color.WHITE
	button_style.border_width_left = 2
	button_style.border_width_top = 2
	button_style.border_width_right = 2
	button_style.border_width_bottom = 2
	button_style.corner_radius_top_left = 8
	button_style.corner_radius_top_right = 8
	button_style.corner_radius_bottom_right = 8
	button_style.corner_radius_bottom_left = 8
	new_continue_button.add_theme_stylebox_override("normal", button_style)
	new_continue_button.add_theme_font_size_override("font_size", 16)
	
	var hover_style = button_style.duplicate()
	hover_style.bg_color = Color(0.3, 0.7, 0.3)
	new_continue_button.add_theme_stylebox_override("hover", hover_style)
	
	new_dialog_container.add_child(new_continue_button)
	
	dialog_container = new_dialog_container
	dialog_text = new_dialog_text
	continue_button = new_continue_button
	
	print("✅ Created NPC Container (posisi: kanan bawah)")

func create_ui_layer():
	print("📊 Creating UI layer...")
	var ui_layer = CanvasLayer.new()
	ui_layer.name = "UILayer"
	ui_layer.layer = 1
	add_child(ui_layer)

func setup_interactions():
	print("\n🎮 Setting up interactions...")
	
	if continue_button:
		if continue_button.pressed.is_connected(_on_continue_pressed):
			continue_button.pressed.disconnect(_on_continue_pressed)
		continue_button.pressed.connect(_on_continue_pressed)
		print("✅ Continue button connected")
	else:
		print("❌ Continue button not found")
	
	setup_island_buttons()
	
	print("✅ All interactions setup complete")

func setup_island_buttons():
	print("📍 Setting up island buttons...")
	
	if not interactive_areas:
		print("❌ InteractiveAreas not found")
		return
	
	var screen_size = get_viewport_rect().size
	var island_data = {
		"Sumatra": Vector2(screen_size.x * 0.3, screen_size.y * 0.6),
		"Jawa": Vector2(screen_size.x * 0.5, screen_size.y * 0.7),
		"Kalimantan": Vector2(screen_size.x * 0.4, screen_size.y * 0.5),
		"Sulawesi": Vector2(screen_size.x * 0.7, screen_size.y * 0.6),
		"Papua": Vector2(screen_size.x * 0.8, screen_size.y * 0.4)
	}
	
	for island_name in island_data.keys():
		var button = interactive_areas.get_node_or_null(island_name)
		
		if not button:
			button = TextureButton.new()
			button.name = island_name
			button.position = island_data[island_name]
			button.custom_minimum_size = Vector2(80, 80)
			button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
			button.focus_mode = Control.FOCUS_NONE
			
			var texture_path = "res://assets/images/ui/island_" + island_name.to_lower() + ".png"
			var texture = load(texture_path)
			if texture:
				button.texture_normal = texture
				print("✅ Loaded texture for interactive button:", island_name)
			else:
				print("⚠️ Cannot load texture:", texture_path)
				button.custom_minimum_size = Vector2(80, 80)
				if island_name == "Sumatra":
					button.modulate = Color(0.5, 0.8, 0.5)
				else:
					button.modulate = Color(0.8, 0.5, 0.5)
			
			interactive_areas.add_child(button)
			print("✅ Created interactive island button:", island_name)
		
		# Disconnect previous connections
		if button.pressed.is_connected(_on_island_pressed.bind(island_name.to_lower())):
			button.pressed.disconnect(_on_island_pressed.bind(island_name.to_lower()))
		if button.mouse_entered.is_connected(_on_island_hover.bind(island_name, true)):
			button.mouse_entered.disconnect(_on_island_hover.bind(island_name, true))
		if button.mouse_exited.is_connected(_on_island_hover.bind(island_name, false)):
			button.mouse_exited.disconnect(_on_island_hover.bind(island_name, false))
		
		# Connect new signals
		button.pressed.connect(_on_island_pressed.bind(island_name.to_lower()))
		button.mouse_entered.connect(_on_island_hover.bind(island_name, true))
		button.mouse_exited.connect(_on_island_hover.bind(island_name, false))
	
	print("✅ Island buttons setup complete")

func setup_status_display():
	print("\n📊 Setting up status display...")
	
	if not status_container:
		create_status_container()
	
	update_status_display()

func create_status_container():
	print("🎯 Creating status container...")
	
	if not has_node("UILayer"):
		create_ui_layer()
	
	status_container = Panel.new()
	status_container.name = "StatusContainer"
	status_container.anchor_left = 0.7
	status_container.anchor_top = 0.02
	status_container.anchor_right = 0.98
	status_container.anchor_bottom = 0.25
	
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.1, 0.1, 0.2, 0.9)
	panel_style.border_color = Color.GOLD
	panel_style.border_width_left = 2
	panel_style.border_width_top = 2
	panel_style.border_width_right = 2
	panel_style.border_width_bottom = 2
	panel_style.corner_radius_top_left = 10
	panel_style.corner_radius_top_right = 10
	panel_style.corner_radius_bottom_right = 10
	panel_style.corner_radius_bottom_left = 10
	status_container.add_theme_stylebox_override("panel", panel_style)
	
	$UILayer.add_child(status_container)
	
	var vbox = VBoxContainer.new()
	vbox.name = "VBoxContainer"
	vbox.anchor_right = 1.0
	vbox.anchor_bottom = 1.0
	vbox.offset_left = 10
	vbox.offset_top = 10
	vbox.offset_right = -10
	vbox.offset_bottom = -10
	vbox.add_theme_constant_override("separation", 5)
	status_container.add_child(vbox)
	
	var title = Label.new()
	title.name = "Title"
	title.text = "STATUS PENJELAJAH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color.GOLD)
	title.add_theme_font_size_override("font_size", 16)
	vbox.add_child(title)
	
	var separator = HSeparator.new()
	vbox.add_child(separator)
	
	var rank_label = Label.new()
	rank_label.name = "RankLabel"
	rank_label.text = "🏆 Peringkat: Pemula"
	rank_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(rank_label)
	
	var stars_label = Label.new()
	stars_label.name = "StarsLabel"
	stars_label.text = "⭐ Bintang: 0/25"
	stars_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(stars_label)
	
	var points_label = Label.new()
	points_label.name = "PointsLabel"
	points_label.text = "📚 Poin: 0"
	points_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(points_label)
	
	var energy_label = Label.new()
	energy_label.name = "EnergyLabel"
	energy_label.text = "⚡ Energi: 100/100"
	energy_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(energy_label)
	
	var progress_label = Label.new()
	progress_label.name = "ProgressLabel"
	progress_label.text = "🔓 Progress: 0/5 Pulau"
	progress_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(progress_label)
	
	print("✅ Status container created")

func start_npc_dialog():
	print("💬 Starting NPC dialog...")
	is_dialog_active = true
	is_completion_dialog = false
	if dialog_container:
		dialog_container.visible = true
	current_dialog = 0
	show_dialog(current_dialog)

func start_completion_dialog():
	print("🎉 Starting completion dialog...")
	is_dialog_active = true
	is_completion_dialog = true
	if dialog_container:
		dialog_container.visible = true
	current_dialog = 0
	show_completion_dialog(current_dialog)
	
	is_all_completed = true

func show_dialog(dialog_index):
	if dialog_index < npc_dialogs.size() and dialog_text:
		dialog_text.text = npc_dialogs[dialog_index]
		current_dialog = dialog_index
		print("💬 Dialog", dialog_index + 1, ":", dialog_text.text)
		
		if dialog_index == npc_dialogs.size() - 1:
			continue_button.text = "Mulai Petualangan!"
		else:
			continue_button.text = "Lanjutkan"
	else:
		end_npc_dialog()

func show_completion_dialog(dialog_index):
	if dialog_index < completion_dialog.size() and dialog_text:
		dialog_text.text = completion_dialog[dialog_index]
		current_dialog = dialog_index
		print("🎉 Completion dialog", dialog_index + 1, ":", dialog_text.text)
		
		if dialog_index == completion_dialog.size() - 1:
			continue_button.text = "Kembali ke Menu Utama"
		else:
			continue_button.text = "Lanjutkan"
	else:
		end_completion_dialog()

func _on_continue_pressed():
	print("➡️ Continue button pressed")
	print("   Current dialog:", current_dialog)
	print("   Is completion dialog:", is_completion_dialog)
	
	if is_completion_dialog:
		if current_dialog == completion_dialog.size() - 1:
			return_to_opening_scene()
		else:
			show_completion_dialog(current_dialog + 1)
	else:
		show_dialog(current_dialog + 1)

func return_to_opening_scene():
	print("🏠 Returning to OpeningScene")
	
	# Simpan game jika Main ada
	if main_node and main_node.has_method("save_game"):
		main_node.save_game()
		print("💾 Game saved before exiting")
	
	# 🎯 PERBAIKAN: Coba beberapa metode untuk kembali
	if main_node and main_node.has_method("show_opening_scene"):
		print("✅ Using Main.show_opening_scene()")
		main_node.show_opening_scene()
	else:
		# Fallback langsung dengan pengecekan
		print("❌ Main.show_opening_scene() not available, loading directly")
		var scene_path = "res://scenes/OpeningScene.tscn"
		if ResourceLoader.exists(scene_path):
			get_tree().change_scene_to_file(scene_path)
		else:
			print("❌ Scene not found:", scene_path)

func show_locked_message(island_name):
	if dialog_container and dialog_text:
		dialog_container.visible = true
		is_dialog_active = true
		dialog_text.text = "Pulau " + island_name.capitalize() + " masih terkunci!\nSelesaikan pulau sebelumnya terlebih dahulu."
		
		await get_tree().create_timer(3.0).timeout
		dialog_container.visible = false
		is_dialog_active = false

func update_islands_status():
	print("\n🔄 Updating islands status...")
	
	if is_in_standalone_mode:
		print("⚠️ Skipping islands status update - standalone mode")
		return
	
	if not main_node:
		print("❌ Main node not found - cannot update islands status")
		return
	
	print("🔍 Main node found, checking player data...")
	
	var unlocked_islands = ["sumatra"]
	var completed_islands = []
	
	if main_node.has_method("get_player_data"):
		var player_data = main_node.get_player_data()
		if player_data:
			unlocked_islands = player_data.get("unlocked_islands", ["sumatra"])
			completed_islands = player_data.get("completed_islands", [])
			print("✅ Player data loaded via get_player_data():")
			print("   Unlocked islands:", unlocked_islands)
			print("   Completed islands:", completed_islands)
		else:
			print("❌ Player data is null from get_player_data(), using defaults")
	elif main_node.has_method("get_game_data"):
		var game_data = main_node.get_game_data()
		if game_data:
			unlocked_islands = game_data.get("unlocked_islands", ["sumatra"])
			completed_islands = game_data.get("completed_islands", [])
			print("✅ Game data loaded via get_game_data():")
			print("   Unlocked islands:", unlocked_islands)
			print("   Completed islands:", completed_islands)
	else:
		print("❌ Main node doesn't have required methods")
		return
	
	if not interactive_areas:
		print("❌ InteractiveAreas not found")
		return
	
	var island_order = ["sumatra", "jawa", "kalimantan", "sulawesi", "papua"]
	
	if "sumatra" not in unlocked_islands:
		print("⚠️ Sumatra not in unlocked_islands, adding it automatically")
		unlocked_islands.append("sumatra")
	
	print("🎯 Final islands status:")
	print("   Unlocked:", unlocked_islands)
	print("   Completed:", completed_islands)
	
	update_island_overlay_indicators(unlocked_islands, completed_islands)
	
	for i in range(island_order.size()):
		var island_name = island_order[i]
		var button_node = interactive_areas.get_node_or_null(island_name.capitalize())
		
		if not button_node:
			print("❌ Interactive button not found for:", island_name)
			continue
		
		if island_name in unlocked_islands:
			button_node.disabled = false
			
			if island_name in completed_islands:
				button_node.modulate = Color(1, 0.84, 0, 0.9)  # Emas untuk selesai
				print("⭐", island_name, ": COMPLETED")
			else:
				button_node.modulate = Color(1, 1, 1, 0.9)  # Normal untuk unlocked
				print("✅", island_name, ": UNLOCKED (not completed)")
		else:
			button_node.disabled = true
			button_node.modulate = Color(0.3, 0.3, 0.3, 0.4)  # Gelap untuk locked
			print("🔒", island_name, ": LOCKED")
	
	update_status_display()

func update_island_overlay_indicators(unlocked_islands: Array, completed_islands: Array):
	print("📍 Updating IslandOverlay TextureButton indicators...")
	
	if not island_overlay:
		print("❌ IslandOverlay not found, cannot update indicators")
		return
	
	var island_names = ["Sumatra", "Jawa", "Kalimantan", "Sulawesi", "Papua"]
	
	for island_display_name in island_names:
		var indicator_name = island_display_name
		var island_name_lower = island_display_name.to_lower()
		
		var indicator = island_overlay.get_node_or_null(indicator_name)
		
		if not indicator:
			print("⚠️ TextureButton indicator not found for:", indicator_name)
			continue
		
		if not indicator is TextureButton:
			print("⚠️ Node", indicator_name, "is not a TextureButton, it's a", indicator.get_class())
			continue
		
		print("✅ Found TextureButton indicator for:", island_display_name)
		
		if island_name_lower in completed_islands:
			update_indicator_texture(indicator, "completed")
			print("📍", island_display_name, "indicator: COMPLETED")
		elif island_name_lower in unlocked_islands:
			update_indicator_texture(indicator, "unlocked")
			print("📍", island_display_name, "indicator: UNLOCKED")
		else:
			update_indicator_texture(indicator, "locked")
			print("📍", island_display_name, "indicator: LOCKED")
	
	print("✅ IslandOverlay indicators updated")

func update_indicator_texture(indicator: TextureButton, status: String):
	print("🎨 Updating TextureButton indicator for status:", status)
	
	var texture_path = ""
	match status:
		"locked":
			texture_path = "res://assets/images/ui/indicator_locked.png"
			indicator.modulate = Color(1, 0.3, 0.3, 1.0)
		"unlocked":
			texture_path = "res://assets/images/ui/indicator_unlocked.png"
			indicator.modulate = Color(0.3, 1, 0.3, 1.0)
		"completed":
			texture_path = "res://assets/images/ui/indicator_unlocked.png"
			indicator.modulate = Color(1, 0.84, 0, 1.0)
	
	var texture = load(texture_path)
	if texture:
		indicator.texture_normal = texture
		indicator.visible = true
		print("✅ Applied", status, "texture to TextureButton indicator")
	else:
		print("❌ Cannot load indicator texture:", texture_path)
		indicator.texture_normal = null
		indicator.visible = true

func update_status_display():
	if not status_container:
		print("❌ Status container not found")
		return
	
	if is_in_standalone_mode or not main_node:
		print("❌ Main node not found - using default status")
		show_default_status()
		return
	
	print("🔍 Updating status display with real data...")
	
	var rank = "Pemula"
	var total_stars = 0
	var knowledge_points = 0
	var energy = 100
	var completed_islands = []
	var unlocked_islands = ["sumatra"]
	
	if main_node.has_method("get_player_data"):
		var player_data = main_node.get_player_data()
		if player_data:
			total_stars = player_data.get("total_stars", 0)
			knowledge_points = player_data.get("knowledge_points", 0)
			energy = player_data.get("energy", 100)
			completed_islands = player_data.get("completed_islands", [])
			unlocked_islands = player_data.get("unlocked_islands", ["sumatra"])
			
			var completed_count = completed_islands.size()
			
			if completed_count >= 4:
				rank = "Ahli Budaya"
			elif completed_count >= 2:
				rank = "Penjelajah"
			else:
				rank = "Pemula"
			
			print("✅ Using real player data from get_player_data()")
		else:
			print("❌ Player data is null, using defaults")
	else:
		print("❌ get_player_data method not found, trying direct access")
		if main_node.has_method("get_game_data"):
			var game_data = main_node.get_game_data()
			if game_data:
				total_stars = game_data.get("total_stars", 0)
				knowledge_points = game_data.get("knowledge_points", 0)
				energy = game_data.get("energy", 100)
				completed_islands = game_data.get("completed_islands", [])
				unlocked_islands = game_data.get("unlocked_islands", ["sumatra"])
				
				var completed_count = completed_islands.size()
				if completed_count >= 4:
					rank = "Ahli Budaya"
				elif completed_count >= 2:
					rank = "Penjelajah"
				else:
					rank = "Pemula"
				
				print("✅ Using game data from get_game_data()")
	
	print("📊 Final display data:")
	print("   Rank:", rank)
	print("   Total Stars:", total_stars)
	print("   Knowledge Points:", knowledge_points)
	print("   Energy:", energy)
	print("   Completed Islands:", completed_islands)
	print("   Unlocked Islands:", unlocked_islands)
	
	if has_node("UILayer/StatusContainer/VBoxContainer/RankLabel"):
		$UILayer/StatusContainer/VBoxContainer/RankLabel.text = "🏆 Peringkat: " + str(rank)
	
	if has_node("UILayer/StatusContainer/VBoxContainer/StarsLabel"):
		$UILayer/StatusContainer/VBoxContainer/StarsLabel.text = "⭐ Bintang: " + str(total_stars) + "/25"
	
	if has_node("UILayer/StatusContainer/VBoxContainer/PointsLabel"):
		$UILayer/StatusContainer/VBoxContainer/PointsLabel.text = "📚 Poin: " + str(knowledge_points)
	
	if has_node("UILayer/StatusContainer/VBoxContainer/EnergyLabel"):
		$UILayer/StatusContainer/VBoxContainer/EnergyLabel.text = "⚡ Energi: " + str(energy) + "/100"
	
	if has_node("UILayer/StatusContainer/VBoxContainer/ProgressLabel"):
		var progress_count = completed_islands.size()
		$UILayer/StatusContainer/VBoxContainer/ProgressLabel.text = "🔓 Progress: " + str(progress_count) + "/5 Pulau"
	
	print("✅ Status display updated")

func show_default_status():
	if has_node("UILayer/StatusContainer/VBoxContainer/RankLabel"):
		$UILayer/StatusContainer/VBoxContainer/RankLabel.text = "🏆 Peringkat: Pemula"
	if has_node("UILayer/StatusContainer/VBoxContainer/StarsLabel"):
		$UILayer/StatusContainer/VBoxContainer/StarsLabel.text = "⭐ Bintang: 0/25"
	if has_node("UILayer/StatusContainer/VBoxContainer/PointsLabel"):
		$UILayer/StatusContainer/VBoxContainer/PointsLabel.text = "📚 Poin: 0"
	if has_node("UILayer/StatusContainer/VBoxContainer/EnergyLabel"):
		$UILayer/StatusContainer/VBoxContainer/EnergyLabel.text = "⚡ Energi: 100/100"
	if has_node("UILayer/StatusContainer/VBoxContainer/ProgressLabel"):
		$UILayer/StatusContainer/VBoxContainer/ProgressLabel.text = "🔓 Progress: 0/5 Pulau"

func show_standalone_mode_message():
	if dialog_container and dialog_text:
		dialog_container.visible = true
		is_dialog_active = true
		dialog_text.text = "⚠️ STANDALONE MODE\n\nMapScene sedang dijalankan secara terpisah.\nKamu bisa menjelajahi pulau yang tersedia.\n\nTekan ESC untuk kembali ke Opening Scene."
		continue_button.text = "OK"
		continue_button.visible = true
		print("🔧 Running in standalone mode")

func _on_island_pressed(island_name):
	print("\n🏝️ Island pressed:", island_name)
	
	# Debug info
	print("🔍 Current state:")
	print("   Is all completed:", is_all_completed)
	print("   Has shown completion dialog:", has_shown_completion_dialog)
	print("   Main node exists:", main_node != null)
	print("   Standalone mode:", is_in_standalone_mode)
	
	# 🎯 PERBAIKAN: Jika semua pulau sudah selesai
	if is_all_completed:
		print("🎯 Semua pulau sudah selesai! Memberi pilihan khusus...")
		show_completion_message_after_all_completed()
		return
	
	if not is_dialog_active:
		# 🎯 PERBAIKAN KRITIS: Jika dalam standalone mode
		if is_in_standalone_mode:
			print("🔧 Standalone mode - loading island directly")
			load_island_directly(island_name)
			return
		
		if not main_node:
			print("❌ Main node not found - attempting to find it...")
			find_main_node_advanced()
			
			if not main_node:
				print("❌❌ MAIN NODE STILL NOT FOUND!")
				show_standalone_mode_message()
				load_island_directly(island_name)
				return
		
		print("✅ Main node found, checking island status...")
		
		var unlocked_islands = ["sumatra"]
		if main_node.has_method("get_player_data"):
			var player_data = main_node.get_player_data()
			if player_data:
				unlocked_islands = player_data.get("unlocked_islands", ["sumatra"])
		
		if island_name == "sumatra":
			if "sumatra" not in unlocked_islands:
				print("⚠️ Sumatra not in unlocked_islands, but allowing access anyway")
				unlocked_islands.append("sumatra")
		
		print("🔍 Checking if", island_name, "is unlocked:", island_name in unlocked_islands)
		
		if island_name in unlocked_islands:
			print("🚀 Starting island:", island_name)
			
			# Animasi tekan tombol
			var button_node = interactive_areas.get_node_or_null(island_name.capitalize())
			if button_node:
				var tween = create_tween()
				tween.tween_property(button_node, "scale", Vector2(0.9, 0.9), 0.1)
				tween.tween_property(button_node, "scale", Vector2(1.0, 1.0), 0.1)
			
			if main_node and main_node.has_method("start_island"):
				print("✅ Calling main_node.start_island()...")
				main_node.start_island(island_name)
			else:
				print("❌ Main.start_island() method not found!")
				show_standalone_mode_message()
				load_island_directly(island_name)
		else:
			print("🔒 Island locked:", island_name)
			show_locked_message(island_name)

func show_completion_message_after_all_completed():
	if dialog_container and dialog_text:
		dialog_container.visible = true
		is_dialog_active = true
		is_completion_dialog = true
		dialog_text.text = "🎉 SELAMAT! 🎉\n\nKamu telah menyelesaikan semua pulau di Nusantara!\n\nPetualanganmu sebagai penjelajah budaya telah selesai.\n\nIngin memulai petualangan baru atau kembali ke menu?"
		continue_button.text = "Kembali ke Menu Utama"
		continue_button.visible = true
		
		print("✅ Showing completion message after all islands completed")

func load_island_directly(island_name: String):
	print("🔄 Loading island directly:", island_name)
	
	var scene_path = ""
	
	match island_name:
		"sumatra":
			scene_path = "res://scenes/Pulau_Sumatra.tscn"
		"jawa":
			scene_path = "res://scenes/Pulau_Jawa.tscn"
		"kalimantan":
			scene_path = "res://scenes/Pulau_Kalimantan.tscn"
		"sulawesi":
			scene_path = "res://scenes/Pulau_Sulawesi.tscn"
		"papua":
			scene_path = "res://scenes/Pulau_Papua.tscn"
		_:
			scene_path = "res://scenes/Pulau_Sumatra.tscn"
	
	if scene_path != "" and ResourceLoader.exists(scene_path):
		print("✅ Loading scene:", scene_path)
		get_tree().change_scene_to_file(scene_path)
	else:
		print("❌ Scene not found:", scene_path)
		show_standalone_mode_message()

func _start_island_level(island_name):
	print("🎯 Loading island:", island_name)
	if main_node and main_node.has_method("start_island"):
		main_node.start_island(island_name)
	else:
		print("❌ Main.start_island() method not found!")
		show_standalone_mode_message()
		load_island_directly(island_name)

func end_npc_dialog():
	print("💬 NPC dialog ended")
	is_dialog_active = false
	if dialog_container:
		dialog_container.visible = false
	
	if main_node and main_node.has_method("mark_first_visit_complete"):
		main_node.mark_first_visit_complete()

func end_completion_dialog():
	print("🎉 Completion dialog ended")
	is_dialog_active = false
	is_completion_dialog = false
	if dialog_container:
		dialog_container.visible = false
	
	print("✨ Selamat! Petualangan di Nusantara telah selesai!")

func _on_island_hover(island_name: String, is_hovered: bool):
	if not is_dialog_active:
		var button_node = interactive_areas.get_node_or_null(island_name)
		if not button_node:
			return
			
		var island_name_lower = island_name.to_lower()
		
		# 🎯 PERBAIKAN: Skip hover logic jika standalone mode
		if is_in_standalone_mode:
			if is_hovered:
				button_node.modulate = Color(1, 1, 1, 1.0)
			else:
				button_node.modulate = Color(1, 1, 1, 0.9)
			return
		
		if not main_node:
			return
		
		var unlocked_islands = []
		var completed_islands = []
		
		if main_node.has_method("get_player_data"):
			var player_data = main_node.get_player_data()
			if player_data:
				unlocked_islands = player_data.get("unlocked_islands", [])
				completed_islands = player_data.get("completed_islands", [])
		
		if island_name_lower in unlocked_islands:
			if is_hovered:
				# Animasi hover
				var tween = create_tween()
				tween.tween_property(button_node, "scale", Vector2(1.1, 1.1), 0.2)
				
				if island_name_lower in completed_islands:
					button_node.modulate = Color(1, 0.95, 0.5, 1.0)
				else:
					button_node.modulate = Color(1, 1, 1, 1.0)
				print("🐭 Hover on:", island_name)
			else:
				# Animasi kembali ke normal
				var tween = create_tween()
				tween.tween_property(button_node, "scale", Vector2(1.0, 1.0), 0.2)
				
				if island_name_lower in completed_islands:
					button_node.modulate = Color(1, 0.84, 0, 0.9)
				else:
					button_node.modulate = Color(1, 1, 1, 0.9)

func _input(event):
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			if is_dialog_active:
				_on_continue_pressed()
		elif event.keycode == KEY_ESCAPE:
			print("🔙 ESC pressed - returning to OpeningScene")
			handle_escape_press()

func handle_escape_press():
	# 🎯 PERBAIKAN: Tangani ESC dengan lebih baik
	if is_in_standalone_mode:
		print("🔙 ESC in standalone mode - going to OpeningScene")
		get_tree().change_scene_to_file("res://scenes/OpeningScene.tscn")
	elif main_node and main_node.has_method("show_opening_scene"):
		print("🔙 ESC - Using Main.show_opening_scene()")
		main_node.show_opening_scene()
	else:
		print("🔙 ESC - Loading OpeningScene directly")
		get_tree().change_scene_to_file("res://scenes/OpeningScene.tscn")

func print_scene_structure():
	print("\n=== MAP SCENE STRUCTURE ===")
	print_scene_tree_recursive_detail(self, 0)
	print("=============================\n")

func print_scene_tree_recursive_detail(node: Node, depth: int):
	var indent = "  ".repeat(depth)
	var node_info = indent + "📁 " + node.name + " (" + node.get_class() + ")"
	
	if node == self:
		node_info += " 👈 CURRENT MAPSCENE"
	
	# Tambah info spesifik berdasarkan tipe node
	if node is Control:
		node_info += " 📏 Size: " + str(node.size)
		node_info += " 📍 Pos: " + str(node.position)
	elif node is TextureRect:
		node_info += " 🖼️ Texture: " + ("Yes" if node.texture else "No")
	elif node is Button or node is TextureButton:
		node_info += " 🔘 Text: " + node.text if node.has_method("get_text") else ""
		node_info += " 📍 Visible: " + str(node.visible)
	
	print(node_info)
	
	for child in node.get_children():
		print_scene_tree_recursive_detail(child, depth + 1)

func refresh_map_data():
	print("\n🔄 Refreshing map data...")
	
	# Cari ulang Main node
	var found_main = find_main_node_advanced()
	
	if not found_main:
		print("❌ Main node not found, switching to standalone mode")
		is_in_standalone_mode = true
		show_standalone_mode_message()
		return
	
	is_in_standalone_mode = false
	
	# Cek ulang status completion
	var was_all_completed = is_all_completed
	is_all_completed = check_all_islands_completed()
	
	print("📊 Completion status update:")
	print("   Was all completed:", was_all_completed)
	print("   Is all completed:", is_all_completed)
	print("   Has shown dialog:", has_shown_completion_dialog)
	
	# 🎯 PERBAIKAN PENTING: Jika semua selesai dan belum pernah tampilkan dialog
	if is_all_completed and not was_all_completed and not has_shown_completion_dialog:
		print("🎯 STATUS BARU: Semua pulau baru saja selesai!")
		start_completion_dialog()
		has_shown_completion_dialog = true
	
	update_islands_status()
	update_status_display()

func _exit_tree():
	print("\n🗺️ MapScene exiting...")
	print("📊 Scene state:")
	print("   Main node exists:", main_node != null)
	print("   Standalone mode:", is_in_standalone_mode)
	print("   Scene loaded properly:", is_scene_loaded_properly)

func _enter_tree():
	print("\n🗺️ MapScene entering tree...")
	
	# 🎯 PERBAIKAN KRITIS: Cek path scene dengan aman
	var current_scene = get_tree().current_scene
	if current_scene:
		print("📍 Scene path:", current_scene.scene_file_path)
	else:
		print("📍 No current scene - likely loaded directly")
	
	# 🎯 PERBAIKAN: Tunggu sebentar sebelum refresh data
	# Ini memberikan waktu untuk scene tree stabil
	await get_tree().process_frame
	call_deferred("refresh_map_data")

# 🎯 PERBAIKAN BARU: Fungsi untuk handle jika MapScene dimuat langsung
func _notification(what):
	match what:
		NOTIFICATION_SCENE_INSTANTIATED:
			print("🎬 MapScene instantiated directly (not through Main)")
			is_in_standalone_mode = true
		NOTIFICATION_READY:
			print("✅ MapScene ready notification received")
