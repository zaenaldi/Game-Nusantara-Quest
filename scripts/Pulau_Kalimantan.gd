extends Control

# Node references
@onready var header = $UI/Header as Label
@onready var question_container = $UI/QuestionContainer as Panel
@onready var question_text = $UI/QuestionContainer/QuestionText as Label
@onready var hint_container = $UI/HintContainer as Panel
@onready var hint_label = $UI/HintContainer/HintLabel as Label
@onready var answer_input = $UI/AnswerInput as LineEdit
@onready var submit_button = $UI/SubmitButton as TextureButton
@onready var timer_label = $UI/TimerLabel as Label
@onready var result_container = $UI/ResultContainer as Panel
@onready var result_text = $UI/ResultContainer/ResultText as Label
@onready var next_button = $UI/NextButton as Button
@onready var next_level_button = $UI/NextLevelButton as Button

# Game variables
var current_question_index = 0
var timer_value = 120  # 2 menit = 120 detik
var timer_running = false
var total_timer_time = 120  # 2 menit
var level_completed = false
var questions = []
var correct_answer_count = 0
var current_attempts = 0
var max_attempts_per_question = 2
var time_up_count = 0
var is_transitioning = false
var all_questions_answered = false

# Questions database for Kalimantan - HANYA 4 SOAL
var kalimantan_questions = [
	{
		"question": "Suku asli Kalimantan yang terkenal dengan tato tradisional dan rumah panjangnya adalah suku...",
		"answer": "Dayak",
		"keywords": ["dayak", "suku dayak"],
		"hint": "Suku ini memiliki budaya tato yang khas dan tinggal di rumah panjang",
		"explanation": "Suku Dayak adalah suku asli Kalimantan yang terkenal dengan rumah panjang (betang) dan seni tato tradisional sebagai simbol status dan keberanian.",
		"fact": "Tato pada suku Dayak bukan sekadar hiasan, melainkan menceritakan perjalanan hidup, status sosial, dan prestasi seseorang."
	},
	{
		"question": "Upacara adat Kalimantan untuk menyambut panen padi disebut...",
		"answer": "Gawai",
		"keywords": ["gawai", "gawai dayak"],
		"hint": "Upacara syukur atas hasil panen",
		"explanation": "Gawai adalah upacara adat suku Dayak untuk mengucapkan syukur atas hasil panen, biasanya dirayakan dengan tarian dan musik tradisional.",
		"fact": "Gawai Dayak bisa berlangsung selama berhari-hari dengan berbagai ritual, tarian, dan makan bersama seluruh warga desa."
	},
	{
		"question": "Tarian perang tradisional Kalimantan yang melambangkan keberanian disebut tari...",
		"answer": "Mandau",
		"keywords": ["mandau", "tari mandau", "perang"],
		"hint": "Tarian yang menggunakan senjata tradisional",
		"explanation": "Tari Mandau adalah tarian perang tradisional Kalimantan yang menggunakan senjata mandau (parang tradisional) sebagai properti utamanya.",
		"fact": "Mandau adalah senjata tradisional Dayak yang dianggap sakral, hanya digunakan dalam situasi khusus seperti perang atau upacara."
	},
	{
		"question": "Makanan khas Kalimantan yang terbuat dari beras ketan dan dimasak dalam bambu disebut...",
		"answer": "Lemang",
		"keywords": ["lemang", "ketan", "bambu"],
		"hint": "Makanan dari beras ketan yang dimasak dalam bambu",
		"explanation": "Lemang adalah makanan tradisional Kalimantan terbuat dari beras ketan dan santan yang dimasak dalam batang bambu, biasanya disajikan saat hari raya.",
		"fact": "Lemang dimasak dengan cara dipanggang di atas api selama beberapa jam, memberikan aroma khas bambu yang harum."
	}
]

func _ready():
	print("🌴 Pulau Kalimantan Level 1 Loaded")
	
	# Cek koneksi ke Main system
	ensure_main_connection()
	
	# Cek apakah level sudah completed
	check_kalimantan_status()
	
	# Setup UI
	call_deferred("setup_ui_properties")
	
	# Initialize level
	call_deferred("initialize_level")
	
	# Atur posisi tombol setelah delay
	await get_tree().create_timer(0.1).timeout
	align_buttons()

