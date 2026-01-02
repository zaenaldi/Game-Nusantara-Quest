extends Node2D

# Path yang BENAR untuk struktur Anda
@onready var audio_player = $AudioStreamPlayer
@onready var play_button = $UI/AudioContainer/PlayButton
@onready var progress_bar = $UI/AudioContainer/ProgressBar
@onready var wave_animation = $UI/AudioContainer/WaveAnimation
@onready var answer_grid = $UI/AnswerGrid
@onready var next_level_btn = $UI/NextLevelBtn
@onready var header = $UI/Header
@onready var result_container = $UI/ResultContainer
@onready var result_label = $UI/ResultContainer/ResultText

var current_instrument_data: Dictionary
var is_playing = false
var audio_length = 0.0
var audio_position = 0.0
var level_completed = false
var attempts_count = 0
var progress_saved = false
var current_question_index = 0
var total_questions = 2
var correct_answers = 0

# Flag untuk mencegah multiple scene transitions
var is_transitioning = false

# Data alat musik tradisional Papua
var papua_instruments = [
	{
		"audio": "res://assets/audio/tifa.mp3",
		"correct_answer": "Tifa",
		"description": "Tifa adalah alat musik tradisional Papua berbentuk tabung yang dimainkan dengan cara dipukul. Terbuat dari kayu yang dilubangi tengahnya dan ditutup kulit hewan. Tifa memiliki peran penting dalam upacara adat, tarian perang, dan penyambutan tamu.",
		"duration": 20.0,
		"instrument_name": "Tifa",
		"fact": "Setiap suku di Papua memiliki motif ukiran yang berbeda pada Tifa, menunjukkan identitas sukunya!"
	},
	{
		"audio": "res://assets/audio/fuu.mp3", 
		"correct_answer": "Fuu (Suling Papua)",
		"description": "Fuu adalah alat musik tiup tradisional Papua yang terbuat dari bambu. Memiliki suara yang khas dan biasanya dimainkan untuk mengiringi tarian atau sebagai sarana komunikasi jarak jauh antar desa.",
		"duration": 18.0,
		"instrument_name": "Fuu (Suling Papua)",
		"fact": "Fuu bisa menghasilkan nada-nada khusus yang hanya dimengerti oleh anggota suku tertentu!"
	}
]

# Pilihan jawaban untuk setiap alat musik
var instrument_choices = [
	["Tifa", "Gendang Jawa", "Rebana", "Tambur"],
	["Fuu (Suling Papua)", "Suling Sunda", "Seruling Bali", "Serunai"]
]

func _ready():
	print("🎵 Pulau Papua Level 1 Loaded")
	
	# 🎯 PERBAIKAN PENTING: Pastikan selalu terhubung dengan Main system
	ensure_main_connection()
	
	# 🎯 CEK STATUS PULAU sebelum inisialisasi
	check_papua_status()
	
	# Setup UI
	setup_initial_state()

# 🆕 FUNGSI UNTUK MEMASTIKAN KONEKSI KE MAIN SYSTEM
func ensure_main_connection():
	print("🔍 Ensuring connection to Main system...")
	
	# Cek apakah ada Main node
	var main = get_node_or_null("/root/Main")
	if not main:
		print("⚠️ Main node not found! Trying to find in tree...")
		
		# Cek seluruh tree
		if get_tree().root.has_node("Main"):
			main = get_tree().root.get_node("Main")
			print("✅ Found Main in root")
		else:
			print("❌ Main system not found in tree!")
			show_error_and_return_to_map()
			return false
	
	print("✅ Connected to Main system")
	return true

# 🆕 FUNGSI UNTUK CEK STATUS PULAU PAPUA
func check_papua_status():
	print("🔍 Checking Papua island status...")
	
	var main = get_node_or_null("/root/Main")
	if main and main.has_method("get_player_data"):
		var player_data = main.get_player_data()
		if player_data:
			# Cek jika pulau Papua sudah selesai sepenuhnya
			if player_data.has("completed_islands") and "papua" in player_data["completed_islands"]:
				print("🔄 Pulau Papua sudah selesai sepenuhnya!")
				call_deferred("show_island_completed_screen", true)
				return true
			
			# Cek jika level 1 sudah selesai
			if player_data.has("completed_levels"):
				var level_key = "papua_1"
				if player_data["completed_levels"].has(level_key) and player_data["completed_levels"][level_key]:
					print("🔄 Level 1 Papua sudah selesai sebelumnya")
					call_deferred("show_level_completed_screen")
					return true
	
	print("✅ Papua Level 1 ready to play")
	return false

