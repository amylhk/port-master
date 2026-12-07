extends Control
## The Day 1 play surface. The older campaign prototype remains in harbour.tscn.

const PortDay = preload("res://scripts/port_day.gd")
const MANUAL_TITLE := "驗貨手冊"
const MANUAL_ART := "res://assets/inspection/manual/%s.png"
const MANUAL_SKETCH := "res://assets/inspection/manual_%s.svg"
const MANUAL_SEALS := ["intact", "weathered", "broken", "tampered"]
const ROMANIZED_TITLE := "Gangwuzhang: Maliujia 1511 - Di Yi Ri"
const INK := Color("#f4ead0")
const MUTED := Color("#b9cfca")
const GOLD := Color("#f1c774")
const DARK := Color("#284c51")
const PAPER := Color("#f0e5ce")
const BROWN := Color("#38291e")
const GREEN := Color("#65be98")
const RED := Color("#dd8773")
const FULL_BERTHS_HINT := "兩個泊位均已佔用，請推進至下次港鐘。"
const BERTH_POS := [Vector2(460, 218), Vector2(520, 378)]
const BERTH_SIZE := Vector2(280, 160)
const ANCHOR_POS := [Vector2(925, 152), Vector2(925, 317), Vector2(925, 482)]
const SHIP_SIZE := Vector2(230, 160)
const METHODS := ["封印", "重量", "證詞", "貨物", "貨單"]
const METHOD_TITLES := {"marks": "比對商號標記與封印", "measurements": "比對數量與重量", "testimony": "核對證詞與紀錄", "contents": "檢查開封貨物", "manifest": "查閱貨單"}
const STAMPS := {"clear": "放行", "minor_fault": "更正", "major_fraud": "罰款", "hold": "扣留"}
const STAMP_ART := {"clear": "stamp_clear", "minor_fault": "stamp_correct", "major_fraud": "stamp_fine", "hold": "stamp_hold"}
const CORRECTION_HELP := "更正：申報有輕微錯漏；更正後放行貨物。"
const DESK_ART := "res://assets/art/inspection/"
const RICE_SACK_ART := {
    false: "res://assets/art/inspection/rice_sack_closed.png",
    true: "res://assets/art/inspection/rice_sack_open.png",
}
const DUTY_HELP := "盡忠職守是衡量港務長值勤表現的分數。\n\n加分：查獲不合格貨物或走私、正確蓋印。只有判決正確的船隻準時卸貨，才另加一分。\n\n放行有輕微問題的貨物扣一分；放行走私等嚴重違規的貨物扣三分。錯判或船隻不滿離港亦會扣分。\n\n貨物符合申報時，略過驗貨不會扣分。"
const CAPTAIN_MINUTES := 3
const CREW_MINUTES := 5
const DOCUMENT_MINUTES := 2
const EXTERIOR_MINUTES := 2
const TEACHING := {
    "berth": "兩艘船靠泊後均須等候查驗，共用有限的驗貨時間。蓋印後才開始卸貨。",
    "inspect": "查驗會花時間，翻閱手冊則不計時。可引用已查驗的證據，並在離港前蓋印。",
    "stamp": "蓋印後才開始卸貨。卸妥後，結果會反映在上方的國庫、存糧和盡忠職守。",
}
const CRATE_NAMES := {
    "day_1_pepper": ["一號胡椒袋", "二號胡椒袋", "三號胡椒袋"],
    "case_001": ["前排陶甕", "後排陶甕", "第7包生絲"],
    "case_002": ["甲包", "乙包"],
    "case_003": ["沾泥的籃子", "其餘的籃子"],
    "case_004": ["第11箱乳香", "第3箱玫瑰水", "無編號箱"],
}
const SAMPLED_CARGO := ["case_001", "case_004"]
const CARGO_PROOF_PACKAGES := {
    "case_001": [1],
    "case_002": [1],
    "case_004": [2],
    "day_1_pepper": [0, 1, 2],
}

class CratePicture extends Control:
    var opened: bool

    func _draw() -> void:
        _face([Vector2(8, 31), Vector2(46, 41), Vector2(46, 63), Vector2(8, 52)], Color("#a9794c"))
        _face([Vector2(46, 41), Vector2(66, 28), Vector2(66, 50), Vector2(46, 63)], Color("#89603d"))
        if opened:
            _face([Vector2(8, 31), Vector2(28, 18), Vector2(66, 28), Vector2(46, 41)], Color("#4e3929"))
            _face([Vector2(28, 18), Vector2(26, 3), Vector2(64, 13), Vector2(66, 28)], Color("#d4aa73"))
        else:
            _face([Vector2(8, 31), Vector2(28, 18), Vector2(66, 28), Vector2(46, 41)], Color("#d4aa73"))
        draw_line(Vector2(8, 41), Vector2(46, 51), Color("#6d4b33"), 1.0, true)

    func _face(points: PackedVector2Array, fill: Color) -> void:
        draw_colored_polygon(points, fill)
        points.append(points[0])
        draw_polyline(points, BROWN, 1.5, true)

class SackPicture extends Control:
    var opened: bool
    var paint: Texture2D
    var exterior_stain := false

    func _draw() -> void:
        if paint != null:
            draw_texture_rect(paint, Rect2(-9, -7, 60, 70), false)
            if exterior_stain:
                _stain()
            return
        var outline := PackedVector2Array([
            Vector2(11, 17), Vector2(6, 10), Vector2(36, 10), Vector2(31, 17),
            Vector2(40, 31), Vector2(37, 47), Vector2(5, 47), Vector2(2, 32), Vector2(11, 17),
        ])
        draw_colored_polygon(outline, Color("#b08859"))
        draw_polyline(outline, BROWN, 1.5, true)
        if opened:
            draw_set_transform(Vector2(21, 13), 0, Vector2(1.0, 0.45))
            draw_circle(Vector2.ZERO, 15, BROWN, true, -1, true)
            for grain in [Vector2(-8, 2), Vector2(-2, -6), Vector2(4, 4), Vector2(8, -3), Vector2(0, 9)]:
                draw_circle(grain, 2.5, PAPER, true, -1, true)
        else:
            draw_line(Vector2(10, 17), Vector2(32, 17), BROWN, 2, true)
            if exterior_stain:
                _stain()

    func _stain() -> void:
        draw_colored_polygon(PackedVector2Array([
            Vector2(8, 43), Vector2(10, 33), Vector2(14, 30), Vector2(19, 34),
            Vector2(23, 32), Vector2(29, 37), Vector2(34, 36), Vector2(35, 45),
            Vector2(26, 49), Vector2(12, 48),
        ]), Color(0.32, 0.31, 0.24, 0.23))

class CaptainBust extends Control:
    func _draw() -> void:
        draw_colored_polygon(PackedVector2Array([
            Vector2(8, 136), Vector2(17, 107), Vector2(43, 92), Vector2(75, 92),
            Vector2(103, 107), Vector2(114, 136),
        ]), Color("#326b65"))
        draw_rect(Rect2(49, 73, 22, 26), Color("#a86e4d"))
        draw_circle(Vector2(59, 56), 28, Color("#c58f66"), true, -1, true)
        draw_circle(Vector2(49, 58), 2, BROWN, true, -1, true)
        draw_circle(Vector2(70, 58), 2, BROWN, true, -1, true)
        draw_line(Vector2(54, 73), Vector2(65, 73), BROWN, 2, true)
        draw_colored_polygon(PackedVector2Array([
            Vector2(25, 45), Vector2(32, 22), Vector2(62, 12), Vector2(83, 23),
            Vector2(92, 44), Vector2(70, 38), Vector2(44, 46),
        ]), Color("#9b6249"))
        draw_line(Vector2(26, 45), Vector2(91, 44), GOLD, 3, true)

class RiceCloseup extends Control:
    var wet := false

    func _draw() -> void:
        draw_rect(Rect2(0, 0, 640, 320), Color("#664b38"))
        draw_set_transform(Vector2(320, 160), 0, Vector2(1, 0.55))
        draw_circle(Vector2.ZERO, 244, Color("#a37446"), true, -1, true)
        draw_circle(Vector2.ZERO, 214, Color("#5d3f2c"), true, -1, true)
        draw_circle(Vector2.ZERO, 191, Color("#cbbb98") if wet else Color("#e0c99f"), true, -1, true)
        for index in 480:
            var angle := index * 2.399963
            var radius := sqrt((index + 0.5) / 480.0) * 187.0
            var grain := Vector2.from_angle(angle) * radius
            var tint := Color("#ecdfc1") if not wet or index % 5 < 2 else Color("#928371")
            draw_line(grain, grain + Vector2.from_angle(index * 1.7) * 6, tint, 3, true)
        if wet:
            for patch in [Vector2(-84, -53), Vector2(48, 28), Vector2(104, -48), Vector2(-4, 105)]:
                draw_circle(patch, 31, Color(0.23, 0.29, 0.26, 0.44), true, -1, true)

class ShipToken extends Button:
    var ship: Dictionary
    var picture: TextureRect

    func _get_drag_data(_at_position: Vector2) -> Variant:
        var preview := TextureRect.new()
        preview.texture = picture.texture
        preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        preview.custom_minimum_size = Vector2(160, 120)
        preview.modulate.a = 0.85
        set_drag_preview(preview)
        return {"kind": "ship", "id": ship["id"]}

    func _process(_delta: float) -> void:
        if is_instance_valid(picture):
            picture.position.y = -8.0 + sin(Time.get_ticks_msec() / 900.0 + float(ship["arrival"])) * 2.0