# 🎯 FUNGSI BARU: Cari Main node dengan robust
func find_main_node():
	print("🔍 Finding Main node with robust search...")
	
	# Cara 1: Path langsung
	var main = get_node_or_null("/root/Main")
	if main:
		print("✅ Found at /root/Main")
		return main
	
	# Cara 2: Group
	var nodes = get_tree().get_nodes_in_group("Main")
	if nodes.size() > 0:
		main = nodes[0]
		print("✅ Found in group 'Main'")
		return main
	
	# Cara 3: Script/Method based
	for node in get_tree().get_nodes_in_group("system"):
		if node.has_method("get_player_data"):
			main = node
			print("✅ Found in group 'system' by method")
			return main
	
	# Cara 4: Root children dengan method
	for child in get_tree().root.get_children():
		if child.has_method("get_player_data"):
			main = child
			print("✅ Found in root children by method")
			return main
	
	# Cara 5: Cari di seluruh tree (expensive, tapi sebagai last resort)
	var all_nodes = get_tree().get_nodes_in_group("")
	for node in all_nodes:
		if node.has_method("complete_level"):
			main = node
			print("✅ Found by complete_level() method")
			return main
	
	print("❌ Main node not found anywhere in tree!")
	return null

# 🎯 FUNGSI BARU: Pastikan koneksi ke Main system
func ensure_main_connection():
	print("🔍 Ensuring connection to Main system...")
	
	var main = find_main_node()
	
	if not main:
		print("⚠️ Main system not found in tree!")
		show_error_and_return_to_map()
		return false
	
	print("✅ Connected to Main system:", main.name)
	return true

# 🎯 FUNGSI BARU: Cek status Kalimantan
func check_kalimantan_status():
	print("🔍 Checking Kalimantan island status...")
	
	var main = find_main_node()
	if main and main.has_method("get_player_data"):
		var player_data = main.get_player_data()
		if player_data:
			# Cek jika pulau Kalimantan sudah selesai sepenuhnya
			if player_data.has("completed_islands") and "kalimantan" in player_data["completed_islands"]:
				print("🔄 Pulau Kalimantan sudah selesai sepenuhnya!")
				call_deferred("show_island_completed_screen", true)
				return true
			
			# Cek jika level 1 sudah selesai
			if player_data.has("completed_levels"):
				var level_key = "kalimantan_1"
				if player_data["completed_levels"].has(level_key) and player_data["completed_levels"][level_key]:
					print("🔄 Level 1 Kalimantan sudah selesai sebelumnya")
					call_deferred("show_level_completed_screen")
					return true
	
	print("✅ Kalimantan Level 1 ready to play")
	return false

func setup_ui_properties():
	print("🎨 Setting up UI properties...")
	
	# Setup Header
	if header:
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		header.add_theme_font_size_override("font_size", 28)
		header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		print("✅ Header properties set")
	
	# Setup QuestionText
	if question_text:
		question_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		question_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		question_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		print("✅ QuestionText properties set")
	
	# Setup AnswerInput
	if answer_input:
		answer_input.placeholder_text = "Masukkan jawaban Anda di sini..."
		print("✅ AnswerInput properties set")
	
	# Setup SubmitButton
	if submit_button:
		submit_button.disabled = true
		print("✅ SubmitButton properties set")
	
	# Setup TimerLabel
	if timer_label:
		timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		print("✅ TimerLabel properties set")
	
	# Setup ResultContainer
	if result_container:
		result_container.visible = false
		print("✅ ResultContainer properties set")
	
	# ✅ PERBAIKAN PENTING: Cek dan perbaiki NextButton
	print("🔍 Checking NextButton...")
	
	# Coba cari dengan path yang berbeda
	if not next_button or not is_instance_valid(next_button):
		next_button = get_node_or_null("UI/NextButton") 
		if not next_button:
			next_button = get_node_or_null("NextButton")
			if not next_button:
				next_button = get_node_or_null("../NextButton")
	
	if next_button:
		print("✅ NextButton ditemukan dengan path:", next_button.get_path())
		next_button.disabled = true
		next_button.visible = false
		print("✅ NextButton properties set")
	else:
		print("❌ NextButton tidak ditemukan di scene!")
		# Buat tombol fallback
		create_fallback_next_button()
	
	# ✅ TAMBAHAN: Cek dan setup NextLevelButton
	print("🔍 Checking NextLevelButton...")
	
	if not next_level_button or not is_instance_valid(next_level_button):
		next_level_button = get_node_or_null("UI/NextLevelButton")
		if not next_level_button:
			next_level_button = get_node_or_null("NextLevelButton")
			if not next_level_button:
				print("❌ NextLevelButton tidak ditemukan, membuat yang baru...")
				create_next_level_button()
	
	if next_level_button:
		print("✅ NextLevelButton ditemukan dengan path:", next_level_button.get_path())
		next_level_button.disabled = true
		next_level_button.visible = false
		
		# Setup style untuk NextLevelButton
		var next_level_style = StyleBoxFlat.new()
		next_level_style.bg_color = Color(0.2, 0.6, 0.2)  # Hijau lebih terang
		next_level_style.corner_radius_top_left = 8
		next_level_style.corner_radius_top_right = 8
		next_level_style.corner_radius_bottom_right = 8
		next_level_style.corner_radius_bottom_left = 8
		next_level_button.add_theme_stylebox_override("normal", next_level_style)
		next_level_button.add_theme_font_size_override("font_size", 16)
		next_level_button.text = "➡️ LANJUT KE LEVEL 2"
		
		# Connect signal
		if not next_level_button.pressed.is_connected(_on_next_level_pressed):
			next_level_button.pressed.connect(_on_next_level_pressed)
		
		print("✅ NextLevelButton properties set")