# 🆕 SETUP STATE AWAL
func setup_initial_state():
	print("=== PULAU PAPUA LEVEL 1 INITIALIZATION ===")
	print("AudioStreamPlayer: ", audio_player != null)
	print("PlayButton: ", play_button != null)
	print("ProgressBar: ", progress_bar != null)
	print("AnswerGrid: ", answer_grid != null)
	print("ResultContainer: ", result_container != null)
	print("ResultLabel: ", result_label != null)
	print("NextLevelBtn: ", next_level_btn != null)
	print("Header: ", header != null)
	
	if audio_player == null:
		push_error("❌ ERROR: AudioStreamPlayer not found!")
		return
	
	# Tunggu satu frame untuk memastikan semua node siap
	await get_tree().process_frame
	setup_ui_properties()
	
	# Setup panel style
	setup_audio_panel_style()
	
	# Setup soal pertama
	setup_question()
	
	print("✅ Pulau Papua Level 1 initialized successfully")

# 🆕 SETUP UI PROPERTIES
func setup_ui_properties():
	print("📝 Setting up UI properties...")
	
	if header:
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		header.add_theme_font_size_override("font_size", 28)
		header.text = "PULAU PAPUA - LEVEL 1\n🎵 Tebak Alat Musik Papua"
		print("✅ Header properties set")
	
	if result_label:
		result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		result_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		result_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		result_label.add_theme_font_size_override("font_size", 18)
		result_label.clip_text = false
		result_label.text = ""
		print("✅ ResultLabel properties set")
	
	if result_container:
		var panel_style = StyleBoxFlat.new()
		panel_style.bg_color = Color(0.08, 0.1, 0.08, 0.95)
		panel_style.border_color = Color(0.8, 0.6, 0.2)
		panel_style.border_width_left = 3
		panel_style.border_width_top = 3
		panel_style.border_width_right = 3
		panel_style.border_width_bottom = 3
		panel_style.corner_radius_top_left = 15
		panel_style.corner_radius_top_right = 15
		panel_style.corner_radius_bottom_right = 15
		panel_style.corner_radius_bottom_left = 15
		result_container.add_theme_stylebox_override("panel", panel_style)
		result_container.visible = false
		print("✅ ResultContainer properties set")
	
	if next_level_btn:
		next_level_btn.add_theme_font_size_override("font_size", 16)
		var button_style = StyleBoxFlat.new()
		button_style.bg_color = Color(0.2, 0.5, 0.2)
		button_style.corner_radius_top_left = 8
		button_style.corner_radius_top_right = 8
		button_style.corner_radius_bottom_right = 8
		button_style.corner_radius_bottom_left = 8
		next_level_btn.add_theme_stylebox_override("normal", button_style)
		next_level_btn.visible = false
		print("✅ NextButton properties set")
	
	# Connect semua signal
	connect_all_signals()

func setup_audio_panel_style():
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.1, 0.15, 0.1, 0.8)
	panel_style.corner_radius_top_left = 15
	panel_style.corner_radius_top_right = 15
	panel_style.corner_radius_bottom_right = 15
	panel_style.corner_radius_bottom_left = 15
	panel_style.border_width_left = 3
	panel_style.border_width_top = 3
	panel_style.border_width_right = 3
	panel_style.border_width_bottom = 3
	panel_style.border_color = Color(0.4, 0.7, 0.4)
	$UI/AudioContainer.add_theme_stylebox_override("panel", panel_style)

func connect_all_signals():
	print("🔗 Connecting all signals...")
	
	# Connect play button
	if play_button and not play_button.pressed.is_connected(_on_play_button_pressed):
		play_button.pressed.connect(_on_play_button_pressed)
		print("✅ PlayButton connected")
	
	# Connect navigation buttons
	if next_level_btn:
		# Disconnect previous connections
		if next_level_btn.pressed.is_connected(_on_next_level_button_pressed):
			next_level_btn.pressed.disconnect(_on_next_level_button_pressed)
		if next_level_btn.pressed.is_connected(_on_back_to_map_pressed):
			next_level_btn.pressed.disconnect(_on_back_to_map_pressed)
		
		# Connect to next level function
		next_level_btn.pressed.connect(_on_next_level_button_pressed)
		print("✅ NextLevelBtn connected to next level")
	
	# Connect audio player
	if audio_player and not audio_player.finished.is_connected(_on_audio_stream_player_finished):
		audio_player.finished.connect(_on_audio_stream_player_finished)
		print("✅ AudioPlayer connected")
	
	# Connect answer buttons
	connect_answer_buttons()