class BerthTarget extends Control:
    var slot: int
    var validate: Callable
    var request: Callable
    var drag_state := -2
    var occupied := false
    var hovered := false

    func _ready() -> void:
        mouse_entered.connect(func() -> void:
            hovered = true
            queue_redraw()
        )
        mouse_exited.connect(func() -> void:
            hovered = false
            queue_redraw()
        )

    func _draw() -> void:
        if occupied and drag_state < 0:
            return
        var tint := Color("#efd59a")
        if drag_state >= 0:
            tint = Color("#7ad6ac") if drag_state == 1 else Color("#e49a87")
        var center := Vector2(140, 83)
        var points := PackedVector2Array()
        for index in 65:
            var angle := TAU * index / 64.0
            points.append(center + Vector2(cos(angle) * 116, sin(angle) * 43))
        if hovered or drag_state >= 0:
            draw_colored_polygon(points, Color(tint, 0.16))
        for index in range(0, 64, 4):
            draw_polyline(points.slice(index, index + 3), Color(tint, 0.9 if drag_state >= 0 or hovered else 0.55), 2.0, true)
        if not occupied:
            draw_line(center - Vector2(10, 0), center + Vector2(10, 0), tint, 2.0, true)
            draw_line(center - Vector2(0, 10), center + Vector2(0, 10), tint, 2.0, true)

    func _process(_delta: float) -> void:
        var data: Variant = get_viewport().gui_get_drag_data()
        var dragging: bool = get_viewport().gui_is_dragging() and data is Dictionary and data.get("kind") == "ship"
        var next_state := -1
        if dragging:
            next_state = 1 if validate.call(data.get("id", ""), slot).is_empty() else 0
        if next_state == drag_state:
            return
        drag_state = next_state
        queue_redraw()

    func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
        # Receive ship releases even when docking is blocked so the request can show why.
        return data is Dictionary and data.get("kind") == "ship" and data.get("id") is String

    func _drop_data(_at_position: Vector2, data: Variant) -> void:
        request.call(data["id"], slot)

var day := PortDay.new()
var surface: Control
var selected_ship := ""
var evidence_index := -1
var evidence_page := 0
var opened_crates := {}
var selected_crate := 0
var cited_sack := -1
var viewed := {}
var method := ""
var stamp := ""
var manual_seen := false
var manual_open := false
var manual_page := 0
var manual_topics := {}
var notes_open := false
var feedback_open := false
var notice := ""
var hints := {}
var inspections_filed := 0
var short_copy := {}
var detail_open := false
var detail_title := ""
var detail_text := ""
var detail_close_caption := ""
var detail_package := -1
var detail_exterior := false
var desk_speaker := ""
var desk_dialogue := ""
var notes_id := "port_day"
var last_feedback := ""
var rice_sack_paint := {}
var taught := {}
var teaching_skipped := false
var teaching_topic := ""
var examined_sources := {}


func _ready() -> void:
    var window_title: String = ProjectSettings.get_setting("application/config/name")
    if OS.has_feature("linux"):
        var font_paths := OS.get_system_font_path_for_text("sans-serif", window_title, "zh-tw")
        window_title = _title_with_system_fonts(window_title, font_paths)
    get_window().title = window_title
    get_window().content_scale_size = Vector2i(1280, 720)
    get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    # Extend the painted sea instead of adding black bars on taller/wider windows.
    get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
    var game_theme := Theme.new()
    # Noto TC is variable: select a readable weight rather than its thin default.
    var game_font := FontVariation.new()
    game_font.base_font = load("res://assets/fonts/NotoSansTC.ttf")
    game_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 500.0}
    game_theme.default_font = game_font
    game_theme.default_font_size = 17
    game_theme.set_color("font_color", "Label", INK)
    for state in ["normal", "hover", "pressed", "focus", "disabled"]:
        var color := GOLD if state in ["hover", "focus", "pressed"] else Color("#547a79")
        game_theme.set_stylebox(state, "Button", _style(DARK.lightened(0.12) if state == "hover" else DARK, color, 2))
    game_theme.set_color("font_color", "Button", INK)
    game_theme.set_color("font_disabled_color", "Button", Color("#83908b"))
    theme = game_theme
    resized.connect(func() -> void: render.call_deferred())
    if FileAccess.file_exists("res://data/hints/day_1.json"):
        var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/hints/day_1.json"))
        if data is Array:
            for entry in data:
                if entry is Dictionary:
                    hints[str(entry.get("id", ""))] = str(entry.get("text", ""))
    if FileAccess.file_exists("res://data/short/day_1.json"):
        var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/short/day_1.json"))
        if data is Dictionary:
            short_copy = data
    for opened in RICE_SACK_ART:
        var path: String = RICE_SACK_ART[opened]
        if ResourceLoader.exists(path, "Texture2D"):
            rice_sack_paint[opened] = load(path)
    if day.load_data("res://data/port_day.json", PortDay.INSPECTION_DIR, true):
        restart()
    else:
        _text(self, "港口資料載入失敗，請查看主控台的錯誤訊息。", Rect2(40, 40, 1100, 80), 24)


static func _title_with_system_fonts(title: String, paths: PackedStringArray) -> String:
    for path in paths:
        var font := FontFile.new()
        if font.load_dynamic_font(path) != OK:
            continue
        var covers_title := true
        for character in title:
            if not font.has_char(character.unicode_at(0)):
                covers_title = false
                break
        if covers_title:
            return title
    return ROMANIZED_TITLE


func restart() -> void:
    day.day_number = 1
    day.reset()
    # Briefings are available as optional port notes, never a wall before play.
    day.story_queue.clear()
    day.story_index = 0
    selected_ship = ""
    notice = ""
    feedback_open = false
    manual_open = false
    manual_seen = false
    manual_topics.clear()
    taught.clear()
    teaching_skipped = false
    teaching_topic = ""
    notes_open = false
    inspections_filed = 0
    detail_open = false
    render()


func render() -> void:
    if is_instance_valid(surface):
        remove_child(surface)
        surface.queue_free()
    surface = Control.new()
    # Keep desk tools at a readable, consistent scale; center the 16:9 play area
    # within the expanded canvas while the harbour paint fills the whole window.
    surface.position = (get_viewport_rect().size - Vector2(1280, 720)) * 0.5
    surface.size = Vector2(1280, 720)
    add_child(surface)
    if day.closed():
        _closing()
    elif not day.pending_case.is_empty():
        _desk()
    else:
        _harbour()
    if manual_open:
        _manual()
    if notes_open:
        _notes()
    if feedback_open:
        _feedback()
    if detail_open:
        _detail()


func _harbour() -> void:
    _harbour_backdrop()
    _header("港口值勤", "第一日   /   " + PortDay.clock(day.minute_of_day))
    _hint(_harbour_hint())
    for slot in PortDay.BERTH_CAPACITY:
        _berth_target(slot)
    _morning_voice()
    _text(surface, "外港錨地  ·  %d / 3 艘" % day.waiting.size(), Rect2(726, 151, 190, 32), 15, BROWN, true)
    for slot in PortDay.ANCHORAGE_CAPACITY:
        var ship := day.ship_at_anchor(slot)
        if ship.is_empty():
            var empty := _image(surface, "res://assets/art/harbour/anchorage_marker.png", Rect2(ANCHOR_POS[slot] + Vector2(65, 20), Vector2(100, 100)))
            empty.modulate.a = 0.5
        else:
            _ship_token(ship, ANCHOR_POS[slot])
    _panel(surface, Rect2(0, 662, 1280, 58), DARK)
    _button(surface, "港務記事", Rect2(24, 672, 140, 38), func() -> void:
        notes_id = "port_day"
        notes_open = true
        render()
    )
    var clock_steps := [["推進一分鐘", 1], ["推進五分鐘", 5], ["推進十五分鐘", 15]]
    for index in clock_steps.size():
        var step: Array = clock_steps[index]
        _button(surface, step[0], Rect2(345 + index * 176, 672, 165, 38), advance.bind(step[1])).disabled = not _can_advance_harbour()
    _button(surface, "下次港鐘  %s  >" % PortDay.clock(_next_bell_minute()), Rect2(878, 672, 244, 38), next_bell)
    _button(surface, "結束值勤", Rect2(1134, 672, 124, 38), close_watch).disabled = not day.all_ships_resolved()
    _panel(surface, Rect2(24, 611, 510, 33), PAPER).mouse_filter = Control.MOUSE_FILTER_IGNORE
    _text(surface, "只有推進港鐘或進行驗貨時，時間才會流逝。", Rect2(35, 611, 488, 33), 14, BROWN)


func _harbour_backdrop() -> void:
    var viewport_size := get_viewport_rect().size
    var backdrop := _image(surface, day.scenario["art"]["backdrop"], Rect2(-surface.position, viewport_size))
    backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED


func _morning_voice() -> void:
    var copy: Dictionary = short_copy.get("briefings", {}).get("day_01_turn_of_the_monsoon", {})
    if copy.is_empty():
        return
    var line: String = copy.get("line", "")
    var caption := "港口同僚  ·  按下聽取詳情"
    var action := func() -> void:
        notes_id = "day_01_turn_of_the_monsoon"
        notes_open = true
        render()
    var awaiting := day.awaiting_inspection()
    if day.rice_shortfall() == 0:
        line = "大人，稻米已全數卸妥，請繼續安排船隻靠泊。"
    elif not day.waiting.any(func(ship: Dictionary) -> bool: return ship["id"] == "rice") and not day.berths.any(func(ship: Dictionary) -> bool: return ship["id"] == "rice"):
        line = "大人，米船已離港，請繼續安排其餘船隻靠泊。"
    if not awaiting.is_empty():
        var ship: Dictionary = awaiting[0]
        for candidate in awaiting:
            if day.can_inspect_berthed(candidate):
                ship = candidate
                break
        var slot := int(ship["berth_slot"])
        if day.can_inspect_berthed(ship):
            var cargo_action := "查驗貨物"
            if day.is_rice_spot_check(ship):
                cargo_action = "抽驗米袋"
            line = "大人，%s已靠泊位%d。請按船旁的「驗貨」標記%s。" % [ship["name"], slot + 1, cargo_action]
            caption = "等候蓋印 · 尚未卸貨"
            action = inspect_berth.bind(slot)
        else:
            line = "大人，%s未能及時蓋印，不能卸貨。" % ship["name"]
    var late_ships := PackedStringArray()
    for ship in day.waiting:
        if day.can_request_departure(ship):
            late_ships.append(ship["name"])
    if not late_ships.is_empty():
        var late_line := "大人，%s已來不及卸貨，可請船離港。" % "、".join(late_ships)
        if awaiting.is_empty():
            line = late_line
        else:
            var warning := _panel(surface, Rect2(24, 419, 248, 104), PAPER)
            _text(warning, "同僚", Rect2(12, 2, 224, 23), 12, BROWN)
            _text(warning, late_line, Rect2(12, 24, 224, 73), 15, BROWN)
    var colleague_report := "大人，" + day.watch_departure_report if day.watch_rice_report.is_empty() and not day.watch_departure_report.is_empty() else day.watch_rice_report
    if not colleague_report.is_empty():
        if awaiting.is_empty() and late_ships.is_empty():
            line = colleague_report
        else:
            var report := _panel(surface, Rect2(24, 307, 248, 104), PAPER)
            _text(report, "同僚", Rect2(12, 2, 224, 23), 12, BROWN)
            _text(report, colleague_report, Rect2(12, 24, 224, 73), 15, BROWN)
    var bubble := _button(surface, "", Rect2(24, 156, 350, 142), action)
    _style_paper_button(bubble)
    var portrait: String = copy.get("speaker_id", "")
    if not portrait.is_empty():
        _image(bubble, "res://assets/art/portraits/%s.png" % portrait, Rect2(8, 17, 84, 106))
    _text(bubble, line, Rect2(103, 10, 232, 94), 18, BROWN)
    _text(bubble, caption, Rect2(103, 108, 232, 24), 12, BROWN)


func _harbour_hint() -> String:
    if not notice.is_empty():
        return notice
    if not selected_ship.is_empty():
        return "已選取船隻，請按下空泊位，或將船拖往碼頭。"
    if day.all_ships_resolved():
        return "港口已漸平靜，可以結束首次值勤。"
    for ship in day.awaiting_inspection():
        if day.can_inspect_berthed(ship):
            return _hint_text("inspect_berthed", "按船旁「驗貨」標記開箱。")
    if day.berths.size() == PortDay.BERTH_CAPACITY:
        return FULL_BERTHS_HINT
    if day.waiting.size() == PortDay.ANCHORAGE_CAPACITY and day.minute_of_day > 540:
        return _hint_text("anchorage_full", "錨地已滿，請安排等候的船隻靠泊。")
    if day.minute_of_day == 540 and day.berths.is_empty():
        return _hint_text("first_ship", "將船隻拖至空泊位，讓稻米供應市集。")
    for ship in day.waiting:
        if int(ship["departure"]) - day.minute_of_day <= 75:
            return _hint_text("tide_warning", "留意潮汐！船隻將於限時離港。")
    return _hint_text("berth_free", "有泊位空出，請拖入下一艘船。")


func _berth_target(slot: int) -> void:
    var ship := day.ship_at_berth(slot)
    var target := BerthTarget.new()
    target.slot = slot
    target.validate = drop_block
    target.request = request_berth
    target.position = BERTH_POS[slot]
    target.size = BERTH_SIZE
    target.occupied = not ship.is_empty()
    target.name = "Berth%d" % slot
    target.mouse_filter = Control.MOUSE_FILTER_STOP
    target.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    target.accessibility_name = "泊位 %d" % (slot + 1)
    target.gui_input.connect(func(event: InputEvent) -> void:
        if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not selected_ship.is_empty():
            request_berth(selected_ship, slot)
    )
    surface.add_child(target)
    var plaque := _panel(target, Rect2(5, 125, 270, 35), Color(0.12, 0.27, 0.28, 0.94))
    plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _text(plaque, "泊位 %d" % (slot + 1), Rect2(9, 0, 78, 35), 16, GOLD)
    if ship.is_empty():
        _text(plaque, "將船拖往此處", Rect2(88, 0, 173, 35), 16, INK, true)
    else:
        # Hull and wake stay above the plaque and inside their own drop row.
        _image(target, _ship_art(ship), Rect2(25, 0, 230, 120))
        _text(plaque, ship["name"], Rect2(88, 0, 173, 35), 16, INK, true)
        if ship.get("inspection_open", false):
            _berth_inspection_marker(target, ship, slot)
            return
        # Keep berth 1's status outside berth 2's water target. A panel below
        # the pier would visually belong to berth 1 but route drops to berth 2.
        var status := _panel(target, Rect2(-175, 130, 170, 27), Color(0.12, 0.27, 0.28, 0.9))
        status.name = "UnloadingStatus"
        status.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _text(status, "扣留至收港" if ship.get("held_at_berth", false) else "卸貨中 · 尚餘 %d 分鐘" % ship["remaining"], Rect2(5, 0, 160, 27), 13, INK, true)


## Crates on the quay, with the 驗貨 callout in clear water beside the hull.
func _berth_inspection_marker(target: Control, ship: Dictionary, slot: int) -> void:
    var area := target.size
    var crates_rect := Rect2(area.x * 0.04, area.y * 0.48, area.x * 0.24, area.y * 0.27)
    if ResourceLoader.exists("res://assets/art/harbour/berth_crates.png", "Texture2D"):
        _image(target, "res://assets/art/harbour/berth_crates.png", crates_rect)
    else:
        for index in 3:
            var offset: Vector2 = [Vector2(0, 0.45), Vector2(0.5, 0.45), Vector2(0.25, 0)][index]
            var crate := _panel(target, Rect2(crates_rect.position + offset * crates_rect.size, crates_rect.size * Vector2(0.5, 0.55)), Color("#9b6b3f"))
            crate.add_theme_stylebox_override("panel", _style(Color("#9b6b3f"), Color("#4d331f"), 2))
            crate.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _image(target, ship.get("cargo_image", ""), Rect2(crates_rect.position + crates_rect.size * Vector2(0.25, 0), crates_rect.size * Vector2(0.5, 0.55)))
    var can_inspect := day.can_inspect_berthed(ship)
    var marker := _button(surface, "", Rect2(target.position + Vector2(area.x - 15, 20), Vector2(128, 96)), inspect_berth.bind(slot))
    marker.accessibility_name = "驗貨"
    marker.set_drag_forwarding(Callable(), target._can_drop_data, target._drop_data)
    marker.disabled = not can_inspect
    var rice_spot_check := day.is_rice_spot_check(ship)
    marker.tooltip_text = "按下進入驗貨桌；蓋印後才可卸貨。"
    if not can_inspect:
        marker.tooltip_text = "已來不及在潮汐前完成驗貨。"
    for state in ["normal", "hover", "pressed", "focus"]:
        marker.add_theme_stylebox_override(state, _style(PAPER if state == "normal" else Color("#fff3d6"), GOLD, 3))
    marker.add_theme_stylebox_override("disabled", _style(Color("#8d8a80"), Color("#547a79"), 2))
    if ResourceLoader.exists("res://assets/art/harbour/inspect_marker.png", "Texture2D"):
        _image(marker, "res://assets/art/harbour/inspect_marker.png", Rect2(4, 2, 120, 66))
    else:
        _image(marker, "res://assets/art/icons/inspection.png", Rect2(7, 12, 42, 42))
        _text(marker, "驗貨", Rect2(49, 8, 73, 50), 24, BROWN, true)
    var inspection_action := "抽驗米袋" if rice_spot_check else "查驗貨物"
    if day.inspection_for(ship)["id"] == "day_1_pepper":
        inspection_action = "查驗胡椒袋"
    _text(marker, inspection_action if can_inspect else "已來不及", Rect2(4, 68, 120, 24), 13, BROWN, true)
    if can_inspect:
        var pulse := marker.create_tween().set_loops()
        pulse.tween_property(marker, "modulate", Color(1.15, 1.05, 0.8), 0.7)
        pulse.tween_property(marker, "modulate", Color.WHITE, 0.7)


func inspect_berth(slot: int) -> void:
    if not selected_ship.is_empty():
        var placing := selected_ship
        selected_ship = ""
        request_berth(placing, slot)
        return
    var ship := day.ship_at_berth(slot)
    if ship.is_empty() or day.closed() or not day.pending_case.is_empty() or feedback_open or notes_open or manual_open or detail_open:
        return
    if not day.can_inspect_berthed(ship):
        notice = "已來不及在潮汐前完成驗貨。"
        render()
        return
    day.inspect_berthed(ship["id"])
    if day.pending_case.is_empty():
        _inspection_missed_tide()
        return
    selected_ship = ""
    notice = ""
    _reset_desk()
    manual_topics["stamps"] = true
    _teach("inspect")
    render()


func _reset_desk() -> void:
    evidence_index = -1
    evidence_page = 0
    opened_crates.clear()
    selected_crate = 0
    viewed.clear()
    examined_sources.clear()
    desk_speaker = ""
    desk_dialogue = ""
    cited_sack = -1
    method = ""
    stamp = ""
    manual_page = 0