# 🎯 FUNGSI BARU: Buat tombol Next Level dengan ukuran konsisten
func create_next_level_button():
	print("🛠️ Creating NextLevelButton...")
	
	next_level_button = Button.new()
	next_level_button.name = "NextLevelButton"
	next_level_button.text = "➡️ LANJUT KE LEVEL 2"
	next_level_button.size = Vector2(200, 50)
	next_level_button.visible = false
	next_level_button.disabled = true
	
	# Style tombol - HIJAU
	var button_style = StyleBoxFlat.new()
	button_style.bg_color = Color(0.2, 0.6, 0.2)
	button_style.corner_radius_top_left = 8
	button_style.corner_radius_top_right = 8
	button_style.corner_radius_bottom_right = 8
	button_style.corner_radius_bottom_left = 8
	next_level_button.add_theme_stylebox_override("normal", button_style)
	
	next_level_button.add_theme_font_size_override("font_size", 16)
	
	# Connect signal
	next_level_button.pressed.connect(_on_next_level_pressed)
	
	# Tambahkan ke scene
	$UI.add_child(next_level_button)
	print("✅ NextLevelButton created")

# 🎯 FUNGSI BARU: Buat tombol fallback untuk NextButton
func create_fallback_next_button():
	print("🛠️ Creating fallback NextButton...")
	
	next_button = Button.new()
	next_button.name = "NextButton"
	next_button.text = "🗺️ KEMBALI KE PETA"
	next_button.size = Vector2(200, 50)
	next_button.visible = false
	next_button.disabled = true
	
	# Style tombol - BIRU
	var button_style = StyleBoxFlat.new()
	button_style.bg_color = Color(0.2, 0.4, 0.7)
	button_style.corner_radius_top_left = 8
	button_style.corner_radius_top_right = 8
	button_style.corner_radius_bottom_right = 8
	button_style.corner_radius_bottom_left = 8
	next_button.add_theme_stylebox_override("normal", button_style)
	
	next_button.add_theme_font_size_override("font_size", 16)
	
	# Connect signal
	next_button.pressed.connect(_on_next_pressed)
	
	# Tambahkan ke scene
	$UI.add_child(next_button)
	print("✅ Fallback NextButton created")

func initialize_level():
	print("🎮 Initializing Kalimantan Level 1...")
	
	# Setup Header
	if header:
		header.text = "PULAU KALIMANTAN - LEVEL 1"
	
	# Initialize questions (shuffle for variety)
	questions = kalimantan_questions.duplicate()
	questions.shuffle()
	
	# Reset game variables
	current_question_index = 0
	current_attempts = 0
	correct_answer_count = 0
	level_completed = false
	all_questions_answered = false
	is_transitioning = false
	timer_value = total_timer_time
	timer_running = false
	time_up_count = 0
	
	# Update Timer Label
	update_timer_display()
	
	# Connect signals
	connect_signals()
	
	# Start with first question
	update_question()
	
	print("✅ Level initialized - Total questions:", questions.size())

