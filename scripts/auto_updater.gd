extends Node
## In-Game OTA Auto-Updater (خلاص الخارجين عن القانون)
## Connects to GitHub Releases API on launch and prompts the player to install newer APKs seamlessly.

@export var github_repo: String = "mj3929108-maker/outlaw-redemption-godot"
@export var current_version: String = "1.0.0"
@export var auto_check_on_boot: bool = true

var _check_req: HTTPRequest = null
var _download_req: HTTPRequest = null
var _popup_layer: CanvasLayer = null
var _status_label: Label = null
var _progress_bar: ProgressBar = null
var _update_btn: Button = null
var _pending_apk_url: String = ""
var _pending_tag: String = ""

func _ready() -> void:
	if not auto_check_on_boot:
		return
	if DisplayServer.get_name() == "headless":
		return
	call_deferred("check_for_updates")

func check_for_updates() -> void:
	if github_repo.is_empty() or not ("/" in github_repo):
		return
	if _check_req == null:
		_check_req = HTTPRequest.new()
		add_child(_check_req)
		_check_req.request_completed.connect(_on_release_check_completed)
	var api_url := "https://api.github.com/repos/%s/releases/latest" % github_repo
	var headers := PackedStringArray([
		"Accept: application/vnd.github+json",
		"User-Agent: OmniGame-AutoUpdater/1.0"
	])
	_check_req.request(api_url, headers)

func _on_release_check_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		return
	var raw_text := body.get_string_from_utf8()
	var parsed = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		return
	var data: Dictionary = parsed
	var remote_tag := str(data.get("tag_name", "")).strip_edges()
	var release_notes := str(data.get("body", "")).strip_edges()
	if not _is_newer_version(remote_tag, current_version):
		return
	var apk_url := ""
	var assets_list: Array = data.get("assets", [])
	for item in assets_list:
		if item is Dictionary:
			var a_name := str(item.get("name", "")).to_lower()
			var dl_url := str(item.get("browser_download_url", ""))
			if a_name.ends_with(".apk") and dl_url.begins_with("https://"):
				apk_url = dl_url
				break
	if apk_url.is_empty():
		return
	_pending_tag = remote_tag
	_pending_apk_url = apk_url
	_show_update_popup(remote_tag, release_notes)

func _parse_version_parts(ver: String) -> Array[int]:
	var clean := ver.strip_edges().to_lower()
	if clean.begins_with("v"):
		clean = clean.substr(1)
	var dash_idx := clean.find("-")
	if dash_idx >= 0:
		clean = clean.substr(0, dash_idx)
	var parts: Array[int] = []
	for seg in clean.split("."):
		if seg.is_valid_int():
			parts.append(int(seg))
	while parts.size() < 3:
		parts.append(0)
	return parts

func _is_newer_version(remote_tag: String, local_ver: String) -> bool:
	var r := _parse_version_parts(remote_tag)
	var l := _parse_version_parts(local_ver)
	for i in range(3):
		if r[i] > l[i]:
			return true
		elif r[i] < l[i]:
			return false
	return false

func _show_update_popup(remote_tag: String, release_notes: String) -> void:
	if _popup_layer != null and is_instance_valid(_popup_layer):
		_popup_layer.queue_free()
	_popup_layer = CanvasLayer.new()
	_popup_layer.layer = 100
	add_child(_popup_layer)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.04, 0.08, 0.78)
	_popup_layer.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 300)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.1, 0.16, 0.98)
	sb.border_color = Color(0.28, 0.55, 0.75, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title_lbl := Label.new()
	title_lbl.text = "يتوفر تحديث جديد (%s)" % remote_tag
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 24)
	title_lbl.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0, 1.0))
	vbox.add_child(title_lbl)

	var notes_lbl := Label.new()
	notes_lbl.text = release_notes if not release_notes.is_empty() else "تحديث يتضمن مجسمات ومراحل جديدة وتحسينات في الأداء."
	notes_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notes_lbl.add_theme_font_size_override("font_size", 15)
	notes_lbl.add_theme_color_override("font_color", Color(0.8, 0.85, 0.92, 1.0))
	vbox.add_child(notes_lbl)

	_status_label = Label.new()
	_status_label.text = "الإصدار المثبت: %s -> الجديد: %s" % [current_version, remote_tag]
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", Color(0.55, 0.82, 0.98, 1.0))
	vbox.add_child(_status_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.visible = false
	vbox.add_child(_progress_bar)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vbox.add_child(btn_row)

	_update_btn = Button.new()
	_update_btn.text = "تحديث الآن (Update Now)"
	_update_btn.custom_minimum_size = Vector2(240, 48)
	_update_btn.pressed.connect(_start_apk_download)
	btn_row.add_child(_update_btn)

	var close_btn := Button.new()
	close_btn.text = "لاحقاً"
	close_btn.custom_minimum_size = Vector2(120, 48)
	close_btn.pressed.connect(func(): _popup_layer.queue_free())
	btn_row.add_child(close_btn)

func _process(_delta: float) -> void:
	if _download_req != null and _progress_bar != null and _progress_bar.visible:
		var total := _download_req.get_body_size()
		var downloaded := _download_req.get_downloaded_bytes()
		if total > 0:
			_progress_bar.value = clampf((float(downloaded) / float(total)) * 100.0, 0.0, 100.0)

func _start_apk_download() -> void:
	if _pending_apk_url.is_empty():
		return
	if _update_btn:
		_update_btn.disabled = true
		_update_btn.text = "جارٍ تحميل التحديث..."
	if _progress_bar:
		_progress_bar.visible = true
		_progress_bar.value = 5.0
	if _status_label:
		_status_label.text = "جارٍ تنزيل حزمة التحديث APK..."
	if _download_req == null:
		_download_req = HTTPRequest.new()
		_download_req.download_file = "user://game_update.apk"
		add_child(_download_req)
		_download_req.request_completed.connect(_on_apk_downloaded)
	var err := _download_req.request(_pending_apk_url, PackedStringArray(["User-Agent: OmniGame-AutoUpdater/1.0"]))
	if err != OK:
		OS.shell_open(_pending_apk_url)

func _on_apk_downloaded(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 400 and FileAccess.file_exists("user://game_update.apk"):
		if _progress_bar:
			_progress_bar.value = 100.0
		if _status_label:
			_status_label.text = "اكتمل التحميل — جارٍ فتح مثبت Android..."
		var abs_path := ProjectSettings.globalize_path("user://game_update.apk")
		var open_err := OS.shell_open("file://" + abs_path)
		if open_err != OK:
			OS.shell_open(_pending_apk_url)
	else:
		OS.shell_open(_pending_apk_url)
	if _update_btn:
		_update_btn.disabled = false
		_update_btn.text = "تحديث الآن (Update Now)"