func connect_answer_buttons():
	var answer_buttons = answer_grid.get_children()
	print("🔍 Found ", len(answer_buttons), " answer buttons")
	
	for i in range(len(answer_buttons)):
		var button = answer_buttons[i] as Button
		if button:
			print("   Button ", i, ": ", button.name, " - Text: ", button.text)
			
			# Clear previous connections
			if button.pressed.is_connected(_on_answer_button_pressed):
				button.pressed.disconnect(_on_answer_button_pressed)
			
			# Connect with parameter
			button.pressed.connect(_on_answer_button_pressed.bind(button))
			print("   ✅ Connected button ", i)
		else:
			print("   ❌ Button ", i, " is not a Button node")

func setup_question():
	# Reset untuk soal baru
	attempts_count = 0
	
	# Ambil data alat musik berdasarkan index
	if current_question_index < len(papua_instruments):
		current_instrument_data = papua_instruments[current_question_index]
		
		# Load audio
		print("🎵 Loading instrument sound: ", current_instrument_data["audio"])
		
		var audio_stream = load(current_instrument_data["audio"])
		if audio_stream:
			print("✅ Audio stream loaded successfully")
			
			# Reset audio player
			audio_player.stop()
			audio_player.stream = null
			await get_tree().process_frame
			
			# Assign stream baru
			audio_player.stream = audio_stream
			
			# Gunakan durasi aktual
			var actual_duration = audio_stream.get_length()
			print("   - Stream actual length: ", actual_duration, " seconds")
			
			if actual_duration > 0:
				audio_length = actual_duration
			else:
				audio_length = current_instrument_data["duration"]
				print("⚠️ Using fallback duration: ", audio_length, "s")
			
			# Test audio
			print("🔊 Testing audio playback...")
			audio_player.volume_db = -20.0
			audio_player.play()
			await get_tree().create_timer(0.3).timeout
			print("   Test - Is playing: ", audio_player.playing)
			print("   Test - Position: ", audio_player.get_playback_position())
			audio_player.stop()
			audio_player.seek(0)
			audio_player.volume_db = 0.0
			
		else:
			push_error("❌ FAILED to load audio: " + current_instrument_data["audio"])
			audio_length = current_instrument_data["duration"]
			print("⚠️ Using fallback duration: ", audio_length, "s")
		
		progress_bar.max_value = audio_length
		progress_bar.value = 0
		
		# Setup answer buttons
		setup_answer_buttons(current_question_index)
		
		# Reset UI state
		result_label.text = ""
		result_label.modulate = Color.WHITE
		if result_container:
			result_container.visible = false
		
		play_button.disabled = false
		play_button.text = "▶️ PUTAR SUARA"
		
		if next_level_btn:
			next_level_btn.visible = false
		
		# Update header
		if header:
			header.text = "PULAU PAPUA - LEVEL 1\n🎵 Soal " + str(current_question_index + 1) + "/" + str(total_questions) + ": Tebak Alat Musik Papua"
		
		print("📝 Question ready - Instrument: ", current_instrument_data["instrument_name"])
	else:
		print("❌ No more questions available")

func setup_answer_buttons(question_index: int):
	var choices = instrument_choices[question_index].duplicate()
	choices.shuffle()
	
	var answer_buttons = answer_grid.get_children()
	for i in range(min(len(answer_buttons), len(choices))):
		var button = answer_buttons[i] as Button
		if button:
			button.text = choices[i]
			button.disabled = false
			
			# Set button style
			var button_style = StyleBoxFlat.new()
			button_style.bg_color = Color(0.15, 0.2, 0.15)
			button_style.border_color = Color(0.5, 0.7, 0.5)
			button_style.border_width_left = 2
			button_style.border_width_top = 2
			button_style.border_width_right = 2
			button_style.border_width_bottom = 2
			button_style.corner_radius_top_left = 8
			button_style.corner_radius_top_right = 8
			button_style.corner_radius_bottom_right = 8
			button_style.corner_radius_bottom_left = 8
			
			button.add_theme_stylebox_override("normal", button_style)
			
			# Hover style
			var hover_style = button_style.duplicate()
			hover_style.bg_color = Color(0.2, 0.25, 0.2)
			hover_style.border_color = Color(0.6, 0.8, 0.6)
			button.add_theme_stylebox_override("hover", hover_style)
			
			# Disabled style
			var disabled_style = button_style.duplicate()
			disabled_style.bg_color = Color(0.1, 0.12, 0.1)
			disabled_style.border_color = Color(0.3, 0.4, 0.3)
			button.add_theme_stylebox_override("disabled", disabled_style)
			
			button.add_theme_font_size_override("font_size", 14)
			
			print("📝 Button ", i, " set to: ", choices[i])
		else:
			print("⚠️ Button ", i, " is not a Button node")