func connect_signals():
	print("🔗 Connecting signals...")
	
	# Connect SubmitButton
	if submit_button:
		if submit_button.pressed.is_connected(_on_submit_pressed):
			submit_button.pressed.disconnect(_on_submit_pressed)
		submit_button.pressed.connect(_on_submit_pressed)
		print("✅ SubmitButton signal connected")
	
	# Connect NextButton (Kembali ke Peta)
	if next_button:
		if next_button.pressed.is_connected(_on_next_pressed):
			next_button.pressed.disconnect(_on_next_pressed)
		next_button.pressed.connect(_on_next_pressed)
		print("✅ NextButton signal connected")
	
	# Connect NextLevelButton (Lanjut ke Level 2)
	if next_level_button:
		if next_level_button.pressed.is_connected(_on_next_level_pressed):
			next_level_button.pressed.disconnect(_on_next_level_pressed)
		next_level_button.pressed.connect(_on_next_level_pressed)
		print("✅ NextLevelButton signal connected")
	
	# Connect AnswerInput
	if answer_input:
		if answer_input.text_submitted.is_connected(_on_answer_text_submitted):
			answer_input.text_submitted.disconnect(_on_answer_text_submitted)
		answer_input.text_submitted.connect(_on_answer_text_submitted)
		print("✅ AnswerInput text_submitted signal connected")
		
		if answer_input.text_changed.is_connected(_on_answer_changed):
			answer_input.text_changed.disconnect(_on_answer_changed)
		answer_input.text_changed.connect(_on_answer_changed)
		print("✅ AnswerInput text_changed signal connected")

# 🎯 FUNGSI BARU: Atur posisi tombol secara otomatis
func align_buttons():
	var screen_width = get_viewport_rect().size.x
	var button_y = 550  # Posisi Y tetap
	
	print("📏 Aligning buttons. Screen width:", screen_width)
	
	if next_level_button and next_level_button.visible:
		# Posisi di kiri (30% dari lebar layar)
		var left_pos = screen_width * 0.3 - 100
		next_level_button.position = Vector2(left_pos, button_y)
		print("📍 NextLevelButton position:", left_pos, ", ", button_y)
	
	if next_button and next_button.visible:
		# Posisi di kanan (70% dari lebar layar)
		var right_pos = screen_width * 0.7 - 100
		next_button.position = Vector2(right_pos, button_y)
		print("📍 NextButton position:", right_pos, ", ", button_y)

func update_timer_display():
	if timer_label:
		var minutes = int(timer_value) / 60
		var seconds = int(timer_value) % 60
		timer_label.text = "⏰ Waktu: %02d:%02d" % [minutes, seconds]

func update_question():
	if current_question_index < questions.size():
		var question = questions[current_question_index]
		
		# Update question text
		if question_text:
			question_text.text = "Pertanyaan %d/%d:\n\n%s" % [
				current_question_index + 1,
				questions.size(),
				question["question"]
			]
		
		# Update hint
		if hint_label:
			hint_label.text = "💡 Hint: " + question["hint"]
		
		# Clear answer input
		if answer_input:
			answer_input.text = ""
			answer_input.editable = true
			answer_input.grab_focus()
		
		# Reset attempts for this question
		current_attempts = 0
		
		# Disable submit button until text is entered
		if submit_button:
			submit_button.disabled = true
			submit_button.visible = true
		
		# Start timer if not already running
		if not timer_running:
			timer_running = true
	else:
		complete_level()

func _on_answer_changed(new_text):
	# Enable submit button only if there's text
	if submit_button:
		submit_button.disabled = new_text.strip_edges().is_empty()

func _on_answer_text_submitted(_text):
	# Submit when Enter is pressed (if button is enabled)
	if submit_button and not submit_button.disabled:
		_on_submit_pressed()

func _on_submit_pressed():
	print("🎯 Submit button pressed!")
	
	if is_transitioning:
		return
	
	if not answer_input or answer_input.text.strip_edges().is_empty():
		return
	
	# Stop timer saat menjawab
	timer_running = false
	
	# Disable button selama processing
	if submit_button:
		submit_button.disabled = true
	
	# Check answer
	var user_answer = answer_input.text.strip_edges().to_lower()
	var current_question = questions[current_question_index]
	
	current_attempts += 1
	
	# Check against keywords
	var is_correct = false
	for keyword in current_question["keywords"]:
		if user_answer.find(keyword) != -1:
			is_correct = true
			break
	
	if is_correct:
		handle_correct_answer()
	else:
		handle_wrong_answer()