func _ship_token(ship: Dictionary, pos: Vector2) -> void:
    var token := ShipToken.new()
    token.ship = ship
    token.position = pos
    token.size = SHIP_SIZE
    token.name = "Ship_" + str(ship["id"])
    var too_late := day.can_request_departure(ship)
    token.accessibility_name = ship["name"] + ("，來不及卸貨" if too_late else "，拖往泊位")
    token.tooltip_text = "已來不及在離港前卸貨。" if too_late else "拖至泊位，或先選船再按泊位。"
    token.disabled = too_late
    token.mouse_default_cursor_shape = Control.CURSOR_ARROW if too_late else Control.CURSOR_DRAG
    for state in ["normal", "hover", "pressed", "focus"]:
        token.add_theme_stylebox_override(state, StyleBoxEmpty.new())
    token.pressed.connect(func() -> void:
        selected_ship = ship["id"]
        notice = ""
        render()
    )
    surface.add_child(token)
    # No card behind the hull: the actual ship is the draggable object on water.
    token.picture = _image(token, _ship_art(ship), Rect2(0, -8, 230, 144))
    var tag := _panel(token, Rect2(0, 115, 230, 49), Color(0.12, 0.27, 0.28, 0.94))
    tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
    if selected_ship == ship["id"]:
        tag.add_theme_stylebox_override("panel", _style(DARK, GOLD, 2))
    _image(tag, ship.get("cargo_image", ""), Rect2(5, 4, 30, 30))
    _text(tag, ship["name"], Rect2(42, 0, 180, 18), 15)
    _text(tag, ship.get("declared_cargo", ship["cargo"]), Rect2(42, 17, 184, 16), 12)
    var urgent: bool = int(ship["departure"]) - day.minute_of_day <= 75
    _text(tag, "%s 離港 · 卸貨 %d 分鐘" % [PortDay.clock(ship["departure"]), ship["minutes"]], Rect2(42, 32, 184, 16), 11, GOLD if urgent else MUTED)
    if too_late:
        var leave := _button(surface, "請船離港", Rect2(pos + Vector2(238, 119), Vector2(105, 40)), ask_ship_to_leave.bind(ship["id"]))
        leave.accessibility_name = "請%s離港" % ship["name"]
        leave.tooltip_text = "不收取此船稅款，盡忠職守減一分。"


func ask_ship_to_leave(ship_id: String) -> void:
    if feedback_open or manual_open or notes_open or detail_open:
        return
    if not day.request_departure(ship_id):
        return
    notice = "同僚：" + day.watch_departure_report
    selected_ship = ""
    render()


func drop_block(ship_id: String, slot: int) -> String:
    if day.closed() or not day.pending_case.is_empty() or feedback_open or notes_open or manual_open or detail_open:
        return "請先完成目前的工作。"
    if slot < 0 or slot >= PortDay.BERTH_CAPACITY:
        return "請選擇其中一個泊位。"
    if not day.ship_at_berth(slot).is_empty():
        if day.berths.size() == PortDay.BERTH_CAPACITY:
            for ship in day.awaiting_inspection():
                if day.can_inspect_berthed(ship):
                    return "兩個泊位均已佔用，請先查驗等候蓋印的船隻。"
            return FULL_BERTHS_HINT
        return "此泊位已有船隻，請使用另一泊位。"
    var ship := _waiting_ship(ship_id)
    if ship.is_empty():
        return "該船已不在錨地等候。"
    if not day.can_finish(ship, false):
        return "時間不足，無法在離港潮汐前完成卸貨。"
    return ""


func request_berth(ship_id: String, slot: int) -> void:
    var block := drop_block(ship_id, slot)
    if not block.is_empty():
        notice = block
        render()
        return
    day.dock(ship_id, slot)
    _teach("berth")
    selected_ship = ""
    notice = ""
    render()


## Direct decision used by tests and shortcuts: unload on the declaration or inspect at once.
func assign_berth(ship_id: String, slot: int, inspect: bool) -> void:
    # Revalidate at the model boundary; no selection or stale prompt can bypass it.
    var block := drop_block(ship_id, slot)
    var ship := _waiting_ship(ship_id)
    if not block.is_empty() or (inspect and not day.can_finish(ship, true)):
        notice = block if not block.is_empty() else "已來不及在潮汐前完成驗貨。"
        render()
        return
    if inspect:
        day.dock(ship_id, slot)
        inspect_berth(slot)
        return
    day.berth(ship_id, false, slot)
    _teach("berth")
    selected_ship = ""
    notice = ""
    render()


func _can_advance_harbour() -> bool:
    return not (feedback_open or manual_open or notes_open or detail_open) and day.pending_case.is_empty()


func advance(minutes: int) -> void:
    if not _can_advance_harbour():
        return
    var completed_before := day.completed
    teaching_topic = ""
    day.advance(minutes)
    notice = ""
    if not day.watch_departure_report.is_empty():
        notice = "同僚：" + day.watch_departure_report
    elif day.completed > completed_before:
        notice = "貨物已卸妥，可以安排下一艘船靠泊。"
    selected_ship = ""
    render()


func next_bell() -> void:
    advance(maxi(1, _next_bell_minute() - day.minute_of_day))


func _next_bell_minute() -> int:
    var next := int(day.scenario["end_minute"])
    for ship in day.berths:
        if not ship.get("held_at_berth", false):
            next = mini(next, int(ship["departure"]))
            if int(ship["remaining"]) > 0 and not day.awaits_watch_ruling(ship):
                next = mini(next, day.minute_of_day + int(ship["remaining"]))
    for ship in day.waiting:
        next = mini(next, int(ship["departure"]))
    var ships: Array = day.scenario["ships"]
    if day.next_ship < ships.size():
        next = mini(next, int(ships[day.next_ship]["arrival"]))
    return next


func close_watch() -> void:
    if day.all_ships_resolved():
        advance(int(day.scenario["end_minute"]) - day.minute_of_day)


func _desk() -> void:
    var inspection := day.inspection_for(day.pending_case)
    var rice_spot_check := day.is_rice_spot_check(day.pending_case)
    _panel(surface, Rect2(0, 0, 1280, 720), Color("#523b2e"))
    _image(surface, inspection.get("art", {}).get("desk", ""), Rect2(0, 0, 1280, 720))
    _header("驗貨桌  /  " + day.pending_case["name"], PortDay.clock(day.minute_of_day) + "   /   驗貨計時")
    var instruction := "逐一查驗包件、核對手冊，再選擇證據及判決印章。"
    if not manual_seen:
        if viewed.has("contents"):
            instruction = _hint_text("check_manual", "請對照手冊，核實驗貨發現。")
        else:
            instruction = _hint_text("open_cargo", "打開包件，查看內容。")
    elif _can_file_stamp():
        instruction = "按下印章旁的「蓋印：%s」提交判決。" % STAMPS[stamp]
    elif not stamp.is_empty() or method.is_empty():
        var can_cite := PortDay.CITATION_METHODS.any(func(choice: Dictionary) -> bool: return _can_cite(choice["id"], selected_crate))
        instruction = "可選擇已查驗的證據引用。" if can_cite else "請先查驗，再選擇要引用的證據。"
        if stamp.is_empty():
            instruction += "也可不引用證據，按申報放行。"
    else:
        instruction = "選擇印章，再按旁邊的蓋印按鈕。"
    if rice_spot_check and stamp.is_empty() and not manual_seen:
        instruction = "可抽驗任一米袋。請預留卸貨時間，蓋印後才開始卸貨。"
    if not day.watch_rice_report.is_empty():
        instruction = day.watch_rice_report
    if day.inspection_would_miss_tide(CREW_MINUTES):
        instruction = "同僚：離港潮將至，再花五分鐘查驗便來不及蓋印。"
    elif day.minute_of_day > day.latest_unloading_start(day.pending_case):
        instruction = "同僚：現在蓋印也來不及在潮汐前卸妥。"
    _hint(instruction)
    # Physical tools live on the left; the declaration and findings share the desk.
    _panel(surface, Rect2(16, 151, 284, 552), PAPER)
    var tools_caption := "左鍵開封 ＋%d 分鐘 ／ 右鍵察看袋外" if rice_spot_check else "每開一件 ＋%d 分鐘"
    _text(surface, tools_caption % inspection["minutes_per_package"], Rect2(28, 155, 260, 30), 14 if rice_spot_check else 16, BROWN)
    _cargo_crates(inspection)
    var exterior_tool := "過磅" if inspection["id"] == "case_003" else "查驗封印與過磅"
    var tool_y := 440 if rice_spot_check else 377
    _desk_tool(surface, exterior_tool, Rect2(28, tool_y, 260, 34), show_evidence.bind(1), _source_cost("1", EXTERIOR_MINUTES))
    _desk_tool(surface, "詢問船員", Rect2(28, tool_y + 39, 260, 34), show_evidence.bind(2), _source_cost("2", CREW_MINUTES))
    var manual_y := tool_y + 81
    var manual_height := 92 if rice_spot_check else 151
    var manual := _button(surface, "", Rect2(28, manual_y, 260, manual_height), open_manual)
    manual.accessibility_name = MANUAL_TITLE
    _image(manual, "res://assets/inspection/manual_open.png", Rect2(5, 2, 250, manual_height - 25))
    _text(manual, MANUAL_TITLE + "\n", Rect2(10, 0, 240, manual_height - 23), 16, BROWN, true)
    _text(manual, "按下翻閱規則", Rect2(10, manual_height - 26, 240, 24), 14, GOLD, true)
    _unloading_progress()
    _declaration(inspection)
    _findings(inspection)
    _stamp_rack(inspection)