func _on_play_button_pressed():
	print("🎵 Play button pressed - Current state: is_playing=", is_playing)
	
	if not is_playing:
		play_audio()
	else:
		pause_audio()

func play_audio():
	print("🔊 play_audio() called ==================")
	
	if audio_player and audio_player.stream:
		print("🎵 Starting playback for: ", current_instrument_data["instrument_name"])
		
		# Stop dan reset
		audio_player.stop()
		audio_player.seek(0)
		
		# Atur properti audio
		audio_player.volume_db = 0.0
		audio_player.pitch_scale = 1.0
		audio_player.bus = "Master"
		
		# Mainkan audio
		audio_player.play()
		await get_tree().process_frame
		
		if audio_player.playing:
			play_button.text = "⏸️ JEDA"
			is_playing = true
			if wave_animation:
				wave_animation.visible = true
			disable_answers(false)
			print("✅ Audio playback started successfully")
			
			# Update progress bar
			audio_position = audio_player.get_playback_position()
			progress_bar.value = audio_position
			
		else:
			print("⚠️ Audio not playing")
			
	else:
		push_error("Cannot play audio - check audio_player and stream")
		
	print("🔊 play_audio() ended ==================")

func pause_audio():
	if audio_player:
		audio_player.stream_paused = !audio_player.stream_paused
		if audio_player.stream_paused:
			play_button.text = "▶️ PUTAR"
			if wave_animation:
				wave_animation.visible = false
			print("⏸️ Audio paused")
		else:
			play_button.text = "⏸️ JEDA"
			if wave_animation:
				wave_animation.visible = true
			print("▶️ Audio resumed")

func _process(delta):
	if audio_player:
		var actually_playing = audio_player.playing and not audio_player.stream_paused
		
		if actually_playing != is_playing:
			print("⚠️ State mismatch corrected: was ", is_playing, ", now ", actually_playing)
			is_playing = actually_playing
		
		if actually_playing:
			audio_position = audio_player.get_playback_position()
			progress_bar.value = audio_position
			
			# Stop otomatis setelah waktu tertentu
			if audio_position >= audio_length:
				print("⏹️ Auto-stopping audio (reached end)")
				stop_audio()

func stop_audio():
	if audio_player:
		audio_player.stop()
	is_playing = false
	play_button.text = "▶️ PUTAR LAGI"
	if wave_animation:
		wave_animation.visible = false
	progress_bar.value = 0
	print("⏹️ Audio stopped")

func _on_answer_button_pressed(button: Button):
	print("🟡 Answer button pressed: ", button.text)
	check_answer(button.text)

func check_answer(answer: String):
	attempts_count += 1
	print("🔍 Checking answer: ", answer, " vs correct: ", current_instrument_data["correct_answer"])
	
	disable_answers(true)
	play_button.disabled = true
	
	if answer == current_instrument_data["correct_answer"]:
		handle_correct_answer()
	else:
		handle_wrong_answer(answer)

func handle_correct_answer():
	print("✅ Correct answer! Attempts: ", attempts_count)
	correct_answers += 1
	
	# Tampilkan result container
	result_label.text = "✅ BENAR!\n"
	result_label.text += "Alat Musik: " + current_instrument_data["instrument_name"] + "\n\n"
	result_label.text += "📚 DESKRIPSI:\n"
	result_label.text += current_instrument_data["description"] + "\n\n"
	result_label.text += "💡 FAKTA UNIK:\n"
	result_label.text += current_instrument_data["fact"] + "\n\n"
	
	# Tampilkan progress soal
	result_label.text += "📊 SOAL: " + str(current_question_index + 1) + "/" + str(total_questions) + "\n"
	result_label.text += "✅ JAWABAN BENAR: " + str(correct_answers) + "/" + str(total_questions)
	
	result_label.modulate = Color(0.5, 1, 0.5)
	
	if result_container:
		result_container.visible = true
	
	# Stop audio jika sedang diputar
	if audio_player and audio_player.playing:
		audio_player.stop()
		is_playing = false
	
	# Lanjut ke soal berikutnya setelah 3 detik
	await get_tree().create_timer(3.0).timeout
	
	# Pindah ke soal berikutnya atau selesaikan level
	current_question_index += 1
	if current_question_index < total_questions:
		setup_question()
	else:
		finish_level()