func handle_correct_answer():
	print("✅ Correct answer!")
	correct_answer_count += 1
	
	# Show correct feedback
	if result_text:
		result_text.text = "✅ BENAR!\n\n"
		result_text.text += "Jawaban: " + questions[current_question_index]["answer"] + "\n\n"
		result_text.text += questions[current_question_index]["explanation"] + "\n\n"
		result_text.text += "💡 Fakta: " + questions[current_question_index]["fact"]
	
	if result_container:
		result_container.visible = true
	
	# Move to next question after delay
	await get_tree().create_timer(2.0).timeout
	
	if result_container:
		result_container.visible = false
	
	# Move to next question
	current_question_index += 1
	
	# Cek jika semua soal sudah terjawab
	if current_question_index >= questions.size():
		all_questions_answered = true
		complete_level()
	else:
		update_question()

func handle_wrong_answer():
	print("❌ Wrong answer")
	
	# Check if max attempts reached
	if current_attempts >= max_attempts_per_question:
		# Show correct answer
		if result_text:
			result_text.text = "❌ Maksimal percobaan tercapai!\n\n"
			result_text.text += "Jawaban yang benar: " + questions[current_question_index]["answer"] + "\n\n"
			result_text.text += questions[current_question_index]["explanation"]
		
		if result_container:
			result_container.visible = true
		
		# Move to next question after delay
		await get_tree().create_timer(3.0).timeout
		
		if result_container:
			result_container.visible = false
		
		# Move to next question
		current_question_index += 1
		
		# Cek jika semua soal sudah terjawab
		if current_question_index >= questions.size():
			all_questions_answered = true
			complete_level()
		else:
			update_question()
	else:
		# Show hint for wrong answer
		if result_text:
			result_text.text = "❌ Belum tepat!\n\n"
			result_text.text += "Coba lagi...\n"
			result_text.text += "💡 Hint: " + questions[current_question_index]["hint"]
		
		if result_container:
			result_container.visible = true
		
		# Hide hint after delay
		await get_tree().create_timer(1.5).timeout
		
		if result_container:
			result_container.visible = false
		
		# Enable submit button for retry
		if submit_button:
			submit_button.disabled = false
		
		# Focus back to input
		if answer_input:
			answer_input.grab_focus()

func complete_level():
	print("🎉 Level completed!")
	timer_running = false
	level_completed = true
	
	# Calculate rewards hanya jika semua soal terjawab
	if correct_answer_count == questions.size():
		var stars = calculate_stars()
		var knowledge_points = calculate_knowledge_points()
		
		# Save progress
		var save_success = save_progress(stars, knowledge_points)
		
		# Show final result
		show_final_result(stars, knowledge_points, save_success)
	else:
		# Jika tidak semua soal terjawab, kembali ke peta
		show_timeout_result("Level tidak selesai!", "Kamu hanya berhasil menjawab %d dari %d soal.\n\nKembali ke peta dan coba lagi!" % [correct_answer_count, questions.size()])

func calculate_stars() -> int:
	var percentage = float(correct_answer_count) / float(questions.size()) * 100
	
	if percentage >= 90:
		return 3
	elif percentage >= 70:
		return 2
	else:
		return 1

func calculate_knowledge_points() -> int:
	var base_points = 50
	var correct_bonus = correct_answer_count * 15
	var efficiency_bonus = int((float(timer_value) / float(total_timer_time)) * 20)
	
	return base_points + correct_bonus + efficiency_bonus

# 🎯 FUNGSI BARU: Save progress yang lebih baik
func save_progress(stars: int, knowledge_points: int) -> bool:
	print("💾 Saving progress...")
	
	var main = find_main_node()
	var save_success = false
	
	if main and main.has_method("complete_level"):
		print("✅ Using Main.complete_level()")
		save_success = main.complete_level("kalimantan", 1, stars, knowledge_points)
		
		if save_success:
			print("✅ Progress saved successfully via Main system!")
			print("   Island: kalimantan, Level: 1")
			print("   Stars:", stars, ", Knowledge Points:", knowledge_points)
			return true
		else:
			print("⚠️ Main.complete_level() returned false")
	else:
		print("❌ Main.complete_level() not available")
	
	# Fallback ke manual save
	print("🔄 Attempting manual save...")
	save_success = manual_save_progress(stars, knowledge_points)
	
	if save_success:
		return true
	
	print("❌ All save methods failed")
	return false