func _unloading_progress() -> void:
    var tide := int(day.pending_case["departure"])
    var latest := day.latest_unloading_start(day.pending_case)
    var timing_color := Color("#9b3529") if day.minute_of_day >= latest else BROWN
    _text(surface, "尚未卸貨 · 卸貨需 %d 分鐘" % day.pending_case["remaining"], Rect2(28, 625, 260, 23), 16, BROWN)
    _text(surface, "最遲 %s 蓋印才及時卸妥" % PortDay.clock(latest), Rect2(28, 647, 260, 23), 15, timing_color)
    _text(surface, "離港潮 %s" % PortDay.clock(tide), Rect2(28, 670, 260, 23), 14, BROWN)


func _cargo_crates(inspection: Dictionary) -> void:
    var rice_spot_check := day.is_rice_spot_check(day.pending_case)
    var uses_sacks: bool = rice_spot_check or inspection["id"] == "day_1_pepper"
    var names: Array = inspection["sacks"].map(func(sack: Dictionary) -> String: return sack["label"]) if rice_spot_check else CRATE_NAMES[inspection["id"]]
    var columns := 6 if rice_spot_check else names.size()
    var pitch := 264.0 / columns
    for index in names.size():
        var opened := opened_crates.has(index)
        var row := floori(float(index) / columns)
        var height := 56 if rice_spot_check else 171
        var button := _button(surface, "", Rect2(28 + (index % columns) * pitch, 187 + row * 62, pitch - 4, height), open_crate.bind(index))
        _style_paper_button(button)
        if evidence_index == 3 and selected_crate == index:
            button.add_theme_stylebox_override("normal", _style(Color("#dfccac"), GOLD, 3))
        button.accessibility_name = ("查看" if opened else "開封") + names[index]
        var picture = SackPicture.new() if uses_sacks else CratePicture.new()
        picture.position = Vector2((pitch - 78) * 0.5, 17)
        picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
        picture.opened = opened
        if rice_spot_check:
            picture.paint = rice_sack_paint.get(opened)
            picture.position = Vector2(8, 5)
            picture.scale = Vector2(0.53, 0.53)
        elif uses_sacks:
            if not opened:
                picture.paint = _texture(DESK_ART + "pepper_sack_closed.png")
            picture.scale = Vector2(0.85, 0.85)
            picture.position.x = (pitch - 40) * 0.5
        button.tooltip_text = names[index] + (" · 按下細看" if opened else " · 開封 ＋%d 分鐘" % inspection["minutes_per_package"])
        button.add_child(picture)
        if rice_spot_check:
            button.tooltip_text += " · 右鍵察看袋外" + (" ＋1 分鐘" if _source_cost(_sack_exterior_source(index), 1) else "")
            button.gui_input.connect(_sack_exterior_input.bind(button, index))
            _text(button, str(index + 1), Rect2(0, 36, pitch - 4, 20), 13, BROWN, true)
        else:
            _text(button, names[index], Rect2(2, 90, pitch - 8, 39), 15, BROWN, true)
            _text(button, "已開封" if opened else "按下開封", Rect2(2, 131, pitch - 8, 28), 14, BROWN, true)


func _declaration(inspection: Dictionary) -> void:
    var booth := _panel(surface, Rect2(318, 151, 399, 187), Color("#203d3d"))
    var copy: Dictionary = short_copy.get("cases", {}).get(inspection["id"], {})
    var portrait: String = copy.get("speaker_id", "")
    var portrait_path := DESK_ART + "captain_generic.png" if portrait.is_empty() else "res://assets/art/portraits/%s.png" % portrait
    var picture := _image(booth, portrait_path, Rect2(10, 8, 122, 157))
    if picture.texture == null:
        picture.texture = _texture(DESK_ART + "captain_generic.png")
    if picture.texture == null:
        var bust := CaptainBust.new()
        bust.position = Vector2(10, 29)
        bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
        booth.add_child(bust)
    var tail := Polygon2D.new()
    tail.polygon = PackedVector2Array([Vector2(144, 70), Vector2(127, 85), Vector2(144, 87)])
    tail.color = PAPER
    booth.add_child(tail)
    var bubble := _panel(booth, Rect2(144, 10, 242, 125), PAPER)
    bubble.name = "CaptainSpeechBubble"
    _text(bubble, desk_speaker if not desk_speaker.is_empty() else "船長", Rect2(10, 3, 222, 23), 14, BROWN)
    _reading(bubble, desk_dialogue if not desk_dialogue.is_empty() else "大人，這是本船的貨單。", Rect2(10, 31, 222, 88), BROWN, 16)
    var counter := _panel(booth, Rect2(0, 142, 399, 45), Color("#583c2b"))
    _desk_tool(counter, "聽取船長陳述", Rect2(10, 3, 379, 38), hear_captain, _source_cost("captain", CAPTAIN_MINUTES))

    var declared: Dictionary = inspection["evidence"][0]
    var paper := _button(surface, "", Rect2(318, 351, 399, 170), show_evidence.bind(0, true))
    _style_paper_button(paper)
    paper.accessibility_name = "查閱完整貨單"
    var cost := _source_cost("0", DOCUMENT_MINUTES)
    paper.tooltip_text = "查閱完整貨單" if cost == 0 else "查閱完整貨單 ＋%d 分鐘" % cost
    var scroll := _image(paper, DESK_ART + "manifest_scroll.png", Rect2(7, 11, 120, 145))
    if scroll.texture == null:
        var sheet := _panel(paper, Rect2(29, 26, 75, 113), Color("#fff0cd"))
        sheet.rotation = -0.1
        sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
        for row in 4:
            var rule := _panel(sheet, Rect2(11, 24 + 13 * row, 53, 1), BROWN)
            rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _text(paper, "申報貨單", Rect2(132, 9, 252, 27), 15, BROWN)
    _text(paper, declared["title"], Rect2(132, 33, 252, 42), 22, BROWN)
    var ship := day.pending_case
    var cargo := "申報貨物：%s" % ship.get("declared_cargo", ship["cargo"])
    _text(paper, cargo, Rect2(132, 77, 252, 35), 16, BROWN)
    if inspection["id"] in SAMPLED_CARGO:
        _text(paper, "驗貨桌只列出抽驗包件。", Rect2(132, 110, 252, 26), 14, BROWN)
    elif inspection["id"] == "case_003":
        _text(paper, "七籃分作兩組查驗。", Rect2(132, 110, 252, 26), 14, BROWN)
    _text(paper, paper.tooltip_text, Rect2(132, 136, 252, 27), 15, BROWN)


func _findings(inspection: Dictionary) -> void:
    var panel := _panel(surface, Rect2(740, 161, 512, 360), PAPER)
    if evidence_index < 0:
        _text(panel, "尚未查驗", Rect2(18, 12, 476, 50), 22, BROWN)
        return
    if evidence_index == 3:
        _crate_findings(panel, inspection)
        return
    if evidence_index == 2:
        _text(panel, "船員證詞", Rect2(18, 12, 476, 50), 22, BROWN)
        _text(panel, "請聽取櫃臺前的船員陳述。", Rect2(18, 74, 476, 42), 18, BROWN)
        if not _short_evidence(inspection, inspection["evidence"][2]).is_empty():
            _desk_tool(panel, "聽取完整證詞", Rect2(18, 312, 476, 34), show_evidence.bind(2, true), _source_cost(_source_key(2, true), DOCUMENT_MINUTES))
        return
    var evidence: Dictionary = inspection["evidence"][evidence_index]
    _text(panel, evidence["title"], Rect2(18, 12, 476, 50), 22, BROWN)
    var evidence_text := str(evidence["text"])
    var paragraphs := evidence_text.split("\n\n", false)
    evidence_page = clampi(evidence_page, 0, paragraphs.size() - 1)
    var short_line := _short_evidence(inspection, evidence)
    var has_art := _has_evidence_art(evidence) and (evidence_page == 0 or not short_line.is_empty())
    if has_art:
        _image(panel, evidence["image"], Rect2(17, 65, 478, 135))
    _reading(panel, short_line if not short_line.is_empty() else paragraphs[evidence_page], Rect2(18, 205 if has_art else 74, 476, 96 if has_art else 227), BROWN, 18)
    if short_line.is_empty():
        _button(panel, "<", Rect2(18, 312, 55, 34), _evidence_turn.bind(-1)).disabled = evidence_page == 0
        _text(panel, "%d / %d" % [evidence_page + 1, paragraphs.size()], Rect2(90, 312, 320, 34), 16, BROWN, true)
        _button(panel, ">", Rect2(439, 312, 55, 34), _evidence_turn.bind(1)).disabled = evidence_page == paragraphs.size() - 1
    else:
        _desk_tool(panel, "查看完整證據", Rect2(18, 312, 476, 34), show_evidence.bind(evidence_index, true), _source_cost(_source_key(evidence_index, true), DOCUMENT_MINUTES))


func _crate_findings(panel: Control, inspection: Dictionary) -> void:
    var title := _package_title(inspection, selected_crate)
    var body := _package_finding(inspection, selected_crate)
    _text(panel, title, Rect2(18, 12, 476, 50), 22, BROWN)
    var has_art := _package_plate(panel, inspection, selected_crate, Rect2(17, 65, 478, 135))
    _reading(panel, body, Rect2(18, 205 if has_art else 74, 476, 96 if has_art else 227), BROWN, 18)
    _button(panel, "查看完整證據", Rect2(18, 312, 476, 34), _show_package_detail.bind(inspection, selected_crate))


func _package_title(inspection: Dictionary, index: int) -> String:
    return inspection["sacks"][index]["label"] if inspection.has("sacks") else CRATE_NAMES[inspection["id"]][index]