func handle_wrong_answer(wrong_answer: String):
	print("❌ Wrong answer: ", wrong_answer, " - Attempt: ", attempts_count)
	
	result_label.text = "❌ SALAH!\n"
	result_label.text += "Bukan " + wrong_answer + "\n"
	result_label.text += "Coba dengarkan lagi dengan seksama!\n"
	result_label.text += "💡 Hint: " + get_hint_for_instrument()
	result_label.modulate = Color(1, 0.7, 0.7)
	
	if result_container:
		result_container.visible = true
	
	# Reset setelah 3 detik
	await get_tree().create_timer(3.0).timeout
	if not level_completed:
		if result_container:
			result_container.visible = false
		result_label.text = ""
		
		# Reset audio player
		if audio_player and audio_player.playing:
			audio_player.stop()
			is_playing = false
			play_button.text = "▶️ PUTAR SUARA"
		
		setup_question()

func get_hint_for_instrument() -> String:
	var instrument_name = current_instrument_data["instrument_name"]
	
	if instrument_name == "Tifa":
		return "Alat musik pukul berbentuk tabung, sering digunakan dalam upacara adat Papua"
	elif instrument_name == "Fuu (Suling Papua)":
		return "Alat musik tiup dari bambu, suaranya khas Papua"
	
	return "Alat musik tradisional khas Papua"

func finish_level():
	print("🏁 Level finished! Correct answers: ", correct_answers, "/", total_questions)
	
	# Hitung reward
	var stars = calculate_stars()
	var knowledge_points = calculate_knowledge_points()
	
	# 🎯 PERBAIKAN PENTING: Simpan progress MELALUI MAIN SYSTEM
	save_level_progress(stars, knowledge_points)
	
	# Tampilkan hasil akhir
	result_label.text = "🎉 LEVEL SELESAI! 🎉\n\n"
	result_label.text += "📊 HASIL AKHIR:\n"
	result_label.text += "✅ Jawaban Benar: " + str(correct_answers) + "/" + str(total_questions) + "\n"
	result_label.text += "⭐ Bintang: " + str(stars) + "/3\n"
	result_label.text += "📚 Poin Budaya: +" + str(knowledge_points) + "\n\n"
	
	if correct_answers == total_questions:
		result_label.text += "💫 SEMPURNA! Kamu mengenal semua alat musik Papua!\n"
	elif correct_answers >= 1:
		result_label.text += "👏 BAGUS! Lanjut belajar tentang budaya Papua!\n"
	else:
		result_label.text += "💪 TERUS BELAJAR! Papua memiliki kekayaan budaya yang luar biasa!\n"
	
	result_label.text += "\n💡 INFORMASI:\n"
	result_label.text += "Papua kaya akan alat musik tradisional yang unik dan penuh makna budaya."
	
	result_label.modulate = Color(1, 0.85, 0.3)
	
	if result_container:
		result_container.visible = true
	
	# Tampilkan tombol navigasi
	if next_level_btn:
		# Update tombol untuk Level 2
		next_level_btn.text = "➡️ Lanjut ke Level 2"
		
		# Pastikan terhubung ke fungsi yang benar
		if next_level_btn.pressed.is_connected(_on_back_to_map_pressed):
			next_level_btn.pressed.disconnect(_on_back_to_map_pressed)
		
		if not next_level_btn.pressed.is_connected(_on_next_level_button_pressed):
			next_level_btn.pressed.connect(_on_next_level_button_pressed)
		
		next_level_btn.visible = true
	
	level_completed = true

# 🆕 FUNGSI UNTUK SIMPAN PROGRESS YANG AMAN
func save_level_progress(stars: int, knowledge_points: int):
	print("💾 Saving Level 1 progress...")
	
	var main = get_node_or_null("/root/Main")
	if main and main.has_method("complete_level"):
		print("🎯 Using Main.complete_level()...")
		var success = main.complete_level("papua", 1, stars, knowledge_points)
		
		if success:
			print("✅ Progress saved to Main system - Papua Level 1 completed")
			progress_saved = true
			return true
		else:
			print("❌ Main.complete_level() failed")
	else:
		print("⚠️ Main system not found or complete_level method missing")
	
	# Fallback ke manual save
	print("🔄 Attempting manual save...")
	var manual_success = manual_save_progress(stars, knowledge_points)
	if manual_success:
		progress_saved = true
		return true
	
	print("❌ All save methods failed")
	return false