# 🎯 FUNGSI BARU: Manual save
func manual_save_progress(stars: int, knowledge_points: int) -> bool:
	print("🔧 Manual save for Kalimantan Level 1...")
	
	var save_path = "user://game_save.dat"
	
	# Baca data yang ada
	var saved_data = {}
	var file = FileAccess.open(save_path, FileAccess.READ)
	
	if file:
		saved_data = file.get_var()
		file.close()
	else:
		print("⚠️ No save file found, creating new one")
	
	# Initialize data structure
	if not saved_data:
		saved_data = {}
	if not saved_data.has("completed_levels"):
		saved_data["completed_levels"] = {}
	if not saved_data.has("unlocked_islands"):
		saved_data["unlocked_islands"] = ["sumatra", "jawa", "kalimantan"]
	if not saved_data.has("completed_islands"):
		saved_data["completed_islands"] = []
	
	# Debug: Tampilkan data sebelum update
	print("📊 Data before update:")
	print("   Completed levels:", saved_data.get("completed_levels", {}))
	
	# Mark level 1 as completed
	saved_data["completed_levels"]["kalimantan_1"] = true
	
	# Update stars
	var current_stars = saved_data.get("total_stars", 0)
	saved_data["total_stars"] = current_stars + stars
	
	# Update knowledge points
	var current_points = saved_data.get("knowledge_points", 0)
	saved_data["knowledge_points"] = current_points + knowledge_points
	
	# Debug: Tampilkan data setelah update
	print("📊 Data after update:")
	print("   Completed levels:", saved_data.get("completed_levels", {}))
	
	# Save back
	file = FileAccess.open(save_path, FileAccess.WRITE)
	if file:
		file.store_var(saved_data)
		file.close()
		print("✅ Manual save successful!")
		return true
	else:
		print("❌ Manual save failed - cannot write file")
		return false

# 🎯 PERBAIKAN UTAMA: Fungsi show_final_result dengan DUA TOMBOL
func show_final_result(stars: int, points: int, save_success: bool):
	print("🏆 Showing final result...")
	
	if result_text:
		result_text.text = "🎉 LEVEL SELESAI! 🎉\n\n"
		result_text.text += "📊 Hasil Akhir:\n"
		result_text.text += "   • Pertanyaan dijawab: %d/%d\n" % [correct_answer_count, questions.size()]
		result_text.text += "   • ⭐ Bintang: %d/3\n" % stars
		result_text.text += "   • 📚 Poin Budaya: +%d\n\n" % points
		
		if save_success:
			result_text.text += "✅ Progress berhasil disimpan!\n\n"
		else:
			result_text.text += "⚠️ Progress belum disimpan\n\n"
		
		result_text.text += "🏆 Badge Budaya Kalimantan Terkunci!"
	
	if result_container:
		result_container.visible = true
	
	# ✅ PERBAIKAN PENTING: Tampilkan DUA TOMBOL
	# 1. Tombol "Lanjut ke Level 2" (hanya jika semua soal terjawab dengan benar)
	if correct_answer_count == questions.size():
		print("🎯 Menampilkan NextLevelButton (semua soal benar)")
		if next_level_button:
			next_level_button.text = "➡️ LANJUT KE LEVEL 2"
			next_level_button.visible = true
			next_level_button.disabled = false
	else:
		print("⚠️ Tidak semua soal benar, tidak menampilkan NextLevelButton")
		if next_level_button:
			next_level_button.visible = false
	
	# 2. Tombol "Kembali ke Peta" (selalu tersedia)
	print("🎯 Menampilkan NextButton (Kembali ke Peta)")
	if next_button:
		next_button.text = "🗺️ KEMBALI KE PETA"
		next_button.visible = true
		next_button.disabled = false
	
	# Disable gameplay elements
	if submit_button:
		submit_button.visible = false
	
	if answer_input:
		answer_input.visible = false
	
	if hint_container:
		hint_container.visible = false
	
	# Atur posisi tombol setelah menampilkannya
	await get_tree().process_frame
	align_buttons()

func show_timeout_result(title: String, message: String):
	if result_text:
		result_text.text = title + "\n\n" + message
	
	if result_container:
		result_container.visible = true
	
	# Hanya tampilkan tombol "Kembali ke Peta" untuk timeout
	if next_button:
		next_button.text = "🗺️ KEMBALI KE PETA"
		next_button.visible = true
		next_button.disabled = false
	
	# Sembunyikan tombol Next Level
	if next_level_button:
		next_level_button.visible = false
	
	# Atur posisi tombol
	await get_tree().process_frame
	align_buttons()