func _package_finding(inspection: Dictionary, index: int) -> String:
    if inspection.has("sacks"):
        return inspection["sacks"][index]["finding"]
    var case_id: String = inspection["id"]
    var evidence: Dictionary = inspection["evidence"][3]
    var findings := str(evidence["text"]).split("\n\n", false)
    match case_id:
        "case_001":
            # The captain's reply belongs with the jar that prompted it, not the silk.
            findings[1] += "\n\n" + findings[3].replace("他沉默許久，才要求把此事交由天猛公親自裁決。", "他沉默許久，沒有回答。")
        "case_003":
            findings = findings[0].split("他們再", false, 1)
            var weighing := findings[1].split("，", false, 1)
            findings[1] = "搬運工" + weighing[0] + "。"
            if _all_packages_open(case_id):
                findings[index] += "\n\n全批錫錠：" + weighing[1]
        "case_004":
            findings[2] += "\n\n" + findings[3]
    return findings[index]


func _package_plate(panel: Control, inspection: Dictionary, index: int, rect: Rect2) -> bool:
    if inspection["id"] != "case_001" or index >= 2:
        return false
    var evidence: Dictionary = inspection["evidence"][3]
    if _has_evidence_art(evidence):
        var picture := _image(panel, evidence["image"], rect)
        var crop := AtlasTexture.new()
        crop.atlas = picture.texture
        var half_width := picture.texture.get_width() / 2.0
        crop.region = Rect2(index * half_width, 0, half_width, picture.texture.get_height())
        crop.filter_clip = true
        picture.texture = crop
        return true
    return false


func _sack_exterior_input(event: InputEvent, button: Button, index: int) -> void:
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and not button.disabled:
        button.accept_event()
        inspect_sack_exterior(index)


func _sack_exterior_source(index: int) -> String:
    return "sack_exterior_%d" % index


func inspect_sack_exterior(index: int) -> void:
    if not day.is_rice_spot_check(day.pending_case):
        return
    var sacks: Array = day.inspection_for(day.pending_case)["sacks"]
    if index < 0 or index >= sacks.size() or not _examine_source(_sack_exterior_source(index), 1):
        return
    _open_detail(sacks[index]["label"] + " · 袋外", "察看袋面及袋底。引用貨物證據前，仍須開封查驗。", "返回驗貨桌", index, true)


func open_crate(index: int) -> void:
    if day.pending_case.is_empty() or manual_open or detail_open:
        return
    var inspection := day.inspection_for(day.pending_case)
    var rice_spot_check := day.is_rice_spot_check(day.pending_case)
    var count: int = inspection["sacks"].size() if rice_spot_check else CRATE_NAMES[inspection["id"]].size()
    if index < 0 or index >= count:
        return
    if opened_crates.has(index):
        selected_crate = index
        evidence_index = 3
        _show_package_detail(inspection, index)
        return
    if rice_spot_check:
        day.open_rice_sack(index)
    else:
        day.spend_inspection_time(int(inspection["minutes_per_package"]))
    if day.pending_case.is_empty():
        _inspection_missed_tide()
        return
    opened_crates[index] = true
    match inspection["id"]:
        "day_1_rice":
            manual_topics["rice"] = true
        "case_001":
            if index < 2:
                manual_topics["weights"] = true
        "case_002":
            manual_topics["weights"] = true
        "case_003":
            if _all_packages_open(inspection["id"]):
                manual_topics["weights"] = true
    selected_crate = index
    evidence_index = 3
    viewed["contents"] = true
    render()


func _short_evidence(inspection: Dictionary, evidence: Dictionary) -> String:
    return short_copy.get("cases", {}).get(inspection["id"], {}).get("evidence", {}).get(evidence["id"], "")


func _has_evidence_art(evidence: Dictionary) -> bool:
    return evidence.has("image") and ResourceLoader.exists(evidence["image"], "Texture2D")


func _desk_tool(parent: Control, caption: String, rect: Rect2, action: Callable, minutes: int) -> void:
    var button := _button(parent, "", rect, action)
    button.accessibility_name = caption
    _text(button, caption, Rect2(9, 0, rect.size.x - 90, rect.size.y), 16)
    if minutes > 0:
        _text(button, "＋%d 分鐘" % minutes, Rect2(rect.size.x - 81, 0, 76, rect.size.y), 13, GOLD, true)


func _source_cost(source: String, minutes: int) -> int:
    return 0 if examined_sources.has(source) else minutes


func _source_key(index: int, full: bool) -> String:
    return "%d_full" % index if full and index != 0 else str(index)


func _examine_source(source: String, minutes: int) -> bool:
    if day.pending_case.is_empty() or manual_open or detail_open:
        return false
    if not examined_sources.has(source):
        day.spend_inspection_time(minutes)
        if day.pending_case.is_empty():
            _inspection_missed_tide()
            return false
        examined_sources[source] = true
    return true


func _inspection_missed_tide() -> void:
    teaching_topic = ""
    notice = "同僚：" + day.watch_departure_report
    render()


func hear_captain() -> void:
    if _examine_source("captain", CAPTAIN_MINUTES):
        manual_topics["testimony"] = true
        var inspection := day.inspection_for(day.pending_case)
        desk_speaker = "船長"
        desk_dialogue = "大人，本船的貨物均列在貨單上，請查閱。"
        if inspection["id"] in ["day_1_rice", "day_1_pepper"]:
            desk_dialogue = inspection["subtitle"]
        elif inspection["id"] == "case_001":
            desk_dialogue = short_copy.get("cases", {}).get(inspection["id"], {}).get("line", desk_dialogue)
        render()


func show_evidence(index: int, full := false) -> void:
    if index < 0 or index > 2:
        return
    var minutes: int = DOCUMENT_MINUTES if full else [DOCUMENT_MINUTES, EXTERIOR_MINUTES, CREW_MINUTES][index]
    if not _examine_source(_source_key(index, full), minutes):
        return
    var inspection := day.inspection_for(day.pending_case)
    var evidence: Dictionary = inspection["evidence"][index]
    evidence_index = index
    evidence_page = 0
    match evidence_index:
        0: viewed["manifest"] = true
        1:
            viewed["measurements"] = true
            manual_topics["weights"] = true
            var shows_seal_plate: bool = inspection["id"] == "case_001" and _has_evidence_art(evidence)
            if inspection["id"] != "case_003" and (full or shows_seal_plate or _short_evidence(inspection, evidence).is_empty()):
                viewed["marks"] = true
                manual_topics["seals"] = true
                if not day.is_rice_spot_check(day.pending_case) and inspection["id"] != "day_1_pepper":
                    manual_topics["marks"] = true
        2:
            viewed["testimony"] = true
            manual_topics["testimony"] = true
            desk_speaker = "船員"
            var preview := _short_evidence(inspection, evidence)
            desk_dialogue = evidence["text"] if full or preview.is_empty() else preview
    if full and index != 2:
        show_detail(evidence["title"], evidence["text"])
    else:
        render()


func _evidence_turn(direction: int) -> void:
    evidence_page += direction
    render()


func show_detail(title: String, body: String, close_caption := "返回驗貨桌") -> void:
    _open_detail(title, body, close_caption, -1)


func _show_package_detail(inspection: Dictionary, index: int) -> void:
    _open_detail(_package_title(inspection, index), _package_finding(inspection, index), "返回驗貨桌", index)


func _open_detail(title: String, body: String, close_caption: String, package: int, exterior := false) -> void:
    detail_title = title
    detail_text = body
    detail_close_caption = close_caption
    detail_package = package
    detail_exterior = exterior
    detail_open = true
    render()


func _detail() -> void:
    _disable_background_controls()
    var panel := _modal(Rect2(230, 145, 820, 510), PAPER)
    _text(panel, detail_title, Rect2(26, 18, 768, 56), 26, BROWN)
    if detail_package >= 0:
        var inspection := day.inspection_for(day.pending_case)
        if detail_exterior:
            var sack: Dictionary = inspection["sacks"][detail_package]
            _sack_exterior_plate(panel, sack.get("wet", false) or sack.get("stained", false))
        else:
            _detail_plate(panel, inspection, detail_package)
        _reading(panel, detail_text, Rect2(26, 353, 768, 82), BROWN, 18)
    else:
        _reading(panel, detail_text, Rect2(26, 87, 768, 330), BROWN, 21)
    var close := _button(panel, detail_close_caption, Rect2(255, 446, 310, 43), func() -> void:
        detail_open = false
        render()
    )
    close.grab_focus()


func _sack_exterior_plate(panel: Control, stained: bool) -> void:
    var area := Rect2(278, 76, 264, 264)
    var path := DESK_ART + ("rice_sack_exterior_wet.png" if stained else "rice_sack_exterior_dry.png")
    if _image(panel, path, area).texture != null:
        return
    var well := _panel(panel, area, Color("#664b38"))
    var sack := SackPicture.new()
    sack.name = "SackExteriorFallback"
    sack.exterior_stain = stained
    sack.position = Vector2(41, 8)
    sack.scale = Vector2(4.3, 4.3)
    sack.mouse_filter = Control.MOUSE_FILTER_IGNORE
    well.add_child(sack)