func calculate_stars() -> int:
	var accuracy = float(correct_answers) / float(total_questions)
	
	if accuracy >= 1.0:
		return 3
	elif accuracy >= 0.5:
		return 2
	else:
		return 1

func calculate_knowledge_points() -> int:
	var base_points = 50
	var accuracy_bonus = int((float(correct_answers) / float(total_questions)) * 50)
	return base_points + accuracy_bonus

func disable_answers(disabled: bool):
	var answer_buttons = answer_grid.get_children()
	for button in answer_buttons:
		if button is Button:
			button.disabled = disabled
	print("🔒 Answers disabled: ", disabled)

# 🎯 PERBAIKAN UTAMA: Fungsi next level button yang aman
func _on_next_level_button_pressed():
	print("➡️ Next level button pressed")
	
	if is_transitioning:
		print("⚠️ Already transitioning, ignoring button press")
		return
	
	is_transitioning = true
	
	# Pastikan progress sudah disimpan
	if level_completed and not progress_saved:
		print("⚠️ Progress not saved yet, saving now...")
		var stars = calculate_stars()
		var points = calculate_knowledge_points()
		save_level_progress(stars, points)
	
	# 🎯 PERBAIKAN KUNCI: Selalu gunakan Main system untuk transisi
	var main = get_node_or_null("/root/Main")
	if main:
		print("🎯 Using Main system to transition to Level 2...")
		
		# 🎯 PERBAIKAN: Fungsi start_island() hanya menerima 1 parameter
		if main.has_method("start_island"):
			# Method terbaik: gunakan start_island dengan parameter yang benar
			print("🚀 Calling main.start_island('papua')...")
			main.start_island("papua")
			return
		elif main.has_method("start_level"):
			# Alternatif: gunakan start_level untuk level spesifik
			print("🚀 Calling main.start_level('papua_2')...")
			main.start_level("papua_2")
			return
		elif main.has_method("change_scene"):
			# Method alternatif langsung ke scene
			print("🔄 Calling main.change_scene()...")
			main.change_scene("res://scenes/Level2_Papua.tscn")
			return
		elif main.has_method("show_map"):
			# Kembali ke peta jika tidak ada cara lain
			print("⚠️ No level transition method, returning to map")
			main.show_map()
			return
		else:
			print("⚠️ Main doesn't have transition methods")
	
	# 🚨 Fallback EMERGENCY: Return ke MapScene jika tidak ada Main
	print("🚨 EMERGENCY: No Main system found, returning to MapScene")
	
	# Coba load MapScene langsung
	var map_scene = load("res://scenes/MapScene.tscn")
	if map_scene:
		print("🔄 Loading MapScene directly...")
		get_tree().change_scene_to_file("res://scenes/MapScene.tscn")
	else:
		print("❌ MapScene not found, reloading current scene")
		get_tree().reload_current_scene()
	
	is_transitioning = false

# 🆕 FUNGSI UNTUK KEMBALI KE PETA
func _on_back_to_map_pressed():
	print("🗺️ Back to map button pressed")
	
	if is_transitioning:
		return
	
	is_transitioning = true
	
	var main = get_node_or_null("/root/Main")
	if main and main.has_method("show_map"):
		print("✅ Using Main.show_map()")
		main.show_map()
	elif main and main.has_method("change_scene"):
		print("✅ Using Main.change_scene() to MapScene")
		main.change_scene("res://scenes/MapScene.tscn")
	else:
		print("❌ Main not found, using direct scene change")
		get_tree().change_scene_to_file("res://scenes/MapScene.tscn")

func _on_restart_button_pressed():
	print("🔁 Restart button pressed")
	reset_level()

func reset_level():
	print("🔄 Restarting level...")
	
	if audio_player and audio_player.playing:
		audio_player.stop()
	
	current_question_index = 0
	correct_answers = 0
	level_completed = false
	progress_saved = false
	attempts_count = 0
	is_playing = false
	is_transitioning = false
	
	if result_container:
		result_container.visible = false
	
	if next_level_btn:
		next_level_btn.visible = false
	
	setup_question()
	
	print("🔄 Level restarted successfully")