func _on_next_pressed():
	print("🗺️ Kembali ke peta...")
	
	if is_transitioning:
		return
	
	is_transitioning = true
	
	var main = find_main_node()
	
	if main and main.has_method("show_map"):
		print("✅ Using Main.show_map()")
		main.show_map()
	elif main and main.has_method("change_scene"):
		print("✅ Using Main.change_scene() to MapScene")
		main.change_scene("res://scenes/MapScene.tscn")
	else:
		print("❌ Main not found, using direct scene change")
		get_tree().change_scene_to_file("res://scenes/MapScene.tscn")

# 🎯 PERBAIKAN UTAMA: Tombol Next Level ditekan - SELALU LEWAT MAIN
func _on_next_level_pressed():
	print("➡️ Lanjut ke Level 2...")
	
	if is_transitioning:
		return
	
	is_transitioning = true
	
	# 🎯 PERBAIKAN UTAMA: Selalu gunakan Main system untuk scene transition
	var main = find_main_node()
	
	if not main:
		print("❌ CRITICAL: Main system not found! CANNOT continue to Level 2")
		
		# Tampilkan error dan tawarkan kembali ke peta
		if result_text:
			result_text.text = "⚠️ SISTEM ERROR\n\n"
			result_text.text += "Tidak dapat menemukan sistem utama.\n"
			result_text.text += "Silakan kembali ke peta dan coba lagi.\n\n"
			result_text.text += "Tombol 'Kembali ke Peta' akan muncul..."
		
		# Tampilkan tombol kembali ke peta saja
		if next_button:
			next_button.visible = true
			next_button.disabled = false
			next_button.text = "🗺️ KEMBALI KE PETA (FORCED)"
		
		# Sembunyikan tombol lanjut level
		if next_level_button:
			next_level_button.visible = false
		
		is_transitioning = false
		return
	
	print("✅ Main system found:", main.name)
	
	# 🎯 OPTION 1: Gunakan change_scene() jika ada
	if main.has_method("change_scene"):
		print("🚀 Using Main.change_scene() untuk Level 2")
		main.change_scene("res://scenes/Level2_Kalimantan.tscn")
		return
	
	# 🎯 OPTION 2: Gunakan start_level() jika ada
	if main.has_method("start_level"):
		print("🚀 Using Main.start_level() untuk Level 2")
		main.start_level("kalimantan_2")
		return
	
	# 🎯 OPTION 3: Gunakan start_island() jika ada
	if main.has_method("start_island"):
		print("🚀 Using Main.start_island() untuk Level 2")
		main.start_island("kalimantan")
		return
	
	# 🎯 OPTION 4: Gunakan show_map() sebagai fallback
	if main.has_method("show_map"):
		print("⚠️ Only show_map() available, returning to map")
		main.show_map()
		return
	
	# 🎯 OPTION 5: Last resort - langsung ke MapScene
	print("❌ No valid method found, going to MapScene directly")
	var map_scene = load("res://scenes/MapScene.tscn")
	if map_scene:
		get_tree().change_scene_to_packed(map_scene)
	else:
		print("❌ CRITICAL: Cannot load any scene!")
		is_transitioning = false

# 🎯 FUNGSI BARU: Tampilan level sudah selesai
func show_level_completed_screen():
	print("🔄 Showing already completed screen for Kalimantan Level 1")
	
	var main = find_main_node()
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
		header.text = "PULAU KALIMANTAN - LEVEL 1\nSUDAH SELESAI! 🎉"
	
	if result_text:
		result_text.text = "Kamu sudah menyelesaikan level ini! 🎉\n\n"
		result_text.text += "📊 Progress Saat Ini:\n"
		result_text.text += "   ⭐ Total Bintang: " + str(stars) + "\n"
		result_text.text += "   📚 Total Poin: " + str(knowledge_points) + "\n\n"
		
		result_text.text += "📚 Yang telah kamu pelajari:\n"
		result_text.text += "   • Suku Dayak - Suku asli Kalimantan\n"
		result_text.text += "   • Upacara Gawai - Syukuran panen\n"
		result_text.text += "   • Tari Mandau - Tarian perang\n"
		result_text.text += "   • Lemang - Makanan tradisional\n"
	
	if result_container:
		result_container.visible = true
	
	# Nonaktifkan gameplay
	if question_text:
		question_text.visible = false
	
	if answer_input:
		answer_input.visible = false
	
	if submit_button:
		submit_button.visible = false
	
	if hint_container:
		hint_container.visible = false
	
	if timer_label:
		timer_label.visible = false
	
	# Tampilkan DUA TOMBOL: Lanjut ke Level 2 dan Kembali ke Peta
	if next_level_button:
		next_level_button.text = "➡️ LANJUT KE LEVEL 2"
		next_level_button.visible = true
		next_level_button.disabled = false
	
	if next_button:
		next_button.text = "🗺️ KEMBALI KE PETA"
		next_button.visible = true
		next_button.disabled = false
	
	# Atur posisi tombol
	await get_tree().process_frame
	align_buttons()
	
	# Set flag
	level_completed = true
	is_transitioning = false