func _detail_plate(panel: Control, inspection: Dictionary, index: int) -> void:
    var area := Rect2(154, 76, 512, 256)
    if inspection.has("sacks"):
        var wet: bool = inspection["sacks"][index].get("wet", false)
        var path := DESK_ART + ("rice_detail_wet.png" if wet else "rice_detail_dry.png")
        var plate := _image(panel, path, area)
        if plate.texture == null:
            var illustration := RiceCloseup.new()
            illustration.name = "RiceCloseup"
            illustration.wet = wet
            illustration.position = area.position
            illustration.scale = area.size / Vector2(640, 320)
            illustration.mouse_filter = Control.MOUSE_FILTER_IGNORE
            panel.add_child(illustration)
    elif not _package_plate(panel, inspection, index, area):
        var pepper: bool = inspection["id"] == "day_1_pepper"
        if pepper and _image(panel, DESK_ART + "pepper_detail.png", area).texture != null:
            return
        var well := _panel(panel, area, Color("#664b38"))
        well.name = "CargoCloseupFallback"
        var cargo = SackPicture.new() if pepper else CratePicture.new()
        cargo.opened = true
        cargo.position = Vector2(175, 23) if pepper else Vector2(120, 0)
        cargo.scale = Vector2(4, 4)
        cargo.mouse_filter = Control.MOUSE_FILTER_IGNORE
        well.add_child(cargo)


func _disable_background_controls() -> void:
    for control: Control in surface.find_children("*", "Control", true, false):
        control.focus_mode = Control.FOCUS_NONE
        if control is BaseButton:
            control.disabled = true


func _teach(topic: String) -> void:
    teaching_topic = ""
    if not teaching_skipped and not taught.has(topic):
        taught[topic] = true
        teaching_topic = topic


func _skip_teaching() -> void:
    teaching_skipped = true
    teaching_topic = ""
    render()


func _stamp_rack(inspection: Dictionary) -> void:
    _panel(surface, Rect2(318, 535, 934, 168), DARK)
    var citation_caption := "引用已核實的證據"
    if cited_sack >= 0:
        citation_caption += "  ／  已引用：%s" % inspection["sacks"][cited_sack]["label"]
    _text(surface, citation_caption, Rect2(334, 542, 400, 26), 14, GOLD)
    for index in PortDay.CITATION_METHODS.size():
        var id: String = PortDay.CITATION_METHODS[index]["id"]
        var button := _button(surface, METHODS[index], Rect2(334 + index * 181, 574, 170, 35), choose_method.bind(id))
        button.disabled = not _can_cite(id, selected_crate)
        button.tooltip_text = METHOD_TITLES[id] if not button.disabled else "尚未查驗"
        if id == "contents" and day.is_rice_spot_check(day.pending_case) and opened_crates.has(selected_crate):
            button.tooltip_text = "引用%s的貨物查驗結果" % inspection["sacks"][selected_crate]["label"]
        elif id == "contents" and not button.disabled:
            button.tooltip_text = "引用已開封包件的查驗結果"
        if _citation_selected(id, _citation_sack(id)):
            button.tooltip_text = "取消引用"
            button.add_theme_stylebox_override("normal", _style(Color("#346052"), GOLD, 2))
    var ordered_rulings: Array[String] = []
    for id in STAMPS:
        if inspection["rulings"].any(func(r: Dictionary) -> bool: return r["id"] == id):
            ordered_rulings.append(id)
    for index in ordered_rulings.size():
        var id: String = ordered_rulings[index]
        var button := _button(surface, "", Rect2(334 + index * 176, 620, 166, 51), choose_stamp.bind(id))
        _style_paper_button(button)
        button.accessibility_name = STAMPS[id]
        button.tooltip_text = CORRECTION_HELP if id == "minor_fault" else STAMPS[id]
        if stamp == id:
            button.add_theme_stylebox_override("normal", _style(Color("#dfccac"), GOLD, 3))
        var picture := _image(button, "res://assets/inspection/%s.png" % STAMP_ART[id], Rect2(7, 2, 65, 47))
        if id == "minor_fault" and picture.texture == null:
            _correction_stamp(button)
        _text(button, STAMPS[id], Rect2(68, 2, 89, 47), 22, BROWN, true)
    if "minor_fault" in ordered_rulings:
        _text(surface, CORRECTION_HELP, Rect2(334, 675, 690, 22), 15, INK)
    var block := _stamp_block()
    var confirm := _button(surface, "蓋印：" + STAMPS[stamp] if block.is_empty() else block, Rect2(1040, 620, 196, 51), apply_stamp)
    confirm.accessibility_name = "確認蓋印"
    confirm.disabled = not block.is_empty()
    confirm.tooltip_text = block if confirm.disabled else "確認並記錄判決。"
    confirm.add_theme_stylebox_override("normal", _style(GOLD, GOLD, 2))
    confirm.add_theme_stylebox_override("hover", _style(GOLD.lightened(0.15), GOLD, 2))
    confirm.add_theme_stylebox_override("pressed", _style(GOLD.darkened(0.12), GOLD, 2))
    confirm.add_theme_color_override("font_color", BROWN)
    confirm.add_theme_color_override("font_hover_color", BROWN)
    confirm.add_theme_color_override("font_pressed_color", BROWN)
    confirm.add_theme_color_override("font_focus_color", BROWN)


func _correction_stamp(button: Button) -> void:
    var ink := Color("#4a647f")
    var seal := _panel(button, Rect2(17, 9, 46, 33), Color.TRANSPARENT)
    seal.name = "CorrectionStampFallback"
    seal.rotation = -0.12
    seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
    seal.add_theme_stylebox_override("panel", _style(Color.TRANSPARENT, ink, 2))
    var inset := _panel(seal, Rect2(4, 4, 38, 25), Color.TRANSPARENT)
    inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
    inset.add_theme_stylebox_override("panel", _style(Color.TRANSPARENT, ink, 1))
    _text(inset, "更正", Rect2(0, 0, 38, 25), 14, ink, true)


func _can_cite(id: String, sack: int) -> bool:
    return viewed.has(id) and (id != "contents" or not day.is_rice_spot_check(day.pending_case) or opened_crates.has(sack))


func _all_packages_open(case_id: String) -> bool:
    return opened_crates.size() == CRATE_NAMES[case_id].size()


func _cargo_proof_uncovered(case_id: String) -> bool:
    return CARGO_PROOF_PACKAGES.has(case_id) and CARGO_PROOF_PACKAGES[case_id].all(func(index: int) -> bool: return opened_crates.has(index))


func _citation_sack(id: String) -> int:
    return selected_crate if id == "contents" and day.is_rice_spot_check(day.pending_case) else -1


func _citation_selected(id: String, sack: int) -> bool:
    return method == id and cited_sack == sack


func choose_method(id: String) -> void:
    if not day.pending_case.is_empty() and _can_cite(id, selected_crate) and not manual_open and not detail_open:
        var sack := _citation_sack(id)
        if _citation_selected(id, sack):
            cited_sack = -1
            method = ""
        else:
            cited_sack = sack
            method = id
        render()


func choose_stamp(id: String) -> void:
    if not manual_open and not detail_open and not day.pending_case.is_empty() and day.inspection_for(day.pending_case)["rulings"].any(func(r: Dictionary) -> bool: return r["id"] == id):
        stamp = id
        render()


func _can_file_stamp() -> bool:
    return _stamp_block().is_empty()


func _stamp_block() -> String:
    if stamp.is_empty():
        return "尚未選擇印章"
    if not manual_seen:
        return "請先翻閱驗貨手冊"
    if not (stamp == "clear" if method.is_empty() else _can_cite(method, cited_sack)):
        return "請引用已查驗的證據"
    return ""


func apply_stamp() -> void:
    if day.pending_case.is_empty() or not _can_file_stamp() or manual_open or detail_open:
        return
    var inspection := day.inspection_for(day.pending_case)
    var truth: Dictionary = inspection.get("hidden_truth", {})
    var rice_spot_check := day.is_rice_spot_check(day.pending_case)
    var ruling_matches: bool = stamp == truth.get("ruling_id")
    var evidence_uncovered: bool = rice_spot_check or method != "contents" or _cargo_proof_uncovered(inspection["id"])
    var evidence_matches: bool = not rice_spot_check and evidence_uncovered and method in day._citation_methods(truth)
    day.rule_with_method(stamp, method, cited_sack, evidence_uncovered)
    # The model's legacy diagnostic scaffolding is English; the played desk is not.
    last_feedback = day.ruling_note if rice_spot_check or (ruling_matches and evidence_matches) else day.ruling_note.split("\n\n")[0]
    if not rice_spot_check and method.is_empty():
        last_feedback = "已按申報放行，未引用驗貨證據。"
    elif not rice_spot_check and not (ruling_matches and evidence_matches):
        var diagnosis := "判決與引用的證據均不正確。"
        if ruling_matches:
            diagnosis = "判決正確，但引用的證據不足以支持。"
        elif evidence_matches:
            diagnosis = "證據切合案情，但判決不正確。"
        var explanation: String = truth.get("feedback_by_method", {}).get(method, "")
        last_feedback += "\n\n" + diagnosis + "\n正確判決：應蓋「%s」" % STAMPS[truth["ruling_id"]]
        if not explanation.is_empty():
            last_feedback += "\n" + explanation
    inspections_filed += 1
    _teach("stamp")
    feedback_open = true
    render()


func open_manual() -> void:
    if day.pending_case.is_empty() or manual_open or detail_open:
        return
    manual_seen = true
    manual_open = true
    render()


func manual_pages() -> Array:
    var pages: Array = short_copy.get("manual", {}).get("pages", [])
    return pages.filter(func(page: Dictionary) -> bool: return manual_topics.has(page["topic"]))