func _on_audio_stream_player_finished():
	print("🏁 Audio finished naturally")
	stop_audio()

# 🆕 FUNGSI MANUAL SAVE
func manual_save_progress(stars: int, knowledge_points: int) -> bool:
	print("🔧 Attempting manual save for Level 1...")
	
	var save_path = "user://game_save.dat"
	var file = FileAccess.open(save_path, FileAccess.READ)
	var saved_data = {}
	
	if file:
		saved_data = file.get_var()
		file.close()
	else:
		print("❌ Cannot open save file for reading")
		return false
	
	# Inisialisasi jika kosong
	if saved_data.is_empty():
		saved_data = {
			"completed_levels": {},
			"completed_islands": [],
			"unlocked_islands": ["sumatra"],
			"total_stars": 0,
			"knowledge_points": 0,
			"player_rank": "Pemula"
		}
	
	# Update progress
	saved_data["completed_levels"]["papua_1"] = true
	
	# Update stars dan points
	saved_data["total_stars"] = saved_data.get("total_stars", 0) + stars
	saved_data["knowledge_points"] = saved_data.get("knowledge_points", 0) + knowledge_points
	
	# Pastikan papua dalam unlocked islands
	if not "papua" in saved_data.get("unlocked_islands", []):
		saved_data["unlocked_islands"].append("papua")
	
	# Save back
	file = FileAccess.open(save_path, FileAccess.WRITE)
	if file:
		file.store_var(saved_data)
		file.close()
		print("✅ Manual save successful for Level 1!")
		return true
	else:
		print("❌ Manual save failed - cannot write file")
		return false

# 🆕 FUNGSI UNTUK TAMPILAN LEVEL SELESAI
func show_level_completed_screen():
	print("🔄 Showing already completed screen for Papua Level 1")
	
	var main = get_node_or_null("/root/Main")
	var stars = 0
	var knowledge_points = 0
	
	if main and main.has_method("get_player_data"):
		var player_data = main.get_player_data()
		if player_data:
			stars = player_data.get("total_stars", 0)
			knowledge_points = player_data.get("knowledge_points", 0)
			print("📊 Loaded progress - Stars:", stars, " Points:", knowledge_points)
	
	# Update UI
	if header:
		header.text = "PULAU PAPUA - LEVEL 1\nSUDAH SELESAI! 🎉"
	
	result_label.text = "Kamu sudah menyelesaikan level ini! 🎉\n\n"
	result_label.text += "📊 Progress Saat Ini:\n"
	result_label.text += "   ⭐ Total Bintang: " + str(stars) + "\n"
	result_label.text += "   📚 Total Poin: " + str(knowledge_points) + "\n\n"
	
	result_label.text += "🎵 Kamu telah belajar mengenal alat musik tradisional Papua:\n"
	result_label.text += "   • Tifa - Alat musik pukul untuk upacara adat\n"
	result_label.text += "   • Fuu - Suling tradisional dari bambu\n\n"
	
	result_label.text += "➡️ Lanjut ke Level 2 untuk belajar lebih dalam!"
	
	result_label.modulate = Color(1, 0.85, 0.3)
	
	if result_container:
		result_container.visible = true
	
	# Nonaktifkan gameplay
	if play_button:
		play_button.visible = false
	if progress_bar:
		progress_bar.visible = false
	if wave_animation:
		wave_animation.visible = false
	disable_answers(true)
	
	# 🎯 PERBAIKAN: Pastikan tombol terhubung dengan benar
	if next_level_btn:
		next_level_btn.text = "➡️ Lanjut ke Level 2"
		
		# Disconnect previous connections
		if next_level_btn.pressed.is_connected(_on_back_to_map_pressed):
			next_level_btn.pressed.disconnect(_on_back_to_map_pressed)
		
		# Connect to next level function
		if not next_level_btn.pressed.is_connected(_on_next_level_button_pressed):
			next_level_btn.pressed.connect(_on_next_level_button_pressed)
		
		next_level_btn.visible = true
	
	# Set flag
	level_completed = true
	progress_saved = true
	is_transitioning = false