# 🎯 FUNGSI BARU: Tampilan pulau sudah selesai
func show_island_completed_screen(full_completion: bool = false):
	print("🔄 Showing island completed screen")
	
	var main = find_main_node()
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
			header.text = "PULAU KALIMANTAN\nTELAH SELESAI! 🏆"
		else:
			header.text = "PULAU KALIMantan - LEVEL 1\nSUDAH SELESAI! 🎉"
	
	if result_text:
		result_text.text = "Kamu sudah menyelesaikan "
		if full_completion:
			result_text.text += "seluruh Pulau Kalimantan! 🏆\n\n"
			result_text.text += "🎉 SELAMAT! Kamu telah menguasai budaya Kalimantan!\n\n"
		else:
			result_text.text += "level ini! 🎉\n\n"
		
		result_text.text += "📊 Progress Saat Ini:\n"
		result_text.text += "   ⭐ Total Bintang: " + str(stars) + "\n"
		result_text.text += "   📚 Total Poin: " + str(knowledge_points) + "\n\n"
	
	if result_container:
		result_container.visible = true
	
	# Nonaktifkan gameplay
	if question_text:
		question_text.visible = false
	
	if answer_input:
		answer_input.visible = false
	
	if submit_button:
		submit_button.visible = false
	
	if hint_container:
		hint_container.visible = false
	
	if timer_label:
		timer_label.visible = false
	
	# Tombol navigasi berbeda berdasarkan status
	if full_completion:
		# Jika pulau sudah selesai sepenuhnya, hanya tampilkan tombol kembali ke peta
		if next_button:
			next_button.text = "Kembali ke Peta"
			next_button.visible = true
			next_button.disabled = false
		
		if next_level_button:
			next_level_button.visible = false
	else:
		# Jika hanya level 1 yang selesai, tampilkan kedua tombol
		if next_level_button:
			next_level_button.text = "Lanjut ke Level 2"
			next_level_button.visible = true
			next_level_button.disabled = false
		
		if next_button:
			next_button.text = "Kembali ke Peta"
			next_button.visible = true
			next_button.disabled = false
	
	# Atur posisi tombol
	await get_tree().process_frame
	align_buttons()
	
	# Set flag
	level_completed = true
	is_transitioning = false

# 🎯 FUNGSI BARU: Error handling
func show_error_and_return_to_map():
	print("🚨 ERROR: Cannot connect to Main system!")
	
	if result_text:
		result_text.text = "⚠️ KESALAHAN SISTEM\n\n"
		result_text.text += "Tidak dapat terhubung ke sistem utama.\n"
		result_text.text += "Kembali ke peta dalam 5 detik..."
	
	if result_container:
		result_container.visible = true
	
	# Kembali ke map setelah 5 detik
	await get_tree().create_timer(5.0).timeout
	
	# Coba load MapScene
	var map_scene = load("res://scenes/MapScene.tscn")
	if map_scene:
		get_tree().change_scene_to_file("res://scenes/MapScene.tscn")

func _process(delta):
	if timer_running and not level_completed:
		timer_value -= delta
		
		if timer_value <= 0:
			timer_value = 0
			timer_running = false
			handle_timeout()
		
		update_timer_display()

func handle_timeout():
	print("⏰ Time's up!")
	time_up_count += 1
	
	if time_up_count >= 2:
		show_timeout_result("⏰ GAGAL! 🚫", "Waktu telah habis 2 kali!\n\nKembali ke peta dan coba lagi!")
	else:
		show_timeout_result("⏰ WAKTU HABIS!", "Waktu untuk pertanyaan ini telah habis!\n\nPertanyaan akan diulang.")
		
		await get_tree().create_timer(3.0).timeout
		
		if result_container:
			result_container.visible = false
		
		# Reset timer dan ulangi pertanyaan yang sama
		timer_value = total_timer_time
		timer_running = true
		update_question()

func _input(event):
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			print("🗺️ ESC pressed - returning to map")
			_on_next_pressed()

func _exit_tree():
	print("🌴 Pulau Kalimantan Level 1 exiting...")