func _manual() -> void:
    var book := _modal(Rect2(170, 145, 940, 510), PAPER)
    _text(book, MANUAL_TITLE, Rect2(28, 18, 500, 35), 25, BROWN)
    _button(book, "合上手冊", Rect2(759, 17, 155, 36), func() -> void:
        manual_open = false
        render()
    )
    var pages := manual_pages()
    if pages.is_empty():
        return
    manual_page = clampi(manual_page, 0, pages.size() - 1)
    var tab_width := 880.0 / pages.size()
    for index in pages.size():
        var tab := _button(book, pages[index]["title"], Rect2(30 + index * tab_width, 66, tab_width - 10, 40), _manual_tab.bind(index))
        if index != manual_page:
            _style_paper_button(tab)
            tab.add_theme_color_override("font_color", BROWN)
            tab.add_theme_color_override("font_hover_color", BROWN)
    var page: Dictionary = pages[manual_page]
    var diagram := _panel(book, Rect2(30, 127, 880, 292), PAPER.darkened(0.035))
    diagram.name = "ManualDiagram"
    _manual_art(diagram, page["topic"])
    var captions: Array = page["captions"]
    var column := 880.0 / captions.size()
    for index in captions.size():
        _text(diagram, captions[index], Rect2(index * column + 9, 203, column - 18, 75), 17, BROWN, true)
    _text(book, "\n".join(PackedStringArray(page["lines"])), Rect2(30, 428, 880, 60), 19, BROWN, true)


func _manual_art(diagram: Control, topic: String) -> void:
    if topic == "stamps":
        var index := 0
        for id in STAMP_ART:
            _image(diagram, "res://assets/inspection/%s.png" % STAMP_ART[id], Rect2(44 + 220 * index, 24, 132, 152))
            index += 1
    elif topic == "seals":
        for index in MANUAL_SEALS.size():
            _image(diagram, "res://assets/inspection/seal_clay_%s.png" % MANUAL_SEALS[index], Rect2(44 + 220 * index, 24, 132, 152))
    else:
        _manual_plate(diagram, MANUAL_ART % topic, MANUAL_SKETCH % topic)


func _manual_plate(diagram: Control, painted_path: String, sketch_path: String) -> TextureRect:
    var path := painted_path if ResourceLoader.exists(painted_path, "Texture2D") else sketch_path
    return _image(diagram, path, Rect2(0, 0, 880, 200))


func _manual_tab(index: int) -> void:
    manual_page = index
    render()


func _notes() -> void:
    var panel := _modal(Rect2(240, 180, 800, 350), PAPER)
    _text(panel, "晨間港務記事", Rect2(26, 20, 748, 40), 27, BROWN)
    var body: String = day.scenario["briefing"]
    for briefing in day.briefings:
        if briefing["id"] == notes_id:
            body = briefing["body"]
            break
    _reading(panel, body, Rect2(26, 75, 748, 185), BROWN, 22)
    _button(panel, "返回港口", Rect2(245, 284, 310, 43), func() -> void:
        notes_open = false
        render()
    )


func _feedback() -> void:
    var panel := _modal(Rect2(270, 171, 740, 400), PAPER)
    _text(panel, "判決已記錄  /  " + STAMPS.get(stamp, ""), Rect2(27, 21, 686, 42), 26, BROWN)
    var teaching := teaching_topic == "stamp"
    _reading(panel, last_feedback, Rect2(27, 86, 686, 182 if teaching else 220), BROWN, 21)
    if teaching:
        _text(panel, "同僚：" + TEACHING["stamp"], Rect2(27, 270, 555, 52), 16, BROWN)
        _button(panel, "不必再教", Rect2(605, 277, 108, 38), _skip_teaching)
    _button(panel, "返回港口", Rect2(215, 332, 310, 45), func() -> void:
        feedback_open = false
        teaching_topic = ""
        notice = "判決已記錄，請繼續安排港口船隻。"
        render()
    )


func _closing() -> void:
    _image(surface, day.scenario["art"]["backdrop"], Rect2(0, 0, 1280, 720))
    _header("首次值勤結束", "第一日  /  17:00")
    var panel := _panel(surface, Rect2(220, 173, 840, 408), DARK)
    _text(panel, _hint_text("day_end", "收港鐘聲響遍馬六甲。"), Rect2(30, 27, 780, 55), 28, GOLD, true)
    _text(panel, "已完成首次值勤。您可重新安排靠泊次序，或改變抽驗策略。", Rect2(30, 105, 780, 100), 21, INK, true)
    _button(panel, "重玩第一日", Rect2(260, 323, 320, 55), restart)
    _panel(surface, Rect2(280, 609, 720, 44), PAPER)
    _text(surface, "目前僅開放第一日，其餘日程與官署事務暫停。", Rect2(290, 615, 700, 32), 17, BROWN, true)


func _waiting_ship(id: String) -> Dictionary:
    for ship in day.waiting:
        if ship["id"] == id:
            return ship
    return {}


func _ship_art(ship: Dictionary) -> String:
    var named := "res://assets/art/ships/%s.png" % ship["id"]
    return named if ResourceLoader.exists(named) else str(ship.get("image", ""))


func _hint_text(id: String, fallback: String) -> String:
    return str(hints.get(id, fallback))


func _header(title: String, clock: String) -> void:
    _panel(surface, Rect2(0, 0, 1280, 77), DARK)
    _text(surface, "港務長   /   馬六甲 一五一一年", Rect2(26, 8, 800, 22), 13, GOLD)
    _text(surface, title, Rect2(26, 32, 900, 38), 26)
    _text(surface, "國庫  %d" % day.duty, Rect2(428, 27, 140, 36), 20, GOLD, true)
    _text(surface, "存糧  %d 袋" % day.watch_stock, Rect2(576, 27, 156, 36), 20, GOLD, true)
    var duty_body := DUTY_HELP
    if not day.watch_duty_changes.is_empty():
        var breakdown := "\n".join(day.watch_duty_changes)
        duty_body = "本次分數變動\n" + breakdown + "\n\n" + duty_body
        var recap := "　／　".join(day.watch_duty_changes)
        if day.watch_duty_changes.size() > 2:
            recap = "盡忠職守有 %d 項變動，請按「說明」查看明細。" % day.watch_duty_changes.size()
        _text(surface, recap, Rect2(420, 4, 832, 22), 14, GOLD)
    var duty_help := _button(surface, "", Rect2(737, 27, 183, 36), show_detail.bind("盡忠職守", duty_body, "關閉說明"))
    duty_help.tooltip_text = "\n".join(day.watch_duty_changes)
    duty_help.accessibility_name = "盡忠職守說明"
    _text(duty_help, "盡忠職守  %d" % day.watch_score, Rect2(4, 0, 126, 36), 20, GOLD, true)
    _text(duty_help, "說明", Rect2(129, 0, 46, 36), 14, INK, true)
    _text(surface, clock, Rect2(926, 27, 326, 36), 19, GOLD, true)


func _hint(caption: String) -> void:
    var panel := _panel(surface, Rect2(24, 90, 1232, 51), Color("#254a49"))
    if teaching_topic.is_empty() or feedback_open or manual_open or notes_open or detail_open:
        _text(panel, caption, Rect2(17, 8, 1198, 35), 22, GOLD)
    else:
        _text(panel, "同僚：" + TEACHING[teaching_topic], Rect2(17, 1, 1070, 25), 17, INK)
        _text(panel, caption, Rect2(17, 25, 1070, 24), 17, GOLD)
        _button(panel, "不必再教", Rect2(1107, 7, 108, 37), _skip_teaching)


func _modal(rect: Rect2, fill := DARK) -> Panel:
    var shade := ColorRect.new()
    shade.color = Color(0.01, 0.04, 0.05, 0.77)
    shade.size = Vector2(1280, 720)
    surface.add_child(shade)
    return _panel(surface, rect, fill)


func _panel(parent: Node, rect: Rect2, fill: Color) -> Panel:
    var panel := Panel.new()
    panel.position = rect.position
    panel.size = rect.size
    panel.add_theme_stylebox_override("panel", _style(fill, Color("#6f8071"), 1))
    parent.add_child(panel)
    return panel


func _text(parent: Node, caption: String, rect: Rect2, font_size := 18, color := INK, centered := false) -> Label:
    var label := Label.new()
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    # Set wrapping before text/size: otherwise Label retains its unwrapped minimum width.
    label.custom_minimum_size.x = rect.size.x
    label.text = caption
    label.position = rect.position
    label.size = rect.size
    parent.add_child(label)
    return label


func _reading(parent: Node, caption: String, rect: Rect2, color: Color, font_size: int) -> void:
    var scroll := ScrollContainer.new()
    scroll.position = rect.position
    scroll.size = rect.size
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    parent.add_child(scroll)
    var label := Label.new()
    label.text = caption
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    scroll.add_child(label)


func _button(parent: Node, caption: String, rect: Rect2, callback: Callable) -> Button:
    var button := Button.new()
    button.text = caption
    button.position = rect.position
    button.size = rect.size
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    button.pressed.connect(callback)
    parent.add_child(button)
    return button


func _style_paper_button(button: Button) -> void:
    for state in ["normal", "hover", "pressed", "focus"]:
        button.add_theme_stylebox_override(state, _style(PAPER if state == "normal" else PAPER.darkened(0.08), Color("#6f8071") if state == "normal" else GOLD, 2))


func _image(parent: Node, path: String, rect: Rect2) -> TextureRect:
    var picture := TextureRect.new()
    picture.texture = _texture(path)
    picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    picture.position = rect.position
    picture.size = rect.size
    picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(picture)
    return picture


func _texture(path: String) -> Texture2D:
    return load(path) if not path.is_empty() and ResourceLoader.exists(path, "Texture2D") else null


func _style(fill: Color, border: Color, width: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = border
    style.set_border_width_all(width)
    style.set_corner_radius_all(7)
    return style