# 🆕 FUNGSI UNTUK TAMPILAN PULAU SELESAI
func show_island_completed_screen(full_completion: bool = false):
	print("🔄 Showing island completed screen")
	
	var main = get_node_or_null("/root/Main")
	var stars = 0
	var knowledge_points = 0
	
	if main and main.has_method("get_player_data"):
		var player_data = main.get_player_data()
		if player_data:
			stars = player_data.get("total_stars", 0)
			knowledge_points = player_data.get("knowledge_points", 0)
	
	# Update UI
	if header:
		if full_completion:
			header.text = "PULAU PAPUA\nTELAH SELESAI! 🏆"
		else:
			header.text = "PULAU PAPUA - LEVEL 1\nSUDAH SELESAI! 🎉"
	
	result_label.text = "Kamu sudah menyelesaikan "
	if full_completion:
		result_label.text += "seluruh Pulau Papua! 🏆\n\n"
		result_label.text += "🎉 SELAMAT! Kamu telah menguasai budaya Papua!\n\n"
	else:
		result_label.text += "level ini! 🎉\n\n"
	
	result_label.text += "📊 Progress Saat Ini:\n"
	result_label.text += "   ⭐ Total Bintang: " + str(stars) + "\n"
	result_label.text += "   📚 Total Poin: " + str(knowledge_points) + "\n\n"
	
	# 🎯 PERBAIKAN: Tentukan tombol yang tepat berdasarkan status
	if full_completion:
		result_label.text += "🎯 Pencapaian: Kamu telah menyelesaikan semua level Papua!\n"
		result_label.text += "🔓 Pulau berikutnya telah terbuka!\n"
	else:
		result_label.text += "🎯 Pencapaian: Kamu telah menyelesaikan Level 1 Papua!\n"
		result_label.text += "➡️ Lanjutkan ke Level 2 untuk tantangan berikutnya!\n"
	
	result_label.modulate = Color(1, 0.85, 0.3)
	
	if result_container:
		result_container.visible = true
	
	# Nonaktifkan gameplay
	if play_button:
		play_button.visible = false
	if progress_bar:
		progress_bar.visible = false
	if wave_animation:
		wave_animation.visible = false
	disable_answers(true)
	
	# 🎯 PERBAIKAN: Tombol navigasi berbeda berdasarkan status
	if next_level_btn:
		if full_completion:
			next_level_btn.text = "🗺️ Kembali ke Peta"
			
			# Disconnect previous connections
			if next_level_btn.pressed.is_connected(_on_next_level_button_pressed):
				next_level_btn.pressed.disconnect(_on_next_level_button_pressed)
			
			# Connect to back to map function
			if not next_level_btn.pressed.is_connected(_on_back_to_map_pressed):
				next_level_btn.pressed.connect(_on_back_to_map_pressed)
		else:
			next_level_btn.text = "➡️ Lanjut ke Level 2"
			
			# Disconnect previous connections
			if next_level_btn.pressed.is_connected(_on_back_to_map_pressed):
				next_level_btn.pressed.disconnect(_on_back_to_map_pressed)
			
			# Connect to next level function
			if not next_level_btn.pressed.is_connected(_on_next_level_button_pressed):
				next_level_btn.pressed.connect(_on_next_level_button_pressed)
		
		next_level_btn.visible = true
	
	# Set flag
	level_completed = true
	progress_saved = true
	is_transitioning = false

# 🆕 FUNGSI ERROR HANDLING
func show_error_and_return_to_map():
	print("🚨 ERROR: Cannot connect to Main system!")
	
	result_label.text = "⚠️ KESALAHAN SISTEM\n\n"
	result_label.text += "Tidak dapat terhubung ke sistem utama.\n"
	result_label.text += "Kembali ke peta dalam 5 detik..."
	
	result_label.modulate = Color(1, 0.3, 0.3)
	
	if result_container:
		result_container.visible = true
	
	# Kembali ke map setelah 5 detik
	await get_tree().create_timer(5.0).timeout
	
	# Coba load MapScene
	var map_scene = load("res://scenes/MapScene.tscn")
	if map_scene:
		get_tree().change_scene_to_file("res://scenes/MapScene.tscn")

# 🆕 INPUT HANDLER
func _input(event):
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			print("⎋ ESC pressed - Returning to map")
			
			if is_transitioning:
				return
			
			is_transitioning = true
			
			_on_back_to_map_pressed()

func _exit_tree():
	print("🏝️ Pulau Papua Level 1 exiting...")
	
	# Simpan progress terakhir jika belum
	if level_completed and not progress_saved:
		print("💾 Saving progress before exiting...")
		var stars = calculate_stars()
		var points = calculate_knowledge_points()
		manual_save_progress(stars, points)
	
	# Hentikan semua audio
	if audio_player:
		audio_player.stop()
