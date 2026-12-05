extends Control

# Referensi Node (Pastikan nama node di Scene Tree sesuai)
@onready var name_label: RichTextLabel = $Name
@onready var dialogue_label: RichTextLabel = $Dialogue
@onready var type_timer: Timer = $TypeTimer
@onready var sfx_player: AudioStreamPlayer = $AudioSFX

# Blip SFX dipotong pendek supaya tidak tumpang tindih antar huruf
const BLIP_MAX_LENGTH: float = 0.08

# Variabel Dialog
var dialogue_queue: Array = []
var current_line_index: int = 0
var current_text: String = ""
var is_typing: bool = false

# Pengaturan Kecepatan (dalam detik)
var normal_speed: float = 0.04
var pause_speed: float = 0.15 

func _ready():
	# Sembunyikan dialog saat game pertama kali jalan
	hide()
	
	# Sambungkan sinyal timeout timer ke fungsi
	type_timer.timeout.connect(_on_type_timer_timeout)
	
	# Stream dipakai bersama antar instance; duplikat dulu sebelum dipotong
	var blip: AudioStreamWAV = sfx_player.stream.duplicate()
	blip.loop_mode = AudioStreamWAV.LOOP_DISABLED
	# Blip dipotong 50 ms: cukup terdengar sebagai "tick", tidak menahan huruf berikutnya
	blip.data = blip.data.slice(0, int(blip.mix_rate * BLIP_MAX_LENGTH) * 2 * 2)
	sfx_player.stream = blip
	
	# Jalankan test cepat (Hapus baris ini nanti jika sudah pakai NPC)
	test_quick_dialogue()

# Fungsi khusus untuk test cepat
func test_quick_dialogue():
	# Tunggu 1 detik agar transisi mulus
	await get_tree().create_timer(1.0).timeout
	
	var test_lines = [
		{"name": "Jim The Ripper", "text": "Halo! Ini adalah test dialog otomatis."},
		{"name": "Jim The Ripper", "text": "Tekan Z / Enter / Space untuk lanjut ke baris berikutnya..."},
		{"name": "Jim The Ripper", "text": "Perhatikan suara blip-nya, apakah pitch-nya berubah-ubah?"},
		{"text": "* Ini adalah narasi tanpa nama. Kotak nama seharusnya hilang."}
	]
	
	start_dialogue(test_lines)

func start_dialogue(lines: Array):
	dialogue_queue = lines
	current_line_index = 0
	show() # Munculkan kotak dialog
	show_next_line()

func show_next_line():
	# Jika dialog habis, sembunyikan
	if current_line_index >= dialogue_queue.size():
		hide()
		return

	var line_data = dialogue_queue[current_line_index]
	current_text = line_data["text"]
	
	# Cek apakah ada nama karakter
	if line_data.has("name"):
		name_label.text = line_data["name"]
		name_label.show()
	else:
		name_label.hide() # Sembunyikan nama jika hanya narasi
	
	# Setup teks dan timer
	dialogue_label.text = current_text
	dialogue_label.visible_characters = 0
	is_typing = true
	
	# --- PERBAIKAN DELAY: Proses huruf PERTAMA langsung tanpa nunggu timer ---
	_process_single_character()
	
	# Baru nyalakan timer untuk huruf-huruf berikutnya
	type_timer.start()

# Fungsi baru untuk memproses 1 karakter (digunakan untuk bypass delay & timer)
func _process_single_character():
	if dialogue_label.visible_characters < current_text.length():
		dialogue_label.visible_characters += 1
		
		var current_char = current_text[dialogue_label.visible_characters - 1]
		
		# Mainkan SFX jika bukan spasi
		if current_char != " ":
			play_blip_sfx()
			
		# Atur kecepatan timer berdasarkan tanda baca
		if current_char in [".", ",", "!", "?", ";", ":"]:
			type_timer.wait_time = pause_speed
		else:
			type_timer.wait_time = normal_speed
	else:
		# Teks sudah selesai semua
		is_typing = false
		type_timer.stop()

func _on_type_timer_timeout():
	# Timer hanya memanggil ini untuk huruf ke-2 dan seterusnya
	_process_single_character()

func play_blip_sfx():
	sfx_player.play(0.0)

func _unhandled_input(event):
	# Pastikan 'ui_accept' sudah diset di Project Settings > Input Map (Z/Enter/Space)
	if event.is_action_pressed("ui_accept"):
		if is_typing:
			# Jika sedang mengetik, langsung tampilkan semua teks (Skip)
			dialogue_label.visible_characters = -1
			is_typing = false
			type_timer.stop()
			sfx_player.stop() # Hentikan suara agar tidak tumpang tindih
		else:
			# Jika teks sudah penuh, lanjut ke dialog berikutnya
			current_line_index += 1
			show_next_line()
