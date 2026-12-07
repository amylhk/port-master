extends SceneTree
## Native drag/drop and the complete new Day 1 loop, plus rule-boundary checks.

const DayOne = preload("res://scenes/day_one.tscn")
var failures := 0


func _initialize() -> void:
    call_deferred("_run")


func _run() -> void:
    root.size = Vector2i(1280, 720)
    var game = DayOne.instantiate()
    root.add_child(game)
    await process_frame
    _expect(not _button_exists(game, "不必再教") and not _disabled_button(game, "推進十五分鐘"), "the harbour is playable from the start without a tutorial modal")
    _expect(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/day_one.tscn", "F5 opens the hands-on Day 1 scene")
    var localized_title: String = ProjectSettings.get_setting("application/config/name")
    _expect(game._title_with_system_fonts(localized_title, []) == "Gangwuzhang: Maliujia 1511 - Di Yi Ri", "a native title without CJK fonts uses romanization instead of boxes")
    _expect(game._title_with_system_fonts(localized_title, ["res://assets/fonts/NotoSansTC.ttf"]) == localized_title, "a title font with CJK glyphs keeps the Traditional Chinese caption")
    _expect(game.day.waiting.size() == 3 and game.day.current_story().is_empty(), "the opening is playable without dismissing a briefing")
    _expect(game.find_children("*", "OptionButton", true, false).is_empty(), "no core action uses a dropdown")
    _expect(game.day.day_number == 1 and game.day.minute_of_day == 540, "Day 1 begins at 09:00")

    # Exercise Godot's real GUI drag routing, not only the controller's callback.
    await _drag(_anchor_point(game, 0), _berth_point(game, 1))
    _expect(game.day.ship_at_berth(1).get("id") == "rice" and game.day.ship_at_berth(0).is_empty(), "a dragged rice ship occupies the exact right-hand berth")
    _expect(game.day.minute_of_day == 540, "berthing does not secretly advance the clock")
    _expect(_label_containing(game, "共用有限的驗貨時間。蓋印後才開始卸貨") and _button_exists(game, "不必再教"), "the colleague explains both berths share inspection time and wait for a stamp")
    if game.day.berths.is_empty():
        # Keep diagnostics meaningful if the native drag assertion fails.
        game.assign_berth("rice", 1, false)
    var before: Array = game.day.waiting.duplicate()
    await _drag(_anchor_point(game, 2), _berth_point(game, 1))
    _expect(game.day.waiting == before and game.day.berths.size() == 1, "occupied drops never move a second ship")
    _expect(game.day.ship_at_berth(1).get("id") == "rice" and game.day.minute_of_day == 540, "an occupied drop leaves the berth and clock unchanged")
    _expect(_label_exists(game, "此泊位已有船隻，請使用另一泊位。"), "an occupied drop shows the reason and points to the open berth")
    await _drag(_anchor_point(game, 2), _berth_point(game, 0))
    _expect(game.day.ship_at_berth(0).get("id") == "porcelain" and game.day.pending_case.is_empty() and game.day.minute_of_day == 540, "dropping case cargo berths it at once without a choice dialog")
    _expect(game.day.ship_at_berth(0).get("inspection_open", false), "a berthed case ship stays open for inspection")
    _expect(game.notice.is_empty(), "a successful retry clears the refusal")
    _expect(not _button_exists(game, "不必再教"), "a second berth does not repeat the teaching")
    var marker := _accessible_button(game, "驗貨")
    _expect(marker != null and not marker.disabled, "the berthed ship shows a clickable 驗貨 marker")
    _expect(_label_containing(game, "請按船旁的「驗貨」標記"), "the assistant says where to click to inspect")
    _expect(game._harbour_hint() == game._hint_text("inspect_berthed", ""), "the harbour hint points to the berth marker")
    _expect(not _label_containing(marker, "分鐘") and not marker.tooltip_text.contains("分鐘") and _label_containing(game, "抽驗米袋") and _label_containing(game, "查驗貨物"), "neither rice nor other inspection markers expose timing")
    game.day.inspect_berthed("rice")
    game.day.rule_with_method("clear", "")
    if marker != null:
        marker.pressed.emit()
    else:
        game.inspect_berth(0)
    _expect(game.day.pending_case.get("id") == "porcelain" and game.day.minute_of_day == 540, "opening a non-rice desk no longer charges a fixed inspection fee in minutes")
    _expect(_label_containing(game, "翻閱手冊則不計時") and _button_exists(game, "不必再教"), "the first inspection gives guidance without a modal")
    _expect(_disabled_button(game, "尚未選擇印章") and game.stamp.is_empty(), "the blank chit explains why confirmation is disabled")
    _expect(_label_exists(game, "每開一件 ＋5 分鐘"), "the package cost appears at the desk")
    _expect(game.viewed.is_empty(), "no citation is unlocked before its source is examined")
    var stamp_buttons := 0
    var stamp_order: Array[String] = []
    var manual_found := false
    for button in game.find_children("*", "Button", true, false):
        if button.accessibility_name == "驗貨手冊":
            _expect(button.tooltip_text.is_empty(), "hovering the manual does not cover its caption")
            for label in button.find_children("*", "Label", true, false):
                manual_found = manual_found or label.text.begins_with("驗貨手冊\n")
        if button.accessibility_name in game.STAMPS.values():
            stamp_buttons += 1
            stamp_order.append(button.accessibility_name)
            for label in button.find_children("*", "Label", true, false):
                _expect(label.text == button.accessibility_name, "stamp faces show plain names, never a ruling hint")
    _expect(stamp_buttons == 4, "the desk offers four plain-name stamps without verdict hints")
    var correction := _accessible_button(game, "更正")
    var correction_face: TextureRect = correction.get_child(0)
    _expect(correction_face.texture != null and correction_face.texture.resource_path == "res://assets/inspection/stamp_correct.png" and not correction.has_node("CorrectionStampFallback"), "the correction stamp uses the imported painting instead of its drawn fallback")
    _expect(_label_exists(game, "更正：申報有輕微錯漏；更正後放行貨物。"), "the desk explains correction without naming a case")
    var digest_order: Array[String] = []
    for line in game.manual_pages()[-1]["captions"]:
        digest_order.append(str(line).get_slice("：", 0))
    _expect(stamp_order == digest_order, "the desk stamps follow the same order as the manual digest")
    _expect(manual_found, "the manual has a visible Traditional Chinese caption and accessible name")
    game.choose_stamp("major_fraud")
    game.choose_method("contents")
    game.apply_stamp()
    _expect(game.method.is_empty() and not game.day.pending_case.is_empty(), "unexamined evidence cannot be cited")
    _expect(_accessible_button(game, "開封前排陶甕") != null and _accessible_button(game, "開封後排陶甕") != null and _accessible_button(game, "開封第7包生絲") != null, "each package starts closed and can be opened individually")
    _expect(not _text_shown(game, "30隻青花小碗") and not _text_shown(game, "肉豆蔻，約18斤"), "closed packages reveal none of their findings")
    _press_accessible(game, "開封前排陶甕")
    _expect(game.day.minute_of_day == 545 and game.day.ship_at_berth(0)["remaining"] == 60 and game.day.ship_at_berth(1)["remaining"] == 55, "a package costs five minutes, during which only the ruled berth unloads")
    _expect(_text_shown(game, "30隻青花小碗") and not _text_shown(game, "肉豆蔻，約18斤"), "opening the front jar reveals only that jar's contents")
    _expect(_accessible_button(game, "查看前排陶甕") != null and _accessible_button(game, "開封後排陶甕") != null and _accessible_button(game, "開封第7包生絲") != null, "opening one package leaves its neighbours closed")
    _press_text(game, "查看完整證據")
    _expect(game.detail_open and not game.detail_text.contains("肉豆蔻"), "the full reading cannot reveal a closed package")
    _press_text(game, "返回驗貨桌")
    _press_accessible(game, "開封後排陶甕")
    _press_text(game, "查看完整證據")
    _expect(game.detail_open and not game.detail_text.contains("天猛公") and game.detail_text.contains("肉豆蔻，約18斤"), "full desk evidence keeps the observations without suggesting a referral")
    _expect(game.day.inspections["case_001"]["evidence"][3]["text"].contains("天猛公"), "neutral presentation leaves the authored case unchanged")
    _press_text(game, "返回驗貨桌")
    _expect(game.viewed.has("contents") and not _disabled_button(game, "貨物"), "uncovered cargo can be cited while a package remains closed")
    _press_accessible(game, "開封第7包生絲")
    _expect(_text_shown(game, "生絲已乾") and not _text_shown(game, "肉豆蔻，約18斤"), "opening the silk does not combine findings")
    _press_accessible(game, "查看後排陶甕")
    _expect(game.detail_open and game.viewed.has("contents") and _text_shown(game, "肉豆蔻，約18斤") and not game.feedback_open, "revisiting a package opens its detail without returning a verdict")
    _press_text(game, "返回驗貨桌")
    game.choose_method("contents")
    game.apply_stamp()
    _expect(not game.day.pending_case.is_empty(), "the tutorial requires checking the manual before stamping")
    _expect(_disabled_button(game, "請先翻閱驗貨手冊"), "confirm names the missing manual visit even when a stamp and citation are picked")
    var before_manual: int = game.day.minute_of_day
    game.open_manual()
    _expect(game.manual_open and game.manual_seen and game.day.minute_of_day == before_manual, "opening the desk manual for the first time is free")
    _expect(game.manual_pages().size() == 2 and _button_exists(game, "四枚印章") and _button_exists(game, "重量與計數") and not _button_exists(game, "封印與重封"), "counting the bowls unlocks counting rules, not unseen seal evidence")
    for page in range(game.manual_pages().size()):
        game.manual_page = page
        game.render()
        await process_frame
        _check_manual_diagram(game, game.manual_pages()[page])
    _press_text(game, "合上手冊")
    _press_text(game, "查驗封印與過磅")
    game.open_manual()
    _press_text(game, "商號標記")
    _expect(_text_shown(game, "向左的魚：彭亨商人恩吉哈姆扎（已停權"), "the digest keeps the authored register")
    _check_manual_diagram(game, game.manual_pages()[game.manual_page])
    _press_text(game, "封印與重封")
    _check_manual_diagram(game, game.manual_pages()[game.manual_page])
    _expect(_button_exists(game, "封印與重封") and _button_exists(game, "重量與計數") and not _button_exists(game, "糧貨抽驗"), "the first visible seals unlock their topics without exposing unrelated rice rules")
    _press_text(game, "合上手冊")
    game.show_evidence(2)
    game.open_manual()
    _press_text(game, "船方證詞")
    _check_manual_diagram(game, game.manual_pages()[game.manual_page])
    _press_text(game, "合上手冊")
    var confirm := _accessible_button(game, "確認蓋印")
    _expect(confirm != null and confirm.text == "蓋印：罰款" and not confirm.disabled, "confirmation is enabled after selecting a stamp, reading the manual and citing evidence")
    _press_accessible(game, "確認蓋印")
    _expect(game.day.pending_case.is_empty() and game.feedback_open, "stamping files the ruling and shows its consequence")
    _expect(game.day.flags.has("case_001_major_fraud") and game.day.ruling_note == game.day.inspections["case_001"]["hidden_truth"]["success"], "the supported stamp preserves the authored outcome")
    _expect(game.last_feedback == game.day.ruling_note, "successful feedback retains the full explanation of the evidence and fees")
    _expect(_label_containing(game, "卸妥後，結果會反映") and _button_exists(game, "不必再教"), "the first stamp explains when consequences appear")
    game.feedback_open = false
    game.advance(660 - game.day.minute_of_day)
    _expect(game.day.rice == 22 and game.day.recovered_duty == 18 and game.day.completed == 2, "only the sound rice is usable and inspected porcelain still recovers its fees")
    _expect(not _label_containing(game, "兩船共用十五分鐘查驗"), "the completed rice task no longer shows the opening reminder")
    _expect(_label_containing(game, "卸貨時發現2袋濕米"), "the colleague reports the wet rice upon unloading")
    _press_text(game, "港口同僚")
    _expect(game.notes_open and game.notes_id == "day_01_turn_of_the_monsoon", "the full Day 1 briefing remains accessible after rice delivery")
    _press_text(game, "返回港口")
    game.assign_berth("resin", 0, false)
    game.assign_berth("tin", 1, false)
    game.advance(60)
    game.assign_berth("cloth", 0, false)
    game.advance(60)
    game.close_watch()
    _expect(game.day.closed() and game.day.completed == 5 and game.day.lost == 1, "a complete Day 1 reaches its closing screen")
    _expect(not _button_exists(game, "Begin day 2") and not _button_exists(game, "Continue to evening"), "later days and office systems stay out of the playable flow")
    game.restart()
    _expect(game.day.day_number == 1 and game.day.minute_of_day == 540 and game.day.waiting.size() == 3 and game.inspections_filed == 0, "replay restores a clean Day 1")
    game.advance(30)
    game.request_berth("porcelain", 1)
    game.day.ship_at_berth(1)["departure"] = game.day.minute_of_day
    game.render()
    marker = _accessible_button(game, "驗貨")
    _expect(marker != null and marker.disabled and _label_containing(game, "未能及時蓋印"), "a late case ship shows the marker as too late and the assistant says so")
    game.inspect_berth(1)
    game.day.inspect_berthed("porcelain")
    _expect(game.day.pending_case.is_empty() and game.day.minute_of_day == 570, "the inspection deadline cannot be bypassed through a stale action")
    game.request_berth("missing_ship", 0)
    game.request_berth("rice", -2)
    _expect(game.day.berths.size() == 1, "invalid ship and berth data never mutate the port")
    game.day.ship_at_berth(1)["departure"] = 615
    game.advance(15)
    _expect(not game.day.flags.has("case_001_clear") and game.day.ship_at_berth(1).get("inspection_open", false) and game.day.ship_at_berth(1)["remaining"] == 60, "advancing the harbour clock neither unloads nor automatically clears a ship awaiting a ruling")
    _expect(_accessible_button(game, "驗貨") != null, "the inspection marker remains until the ship is resolved")
    game.restart()
    game.assign_berth("rice", 0, false)
    game.assign_berth("pepper", 1, false)
    game.advance(70)
    game.request_berth("resin", 0)
    game.request_berth("tin", 1)
    game.inspect_berth(0)
    game.open_crate(0)
    _expect(game.day.pending_case.get("id") == "resin" and not game.day.flags.has("case_003_clear") and game.day.ship_at_berth(1)["remaining"] == 45, "inspecting one berth does not advance unloading at an unruled second berth")
    game.restart()
    game.request_berth("porcelain", 0)
    game.selected_ship = "rice"
    game.inspect_berth(0)
    _expect(game.day.pending_case.is_empty() and not game.notice.is_empty() and game.day.ship_at_berth(0).get("inspection_open", false), "clicking the marker while placing a ship reports the occupied berth instead of inspecting")
    _expect(game.selected_ship.is_empty(), "a rejected placement on the marker drops the selection so the next click inspects")
    game.inspect_berth(0)
    _expect(game.day.pending_case.get("id") == "porcelain", "the marker inspects once nothing is being placed")
    game.restart()
    game.assign_berth("rice", 0, false)
    game.assign_berth("pepper", 1, false)
    game.advance(70)
    game.request_berth("resin", 0)
    game.request_berth("tin", 1)
    game.day.ship_at_berth(0)["departure"] = game.day.minute_of_day
    game.render()
    _expect(not game.day.can_inspect_berthed(game.day.ship_at_berth(0)) and game.day.can_inspect_berthed(game.day.ship_at_berth(1)), "the first case is too late but the second can still be inspected")
    _expect(_label_containing(game, game.day.ship_at_berth(1)["name"] + "已靠泊位2"), "the colleague points to the inspectable second case rather than advising a clock advance")
    _expect(game._harbour_hint() == game._hint_text("inspect_berthed", ""), "the top hint also offers inspection while any case remains eligible")
    game.restart()
    game.day.berth("rice", false, -2)
    game.day.berth("rice", false, 2)
    _expect(game.day.berths.is_empty() and game.day.waiting.size() == 3, "the model rejects out-of-range explicit slots before removing a ship")
    game.day.berth("rice", false, 1)
    game.day.berth("pepper", false, 1)
    _expect(game.day.berths.size() == 1 and game.day.ship_at_berth(1)["id"] == "rice", "the model rejects occupied explicit slots")
    game.assign_berth("pepper", 0, false)
    await process_frame
    await _drag(_anchor_point(game, 2), _berth_point(game, 1))
    _expect(game.day.berths.size() == 2 and game.day.waiting.size() == 1, "a drop when both berths are full leaves the remaining ship waiting")
    _expect(game.notice == "兩個泊位均已佔用，請推進至下次港鐘。", "a full harbour points to the next bell rather than another berth")
    game.restart()
    game.request_berth("rice", 0)
    game.request_berth("pepper", 1)
    await process_frame
    await _drag(_anchor_point(game, 2), _berth_point(game, 1))
    _expect(game.day.minute_of_day == 540 and game.day.awaiting_inspection().size() == 2 and game._next_bell_minute() == 570 and game.day.latest_unloading_start(game.day.ship_at_berth(1)) == 555, "both opening ships need a stamp before the next harbour bell")
    _expect(game.notice == "兩個泊位均已佔用，請先查驗等候蓋印的船隻。", "the full-berth drop refusal recommends inspection rather than passing the stamping cutoff")
    game.queue_free()
    await process_frame
    await _other_cases()
    await _declared_cargo()
    await _cargo_manual_topics()
    await _wrong_rulings()
    await _harbour_status_routing()
    await _harbour_clock_steps()
    await _berthed_hull_routing()
    await _expired_rice_reminder()
    await _manual_across_cases()
    await _rice_layout_seeds()
    await _rice_sack_stains()
    await _rice_spot_check()
    await _duty_score()
    await _closing_help_focus()
    await _citation_locks()
    await _partial_cargo_citations()
    await _timing_and_departure()
    await _declaration_during_other_inspection()
    await _non_rice_tide()
    if failures == 0:
        print("Day 1 checks passed: native drag/drop, inspection and stamps, rice spot checks, immediate HUD and duty outcomes, closing and replay.")
    quit(1 if failures else 0)


func _manual_across_cases() -> void:
    var game = DayOne.instantiate()
    root.add_child(game)
    game.assign_berth("porcelain", 0, true)
    game.open_manual()
    _press_text(game, "合上手冊")
    for index in game.CRATE_NAMES["case_001"].size():
        game.open_crate(index)
    game.choose_method("contents")
    game.choose_stamp("major_fraud")
    game.apply_stamp()
    _expect(game.day.pending_case.is_empty(), "the first case files after reading the manual")
    _press_text(game, "返回港口")
    game.advance(570 - game.day.minute_of_day)
    game.assign_berth("resin", 1, true)
    _expect(game.day.pending_case.get("id") == "resin", "a second case opens in the same watch")
    _expect(game.manual_seen, "a manual read earlier in the watch remains read on the second case")
    game.choose_method("contents")
    game.choose_stamp("hold")
    game.apply_stamp()
    _expect(game.day.pending_case.get("id") == "resin", "the second case still requires its own inspected evidence")
    for index in game.CRATE_NAMES["case_004"].size():
        game.open_crate(index)
    game.choose_method("contents")
    _expect(game.find_children("*", "Button", true, false).any(func(button: Button) -> bool: return button.text == "蓋印：扣留" and not button.disabled), "the second-case filing button enables without reopening the manual")
    game.apply_stamp()
    _expect(game.day.pending_case.is_empty() and game.day.flags.has("case_004_hold"), "the second supported filing needs no manual reopen")
    game.restart()
    _expect(not game.manual_seen, "a fresh watch resets the manual tutorial gate")
    game.queue_free()
    await process_frame


func _rice_spot_check() -> void:
    var game = DayOne.instantiate()
    root.add_child(game)
    _expect(_label_exists(game, "國庫  0") and _label_exists(game, "存糧  12 袋") and _label_exists(game, "盡忠職守  0"), "only Day 1's three metrics start on the HUD")
    _press_accessible(game, "盡忠職守說明")
    _expect(game.detail_open and _text_shown(game, "正確蓋印") and _text_shown(game, "準時卸貨") and _text_shown(game, "不滿離港") and _text_shown(game, "略過驗貨不會扣分"), "the HUD explains duty gains and losses without showing a case")
    _press_text(game, "關閉說明")
    _expect(not game.detail_open and game.day.minute_of_day == 540 and game.day.watch_score == 0, "closing duty help does not change the watch")
    game.request_berth("rice", 0)
    game.inspect_berth(0)
    _expect(game.day.minute_of_day == 540 and game.stamp.is_empty(), "entering rice inspection is free and the chit is blank")
    _expect(_label_exists(game, "尚未卸貨 · 卸貨需 60 分鐘") and _label_exists(game, "最遲 09:15 蓋印才及時卸妥") and _label_exists(game, "離港潮 10:15"), "the desk separates the latest on-time stamp from the tide")
    _expect(not _label_containing(game, "初次翻閱") and game.manual_pages().size() == 1, "the manual has no time label and rice rules are not shown before opening a sack")
    var sacks: Array = game.day.inspection_for(game.day.pending_case)["sacks"]
    var dry_index := _rice_sack_index(sacks)
    var dry_label: String = sacks[dry_index]["label"]
    var dry_finding: String = sacks[dry_index]["finding"]
    var wet_index := _rice_sack_index(sacks, "wet")
    var wet_label: String = sacks[wet_index]["label"]
    var wet_finding: String = sacks[wet_index]["finding"]
    _expect(not _text_shown(game, wet_finding) and _accessible_button(game, "開封四號袋") != null, "closed sacks do not disclose their contents")
    _expect(sacks.size() == 24 and sacks.filter(func(sack: Dictionary) -> bool: return sack.get("wet", false)).size() == 2, "all 24 sacks are defined, of which two are wet")
    for sack in sacks:
        var button := _accessible_button(game, "開封" + sack["label"])
        _expect(button != null and not button.disabled, "every declared sack is pickable")
    var closed_paint := _sack_paint(game, "開封" + dry_label)
    _expect(closed_paint != null and closed_paint.resource_path == "res://assets/art/inspection/rice_sack_closed.png", "closed sacks use the imported painting")
    var stained_paint := _sack_paint(game, "開封" + wet_label)
    _expect(_disabled_button(game, "貨物") and game.day.minute_of_day == 540, "visible stains do not uncover a citation or advance time")
    _press_accessible(game, "開封" + dry_label)
    _expect(game.day.minute_of_day == 545 and game.day.pending_case["remaining"] == 60 and game.viewed.has("contents") and _text_shown(game, dry_finding), "one clean sack costs five minutes, does not unload, and can already be cited")
    _expect(_label_exists(game, "尚未卸貨 · 卸貨需 60 分鐘") and _label_exists(game, "最遲 09:15 蓋印才及時卸妥"), "unloading status and deadline stay unchanged while inspecting")
    game.open_manual()
    _expect(_button_exists(game, "糧貨抽驗") and not _button_exists(game, "封印與重封"), "the first sack unlocks the rice page, not the seal rules")
    _press_text(game, "糧貨抽驗")
    _check_manual_diagram(game, game.manual_pages()[game.manual_page])
    _press_text(game, "合上手冊")
    var open_paint := _sack_paint(game, "查看" + dry_label)
    _expect(open_paint != null and open_paint.resource_path == "res://assets/art/inspection/rice_sack_open.png" and _sack_paint(game, "開封" + wet_label) == stained_paint, "only the opened sack switches paintings")
    game.rice_sack_paint.erase(true)
    game.render()
    _expect(_accessible_button(game, "查看" + dry_label) != null and _sack_paint(game, "查看" + dry_label) == null and _sack_paint(game, "開封" + wet_label) == stained_paint, "a missing opened painting falls back without affecting the closed sacks")
    game.rice_sack_paint[true] = open_paint
    _press_accessible(game, "盡忠職守說明")
    _expect(game.detail_open and not game.detail_text.contains("濕米") and game.stamp.is_empty(), "duty help does not hint at the desk's ruling")
    _press_text(game, "關閉說明")
    _expect(not game.detail_open and game.day.pending_case.get("id") == "rice" and game.day.minute_of_day == 545, "closing duty help returns to the same inspection")
    _press_accessible(game, "查看" + dry_label)
    _expect(game.detail_open and game.detail_package == dry_index and game.day.minute_of_day == 545 and not _text_shown(game, wet_finding), "revisiting the sack opens a free close-up and does not reveal other sacks")
    _press_text(game, "返回驗貨桌")
    _press_accessible(game, "開封" + wet_label)
    _expect(game.day.minute_of_day == 550 and _text_shown(game, wet_finding), "only the newly opened wet sack reveals its condition")
    _press_accessible(game, "查看" + wet_label)
    var wet_detail := game.find_child("RiceCloseup", true, false)
    var painted_detail: bool = game.find_children("*", "TextureRect", true, false).any(
        func(picture: TextureRect) -> bool: return picture.texture != null and picture.texture.resource_path.ends_with("rice_detail_wet.png")
    )
    _expect(game.detail_open and game.day.minute_of_day == 550 and (painted_detail or (wet_detail != null and wet_detail.get("wet"))), "the opened wet sack has a distinct illustrated close-up")
    _press_text(game, "返回驗貨桌")
    game.choose_method("contents")
    game.choose_stamp("major_fraud")
    game.apply_stamp()
    _expect(game.day.watch_score == 3 and game.day.watch_stock == 12 and game.day.duty == 0, "a supported fine scores immediately; stock and tax wait for unload")
    _expect(game.day.flags.has("javanese_rice_fine_grudge") and game.last_feedback.contains("爪哇商人好不滿"), "a wet-rice fine records a hidden grudge and the colleague reports the merchant's reaction")
    _press_text(game, "返回港口")
    game.assign_berth("porcelain", 1, true)
    _expect(game.day.minute_of_day == 550 and game.day.pending_case.get("id") == "porcelain" and game.day.ship_at_berth(0)["remaining"] == 60, "switching to 金豐號's desk does not spend time up front while the rice unloads")
    for index in game.CRATE_NAMES["case_001"].size():
        game.open_crate(index)
    _expect(game.day.ship_at_berth(0)["remaining"] == 45 and game.day.ship_at_berth(1)["remaining"] == 60, "work at the desk advances only the cleared ship's unloading")
    game.choose_stamp("major_fraud")
    game.choose_method("contents")
    game.apply_stamp()
    _press_text(game, "返回港口")
    var score_before: int = game.day.watch_score
    game.advance(610 - game.day.minute_of_day - 1)
    _expect(game.day.watch_stock == 12 and game.day.duty == 0, "the sorted stock does not post a minute before unloading")
    game.advance(1)
    _expect(game.day.watch_stock == 34 and game.day.rice == 22 and game.day.watch_score == score_before + 1 and game.day.duty == 10, "a fine adds four to the six tax on sound rice, posting at unloading")
    _expect(_label_containing(game, "22袋乾米已入庫") and _label_exists(game, "存糧  34 袋"), "the colleague and HUD update on the same bell")
    game.restart()
    game.assign_berth("rice", 0, true)
    game.open_crate(_rice_sack_index(game.day.inspection_for(game.day.pending_case)["sacks"], "wet"))
    game.manual_seen = true
    game.choose_method("contents")
    game.choose_stamp("minor_fault")
    game.apply_stamp()
    _expect(game.day.flags.has("day_1_rice_minor_fault") and not game.day.flags.has("javanese_rice_fine_grudge") and game.day.watch_score == 3, "correction earns the same duty score as the fine with no grudge")
    _press_text(game, "返回港口")
    game.advance(60)
    _expect(game.day.duty == 6 and game.day.watch_stock == 34 and game.day.watch_score == 4 and not _label_containing(game, "爪哇商人好不滿"), "correction admits only sound rice and taxes it without a fine")
    game.restart()
    game.assign_berth("rice", 0, true)
    game.open_crate(_rice_sack_index(game.day.inspection_for(game.day.pending_case)["sacks"], "wet"))
    game.manual_seen = true
    game.choose_method("contents")
    game.choose_stamp("hold")
    game.apply_stamp()
    _expect(game.day.flags.has_all(["day_1_rice_hold", "rice_unhappy_departure"]) and game.day.watch_score == -4, "holding the rice ship is a wrongful stamp and an unhappy departure")
    _press_text(game, "返回港口")
    game.advance(60)
    _expect(game.day.duty == 0 and game.day.watch_stock == 12, "the wrongfully held ship contributes no rice or tax")
    game.restart()
    game.assign_berth("rice", 0, true)
    for index in 14:
        game.open_crate(index)
    _expect(game.day.minute_of_day == 610 and game.day.pending_case["remaining"] == 60 and game.day.watch_stock == 12 and game.day.duty == 0, "fixed inspection costs use the tide window without unloading the unstamped cargo")
    _expect(_label_containing(game, "再花五分鐘查驗便來不及蓋印"), "the colleague warns before another sample would miss the tide")
    var before_tide: int = game.day.watch_score
    game.open_crate(23)
    _expect(game.day.minute_of_day == 615 and game.day.duty == 0 and game.day.watch_stock == 12 and game.day.watch_score == before_tide - 4 and game.day.flags.has_all(["rice_unhappy_departure", "pepper_unhappy_departure"]), "the overchecked rice ship and the waiting pepper ship each leave at the tide without paying tax")
    _expect(game.day.pending_case.is_empty() and not game.feedback_open and _label_containing(game, "未能及時蓋印"), "missing the tide closes the inspection without filing")
    _expect(_label_containing(game, "大人，爪哇米船未能及時蓋印"), "the colleague names the inspected ship and its missed stamp even if another ship missed the same tide")
    game.queue_free()
    await process_frame


func _rice_layout_seeds() -> void:
    var game = DayOne.instantiate()
    root.add_child(game)
    var authored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/inspections/day_1_rice.json"))
    var authored_sacks: Array = authored["sacks"]
    var authored_conditions := _rice_sack_condition_counts(authored_sacks)
    var layouts := {}
    var wet_positions := {}
    var decoy_positions := {}
    for layout_seed in [1337, 39, 890, 777, 1337]:
        game.day.rice_layout_rng.seed = layout_seed
        game.restart()
        var sacks: Array = game.day.inspections["day_1_rice"]["sacks"]
        var wet: Array[int] = []
        var decoys: Array[int] = []
        for index in sacks.size():
            var sack: Dictionary = sacks[index]
            var is_wet: bool = sack.get("wet", false)
            var is_decoy: bool = sack.get("stained", false)
            _expect(not (is_wet and is_decoy), "wet sacks never overlap decoys")
            _expect(sack["label"] == authored_sacks[index]["label"], "numbered slots stay fixed")
            if is_wet:
                wet.append(index)
            if is_decoy:
                decoys.append(index)
        _expect(sacks.size() == 24 and wet.size() == 2 and decoys.size() == 3, "each seed preserves all sacks, including two wet and three stained dry")
        _expect(_rice_sack_condition_counts(sacks) == authored_conditions, "findings move with their sack conditions")
        wet_positions[wet] = true
        decoy_positions[decoys] = true
        if layouts.has(layout_seed):
            _expect(sacks == layouts[layout_seed], "setting the same seed reproduces the full sack layout after other replays")
        layouts[layout_seed] = sacks
    _expect(wet_positions.size() > 1 and decoy_positions.size() > 1, "wet and decoy positions vary across seeds")
    game.restart()
    _expect(game.day.inspections["day_1_rice"]["sacks"] != layouts[1337], "replaying without reseeding draws a fresh layout from the RNG")
    game.queue_free()
    await process_frame


func _rice_sack_condition_counts(sacks: Array) -> Dictionary:
    var counts := {}
    for sack: Dictionary in sacks:
        var condition := JSON.stringify([sack["finding"], sack.get("wet", false), sack.get("stained", false)])
        counts[condition] = counts.get(condition, 0) + 1
    return counts


func _rice_sack_index(sacks: Array, clue := "") -> int:
    for index in sacks.size():
        var sack: Dictionary = sacks[index]
        var matches: bool = sack.get(clue, false) if not clue.is_empty() else not (sack.get("wet", false) or sack.get("stained", false))
        if matches:
            return index
    return -1


func _rice_sack_stains() -> void:
    var game = DayOne.instantiate()
    root.add_child(game)
    game.request_berth("rice", 0)
    game.inspect_berth(0)
    await process_frame
    var sacks: Array = game.day.inspection_for(game.day.pending_case)["sacks"]
    var stained_path := "res://assets/art/inspection/rice_sack_closed_wet.png"
    var paint: Texture2D = load(stained_path) if ResourceLoader.exists(stained_path, "Texture2D") else null
    var stained_dry := 0
    for sack: Dictionary in sacks:
        var stained: bool = sack.get("wet", false) or sack.get("stained", false)
        if stained and not sack.get("wet", false):
            stained_dry += 1
        var caption: String = "開封" + sack["label"]
        var button := _accessible_button(game, caption)
        var expected: Texture2D = paint if stained else game.rice_sack_paint.get(false)
        _expect(button != null and _sack_paint(game, caption) == expected and button.get_child(0).get("exterior_stain") == (stained and paint == null), "wet and harmless-stained sacks use the same grid clue")
    _expect(stained_dry == 3, "three stained sacks contain dry rice")
    var decoy_sack: Dictionary = sacks[_rice_sack_index(sacks, "stained")]
    var decoy_label: String = decoy_sack["label"]
    var decoy := _accessible_button(game, "開封" + decoy_label)
    var press := InputEventMouseButton.new()
    press.position = decoy.get_global_rect().get_center()
    press.button_index = MOUSE_BUTTON_RIGHT
    press.pressed = true
    root.push_input(press)
    await process_frame
    press.pressed = false
    root.push_input(press)
    await process_frame
    _expect(not game.detail_open and game.day.minute_of_day == 540 and game.opened_crates.is_empty() and _disabled_button(game, "貨物"), "right-click exposes nothing, costs no time and unlocks no citation")
    _press_accessible(game, "開封" + decoy_label)
    _expect(game.day.minute_of_day == 545 and not _disabled_button(game, "貨物") and _text_shown(game, decoy_sack["finding"]), "opening a stained dry sack costs five minutes, allows citation and reveals dry rice")
    _press_accessible(game, "查看" + decoy_label)
    var dry_path := "res://assets/art/inspection/rice_detail_dry.png"
    var dry_fallback := game.find_child("RiceCloseup", true, false)
    var dry_plate: bool = _has_painting(game, dry_path, Vector2(640, 320)) if ResourceLoader.exists(dry_path, "Texture2D") else dry_fallback != null and not dry_fallback.get("wet")
    _expect(game.detail_open and dry_plate, "the stained exterior does not change the opened dry-rice close-up")
    game.queue_free()
    await process_frame


func _duty_score() -> void:
    var game = DayOne.instantiate()
    root.add_child(game)
    game.assign_berth("rice", 0, false)
    game.assign_berth("pepper", 1, false)
    game.advance(59)
    _expect(game.day.watch_stock == 12 and game.day.watch_score == 0, "neither skip adjusts stock or score before unloading")
    game.advance(1)
    _expect(game.day.watch_stock == 10 and game.day.watch_score == 0 and game.day.duty == 22, "the missed wet rice costs one and only the correctly cleared pepper earns the on-time point")
    _expect(_label_containing(game, "卸貨時發現2袋濕米") and _label_containing(game, "放行受潮米袋 -1 分") and _label_containing(game, "正確蓋印並準時卸貨 +1 分") and _label_exists(game, "盡忠職守  0"), "the colleague and the HUD show separate reasons for the net score")
    game.advance(60)
    _expect(game.day.flags.has("porcelain_unhappy_departure") and game.day.watch_score == -2 and game.day.duty == 22, "an unberthed ship costs two points and pays no tax")
    for example in [["porcelain", 0, 60, -3, "嚴重"], ["tin", 70, 45, -1, "輕微"]]:
        game.restart()
        if example[1] > 0:
            game.assign_berth("rice", 0, false)
            game.assign_berth("pepper", 1, false)
            game.advance(example[1])
        game.assign_berth(example[0], 0, false)
        var before: int = game.day.watch_score
        var completed_before: int = game.day.completed
        game.advance(example[2])
        _expect(game.day.completed == completed_before + 1 and game.day.watch_score - before == example[3], "%s clearance deducts the applicable cargo penalty without an on-time bonus" % example[0])
        _expect(_label_containing(game, "放行%s違規貨物 %d 分" % [example[4], example[3]]), "the HUD explains the specific cargo penalty")
    for stamp in ["major_fraud", "hold"]:
        game.restart()
        game.advance(120)
        var before: int = game.day.watch_score
        game.assign_berth("cloth", 0, true)
        game.manual_seen = true
        _press_text(game, "查閱完整貨單")
        _press_text(game, "返回驗貨桌")
        game.choose_method("manifest")
        game.choose_stamp(stamp)
        game.apply_stamp()
        _expect(game.day.watch_score == before - 4 and game.day.flags.has("cloth_unhappy_departure") and game.day.berths.is_empty() and game.day.duty == 0, "a wrongful %s costs stamp and departure points and forfeits an honest ship's tax" % stamp)
        _expect(_label_containing(game, "錯判 -2 分") and _label_containing(game, "未能完成交易 -2 分"), "wrongful sanctions show both deductions")
    for stamp in ["major_fraud", "hold"]:
        game.restart()
        game.assign_berth("rice", 0, false)
        game.assign_berth("pepper", 1, false)
        game.advance(70)
        game.assign_berth("tin", 0, true)
        var before: int = game.day.watch_score
        var duty_before: int = game.day.duty
        game.manual_seen = true
        game.show_evidence(2)
        game.choose_method("testimony")
        game.choose_stamp(stamp)
        game.apply_stamp()
        _expect(game.day.watch_score == before - 4 and game.day.flags.has("tin_unhappy_departure") and game.day.berths.is_empty(), "the tin ship's honest declaration error does not justify %s" % stamp)
        _press_text(game, "返回港口")
        game.advance(45)
        _expect(game.day.duty == duty_before, "the wrongfully sanctioned tin ship never unloads and pays no tax")
    game.queue_free()
    await process_frame


func _other_cases() -> void:
    for example in [["resin", 60, "hold", "contents"], ["tin", 70, "minor_fault", "testimony"], ["cloth", 120, "clear", "measurements"]]:
        var game = DayOne.instantiate()
        root.add_child(game)
        game.assign_berth("rice", 0, false)
        game.assign_berth("pepper", 1, false)
        game.advance(example[1])
        game.assign_berth(example[0], 1, true)
        _expect(not game.day.pending_case.is_empty(), "%s opens its original case" % example[0])
        if not game.day.pending_case.is_empty():
            _expect(game.day.minute_of_day == 540 + example[1] and _label_exists(game, "每開一件 ＋5 分鐘"), "%s has no setup charge and shows the per-package inspection cost" % example[0])
            var source_start: int = game.day.minute_of_day
            var case_id: String = game.day.pending_case["inspection_case"]
            for index in 3:
                game.show_evidence(index)
                game._evidence_turn(1)
                game._evidence_turn(-1)
            _expect(game.day.minute_of_day == source_start + 9, "%s charges two minutes each for documents and weighing, and five for crew questions" % example[0])
            _check_full_testimony(game)
            _expect(game.opened_crates.is_empty() and not game.viewed.has("contents"), "%s starts with all packages closed" % example[0])
            var crate_start: int = game.day.minute_of_day
            if case_id == "case_003":
                _press_accessible(game, "開封其餘的籃子")
                _expect(not _text_shown(game, "秤量裸錠") and not _text_shown(game, "仍是8小巴哈"), "the other baskets do not reveal the shipment's net weight while the muddy basket is closed")
                _press_text(game, "查看完整證據")
                _expect(game.detail_open and not game.detail_text.contains("仍是8小巴哈"), "the full reading also withholds the combined weight")
                _press_text(game, "返回驗貨桌")
                _press_accessible(game, "開封沾泥的籃子")
                _expect(_text_shown(game, "仍是8小巴哈"), "opening the last basket reveals the shipment's original net weight")
            for index in game.CRATE_NAMES[case_id].size():
                if not game.opened_crates.has(index):
                    game.open_crate(index)
            _expect(game.day.minute_of_day == crate_start + 5 * game.CRATE_NAMES[case_id].size(), "%s charges five minutes once per opened package" % example[0])
            game.manual_seen = true
            game.choose_method(example[3])
            game.choose_stamp(example[2])
            game.apply_stamp()
            _expect(game.day.flags.has(case_id + "_" + example[2]), "%s preserves its supported ruling" % example[0])
            _expect(game.last_feedback == game.day.inspections[case_id]["hidden_truth"]["success"], "%s retains every paragraph of the authored finding" % example[0])
        game.queue_free()
        await process_frame


func _declared_cargo() -> void:
    for example in [
        ["rice", 0, "24袋米", "開封二十四號袋", ""],
        ["pepper", 0, "3袋胡椒", "開封一號胡椒袋", ""],
        ["porcelain", 0, "24甕瓷碗、10包生絲", "開封第7包生絲", "驗貨桌只列出抽驗包件。"],
        ["resin", 60, "14箱乳香、6箱玫瑰水", "開封第3箱玫瑰水", "驗貨桌只列出抽驗包件。"],
        ["tin", 70, "7籃錫錠", "開封其餘的籃子", "七籃分作兩組查驗。"],
        ["cloth", 120, "2包靛藍棉布", "開封乙包", ""],
    ]:
        var game = DayOne.instantiate()
        root.add_child(game)
        if example[1] > 0:
            game.assign_berth("rice", 0, false)
            game.assign_berth("pepper", 1, false)
            game.advance(example[1])
        var ship_id: String = example[0]
        _expect(_label_exists(game, example[2]), "%s shows the declared cargo at anchor" % ship_id)
        game.request_berth(ship_id, 1)
        var marker := _accessible_button(game, "驗貨")
        _expect(marker != null and not marker.disabled, "%s has an enabled inspection marker after docking" % ship_id)
        if marker != null:
            marker.pressed.emit()
        _expect(game.day.pending_case.get("id") == ship_id and _label_exists(game, "申報貨物：" + example[2]), "%s opens its matching declaration" % ship_id)
        _expect(_accessible_button(game, example[3]) != null, "%s offers identifiable cargo to open" % ship_id)
        if not example[4].is_empty():
            _expect(_label_exists(game, example[4]), "%s explains why not every declared package has a button" % ship_id)
        if ship_id == "pepper" and game.day.pending_case.get("id") == ship_id:
            _expect(not _text_shown(game, "袋底沒有積水") and _disabled_button(game, "貨物"), "closed pepper sacks do not reveal citable findings")
            _press_accessible(game, "開封一號胡椒袋")
            _expect(game.day.minute_of_day == 545 and _text_shown(game, "袋底沒有積水") and not _disabled_button(game, "貨物"), "one pepper sack costs five minutes and its finding can be cited")
            _press_accessible(game, "查看一號胡椒袋")
            var path := "res://assets/art/inspection/pepper_detail.png"
            var correct_plate: bool = _has_painting(game, path, Vector2(640, 320)) if ResourceLoader.exists(path, "Texture2D") else game.find_child("CargoCloseupFallback", true, false) != null
            _expect(game.detail_open and game.day.minute_of_day == 545 and correct_plate, "pepper has a free painted close-up or a drawn fallback")
            _press_text(game, "返回驗貨桌")
            _press_accessible(game, "開封二號胡椒袋")
            _press_accessible(game, "開封三號胡椒袋")
            game.open_manual()
            _press_text(game, "合上手冊")
            game.choose_method("contents")
            game.choose_stamp("clear")
            game.apply_stamp()
            _expect(game.day.flags.has("day_1_pepper_clear") and game.day.watch_score == 1 and game.day.duty == 0, "citing checked pepper supports clearance before unloading begins")
            _press_text(game, "返回港口")
            game.advance(60)
            _expect(game.day.duty == 14, "pepper pays the existing duty when it unloads")
        game.queue_free()
        await process_frame


func _check_manual_diagram(game: Control, page: Dictionary) -> void:
    var diagram := game.find_child("ManualDiagram", true, false)
    _expect(diagram != null, "%s has an illustration" % page["topic"])
    if diagram == null:
        return
    var pictures := diagram.find_children("*", "TextureRect", true, false)
    var count: int = page["captions"].size() if page["topic"] in ["stamps", "seals"] else 1
    _expect(pictures.size() == count, "%s draws the complete diagram" % page["topic"])
    for picture: TextureRect in pictures:
        _expect(picture.texture != null, "%s loads an illustration texture" % page["topic"])
    for label: Label in diagram.find_children("*", "Label", true, false):
        _expect(label.get_rect().end.y <= diagram.size.y, "%s captions fit without scrolling" % page["topic"])
    if page["topic"] in ["stamps", "seals"] or pictures.is_empty():
        return
    var sketch: String = game.MANUAL_SKETCH % page["topic"]
    var painted: String = game.MANUAL_ART % page["topic"]
    var expected := painted if ResourceLoader.exists(painted, "Texture2D") else sketch
    var plate := pictures[0] as TextureRect
    _expect(plate.texture != null and plate.texture.resource_path == expected, "%s uses its painting when present, or its sketch otherwise" % page["topic"])
    var preview := Control.new()
    diagram.add_child(preview)
    var imported := "res://assets/inspection/stamp_correct.png"
    var fallback: TextureRect = game._manual_plate(preview, "res://missing-manual-test.png", sketch)
    var replacement: TextureRect = game._manual_plate(preview, imported, sketch)
    _expect(fallback.texture != null and fallback.texture.resource_path == sketch, "an absent painting uses the drawn fallback")
    _expect(replacement.texture != null and replacement.texture.resource_path == imported, "an imported PNG overrides the fallback")
    preview.free()


func _cargo_manual_topics() -> void:
    for example in [["cloth", 120, "20匹", "每戈迪20匹"], ["tin", 70, "仍是8小巴哈", "7大巴哈等於8小巴哈"]]:
        var game = DayOne.instantiate()
        root.add_child(game)
        game.assign_berth("rice", 0, false)
        game.assign_berth("pepper", 1, false)
        game.advance(example[1])
        game.assign_berth(example[0], 1, true)
        game.open_manual()
        _expect(not _button_exists(game, "重量與計數"), "conversion rules start locked")
        _press_text(game, "合上手冊")
        game.open_crate(0)
        if example[0] == "tin":
            _expect(not game.manual_topics.has("weights"), "the conversion stays locked until the tin is weighed")
            game.open_crate(1)
        _expect(_text_shown(game, example[2]) and not game.viewed.has("measurements"), "opening cargo exposes counting or weighing without an exterior examination")
        game.open_manual()
        _expect(_button_exists(game, "重量與計數"), "cargo findings unlock the conversion rules before any paid exterior check")
        _press_text(game, "重量與計數")
        _expect(_text_shown(game, example[3]), "the manual shows the relevant conversion")
        game.queue_free()
        await process_frame


func _wrong_rulings() -> void:
    for example in [["porcelain", 0, "clear", "罰款"], ["resin", 60, "clear", "扣留"], ["tin", 70, "clear", "更正"], ["cloth", 120, "minor_fault", "放行"]]:
        var game = DayOne.instantiate()
        root.add_child(game)
        if example[1] > 0:
            game.assign_berth("rice", 0, false)
            game.assign_berth("pepper", 1, false)
            game.advance(example[1])
        game.assign_berth(example[0], 1, true)
        _expect(not game.day.pending_case.is_empty(), "%s opens for wrong-ruling feedback" % example[0])
        if not game.day.pending_case.is_empty():
            var inspection: Dictionary = game.day.inspection_for(game.day.pending_case)
            var explanation: String = inspection["hidden_truth"]["feedback_by_method"]["manifest"]
            var correction := "正確判決：應蓋「%s」" % example[3]
            _press_text(game, "查閱完整貨單")
            _press_text(game, "返回驗貨桌")
            game.choose_method("manifest")
            game.choose_stamp(example[2])
            game.apply_stamp()
            _expect(not game.feedback_open and not game.day.pending_case.is_empty(), "%s reveals no feedback before filing" % example[0])
            game.open_manual()
            game.manual_open = false
            game.apply_stamp()
            _expect(game.feedback_open and game.day.pending_case.is_empty(), "%s displays feedback after filing" % example[0])
            _expect(game.last_feedback.ends_with(correction + "\n" + explanation), "%s names the correct stamp and keeps the evidence explanation" % example[0])
        game.queue_free()
        await process_frame


func _citation_locks() -> void:
    var game = DayOne.instantiate()
    root.add_child(game)
    game.assign_berth("rice", 0, true)
    for caption in game.METHODS:
        _expect(_disabled_button(game, caption), "%s starts locked on the rice desk" % caption)
        _press_text(game, caption)
        _expect(game.method.is_empty(), "%s cannot be cited before examination" % caption)
    _expect(not _text_shown(game, "均為乾米"), "the unopened manifest is not visible in the findings")
    game.open_manual()
    _press_text(game, "合上手冊")
    for stamp in ["major_fraud", "hold", "minor_fault"]:
        game.choose_stamp(stamp)
        _expect(_disabled_button(game, "請引用已查驗的證據"), "the disabled confirm tells the player why uncited %s cannot be filed" % stamp)
        game.apply_stamp()
        _expect(game.day.pending_case.get("id") == "rice" and not game.feedback_open, "%s cannot be filed without a citation" % stamp)
    game.choose_stamp("clear")
    _press_text(game, "蓋印：放行")
    _expect(game.day.flags.has("day_1_rice_clear") and game.opened_crates.is_empty() and game.method.is_empty(), "rice can be cleared on the declaration without opening or citing anything")
    _press_text(game, "返回港口")
    game.advance(60)
    _expect(game.day.watch_stock == 10 and game.day.watch_score == -1 and _label_exists(game, "盡忠職守  -1"), "blind rice clearance costs one point with no on-time bonus")
    game.restart()
    game.assign_berth("rice", 0, true)
    var sacks: Array = game.day.inspection_for(game.day.pending_case)["sacks"]
    var dry_index := _rice_sack_index(sacks, "stained")
    var wet_index := _rice_sack_index(sacks, "wet")
    game.open_crate(dry_index)
    game.choose_method("contents")
    game.open_crate(wet_index)
    _expect(game.cited_sack == dry_index and _text_shown(game, "已引用：" + sacks[dry_index]["label"]) and _disabled_button(game, "貨單"), "an opened sack can be cited without unlocking an unopened source or moving the existing citation")
    _press_text(game, "貨物")
    _expect(game.method == "contents" and game.cited_sack == wet_index and _text_shown(game, "已引用：" + sacks[wet_index]["label"]), "tapping cargo with a different opened sack in view replaces the citation")
    _press_text(game, "貨物")
    _expect(game.method.is_empty() and game.cited_sack == -1 and not _text_shown(game, "已引用："), "tapping the cited sack again withdraws its citation")
    game.open_crate(dry_index)
    _press_text(game, "返回驗貨桌")
    game.choose_method("contents")
    var unopened := 0
    while unopened in [dry_index, wet_index]:
        unopened += 1
    game.day.rule_with_method("major_fraud", "contents", unopened)
    _expect(game.day.pending_case.get("id") == "rice", "the model rejects a citation to a still-closed sack")
    game.manual_seen = true
    game.choose_stamp("major_fraud")
    game.apply_stamp()
    _expect(game.day.watch_score == 0 and game.day.flags.has("day_1_rice_clear"), "a fine citing a dry sack cannot borrow proof from an opened wet sack")
    game.restart()
    game.assign_berth("porcelain", 0, true)
    _press_text(game, "聽取船長陳述")
    _expect(_disabled_button(game, "證詞") and _disabled_button(game, "貨單"), "the introductory statement does not substitute for either source")
    _press_text(game, "查驗封印與過磅")
    var seal_plate_visible := false
    for picture: TextureRect in game.find_children("*", "TextureRect", true, false):
        if picture.texture != null and picture.texture.resource_path == "res://assets/inspection/lot-seven-exterior.png" and picture.is_visible_in_tree():
            seal_plate_visible = true
    _expect(seal_plate_visible and not _disabled_button(game, "重量") and not _disabled_button(game, "封印"), "the porcelain exterior plate immediately uncovers its weights and seal marks")
    _press_text(game, "封印")
    _expect(game.method == "marks" and not game.detail_open, "visible porcelain seals can be cited without opening the full reading")
    _press_text(game, "查看完整證據")
    _press_text(game, "返回驗貨桌")
    _expect(not _disabled_button(game, "封印") and _disabled_button(game, "證詞") and _disabled_button(game, "貨單"), "the full exterior reading preserves seal access without unlocking other sources")
    _expect(_accessible_button(game, "聽取完整證詞") == null, "full testimony is not offered before questioning the crew")
    _press_text(game, "詢問船員")
    _check_full_testimony(game)
    _press_text(game, "查閱完整貨單")
    _press_text(game, "返回驗貨桌")
    _expect(not _disabled_button(game, "證詞") and not _disabled_button(game, "貨單") and _disabled_button(game, "貨物"), "testimony and manifest unlock independently of cargo")
    _press_text(game, "貨單")
    _expect(game.method == "manifest", "the uncovered manifest citation replaces the selected seals")
    game.open_manual()
    _press_text(game, "合上手冊")
    game.choose_stamp("clear")
    _press_text(game, "貨單")
    _expect(game.method.is_empty() and not _disabled_button(game, "貨單"), "tapping the selected manifest withdraws it without hiding evidence")
    _press_text(game, "蓋印：放行")
    _expect(game.day.flags.has("case_001_clear") and game.opened_crates.is_empty() and game.last_feedback.contains("未引用"), "withdrawing a citation restores clearance without citing evidence or opening cargo")
    game.queue_free()
    await process_frame


func _partial_cargo_citations() -> void:
    for example in [
        ["cloth", 120, "開封甲包", "20匹", "clear", true, "開封乙包"],
        ["cloth", 120, "開封乙包", "兩匹並未縫在一起", "clear", true, ""],
        ["cloth", 120, "開封甲包", "20匹", "clear", false, ""],
        ["resin", 60, "開封第11箱乳香", "箱內沒有別的東西", "hold", false, ""],
        ["resin", 60, "開封無編號箱", "法里德", "hold", true, ""],
        ["pepper", 0, "開封一號胡椒袋", "袋底沒有積水", "clear", false, ""],
    ]:
        var game = DayOne.instantiate()
        root.add_child(game)
        if example[1] > 0:
            game.assign_berth("rice", 0, false)
            game.assign_berth("pepper", 1, false)
            game.advance(example[1])
        game.assign_berth(example[0], 1, true)
        _expect(_disabled_button(game, "貨物"), "%s cannot cite unopened packages" % example[0])
        _press_accessible(game, example[2])
        _expect(_text_shown(game, example[3]) and not _disabled_button(game, "貨物"), "%s can cite the visible finding immediately" % example[2])
        _expect(_disabled_button(game, "重量") and _disabled_button(game, "證詞"), "%s does not unlock unexamined exterior evidence or testimony" % example[2])
        _press_text(game, "貨物")
        _expect(game.method == "contents", "%s accepts the cargo citation" % example[2])
        if not example[6].is_empty():
            _press_accessible(game, example[6])
            _expect(not _disabled_button(game, "貨物") and _disabled_button(game, "重量"), "both cloth packages can be cited without the exterior check")
        game.open_manual()
        _press_text(game, "合上手冊")
        var inspection: Dictionary = game.day.inspection_for(game.day.pending_case)
        var score: int = game.day.watch_score
        game.choose_stamp(example[4])
        game.apply_stamp()
        var supported: bool = example[5]
        _expect(game.day.pending_case.is_empty() and (game.last_feedback == inspection["hidden_truth"]["success"]) == supported, "%s receives credit only if the findings support the ruling" % example[2])
        if example[0] == "cloth":
            _expect(game.day.watch_score - score == (1 if supported else 0), "%s earns the correct-stamp point only when bundle 乙 was inspected" % example[2])
        game.queue_free()
        await process_frame


func _check_full_testimony(game: Control) -> void:
    var inspection: Dictionary = game.day.inspection_for(game.day.pending_case)
    var evidence: Dictionary = inspection["evidence"][2]
    var start: int = game.day.minute_of_day
    _expect(game.desk_speaker == "船員" and game.desk_dialogue != evidence["text"], "questioning the crew first shows the short testimony")
    _press_accessible(game, "聽取完整證詞")
    var bubble := game.find_child("CaptainSpeechBubble", true, false)
    _expect(not game.detail_open and bubble != null and _text_shown(bubble, evidence["text"]) and game.day.minute_of_day == start + 2, "the full authored testimony is available in the speech bubble at the document cost")
    _press_accessible(game, "聽取完整證詞")
    _expect(game.day.minute_of_day == start + 2, "rereading the full testimony is free")


func _disabled_button(node: Node, caption: String) -> bool:
    for button: Button in node.find_children("*", "Button", true, false):
        if button.text == caption:
            return button.disabled
    _expect(false, "button %s exists" % caption)
    return false


func _harbour_clock_steps() -> void:
    var game = DayOne.instantiate()
    root.add_child(game)
    game.assign_berth("rice", 0, false)
    _expect(not _disabled_button(game, "推進一分鐘") and not _disabled_button(game, "推進五分鐘"), "both smaller clock steps are available in the harbour")
    _press_text(game, "推進一分鐘")
    _expect(game.day.minute_of_day == 541 and game.day.ship_at_berth(0)["remaining"] == 59, "the one-minute button advances the clock and unloading by exactly one minute")
    _press_text(game, "港務記事")
    for caption in ["推進一分鐘", "推進五分鐘", "推進十五分鐘"]:
        _expect(_disabled_button(game, caption), "%s is disabled while the notes are open" % caption)
        _press_text(game, caption)
    _expect(game.day.minute_of_day == 541, "advance callbacks cannot tick the harbour while a modal is open")
    _press_text(game, "返回港口")
    game.advance(57)
    _expect(game.day.minute_of_day == 598 and game.day.completed == 0, "the rice ship has two minutes of unloading left")
    _press_text(game, "推進五分鐘")
    _expect(game.day.minute_of_day == 603 and game.day.completed == 1 and game.day.ship_at_berth(0).is_empty(), "the five-minute button advances exactly five minutes and resolves unloading within the step")
    _expect(_label_containing(game, "貨物已卸妥，可以安排下一艘船靠泊"), "the small step reports unloading completion")
    game.advance(9)
    _press_text(game, "推進五分鐘")
    _expect(game.day.minute_of_day == 617 and game._waiting_ship("pepper").is_empty() and game.day.flags.has("pepper_unhappy_departure"), "the five-minute button processes the pepper ship's 10:15 departure within the step")
    game.queue_free()
    await process_frame


func _harbour_status_routing() -> void:
    var game = DayOne.instantiate()
    root.add_child(game)
    game.assign_berth("rice", 0, false)
    await process_frame
    var status: Control = game.surface.get_node("Berth0/UnloadingStatus")
    var other: Control = game.surface.get_node("Berth1")
    _expect(not status.get_global_rect().intersects(other.get_global_rect()), "berth 1's unloading status never covers berth 2's drop target")
    await _drag(_anchor_point(game, 1), status.get_global_rect().get_center())
    _expect(game.day.ship_at_berth(1).is_empty() and game.day.waiting.size() == 2, "dropping on berth 1's status cannot silently berth a ship at berth 2")
    game.queue_free()
    await process_frame


func _berthed_hull_routing() -> void:
    var game = DayOne.instantiate()
    root.add_child(game)
    game.request_berth("porcelain", 1)
    await process_frame
    var target: Control = game.surface.get_node("Berth1")
    var hull: Control = target.find_children("*", "TextureRect", false, false)[0]
    var other: Control = game.surface.get_node("Berth0")
    _expect(not hull.get_global_rect().intersects(other.get_global_rect()), "a docked hull never draws inside the other berth's drop target")
    await _drag(_anchor_point(game, 0), hull.get_global_rect().position + Vector2(115, 20))
    _expect(game.day.ship_at_berth(0).is_empty() and game.day.ship_at_berth(1).get("id") == "porcelain" and game.day.waiting.size() == 2, "dropping onto an occupied hull cannot dock the incoming ship at the other berth")
    game.queue_free()
    await process_frame


func _anchor_point(game: Control, slot: int) -> Vector2:
    return game.surface.position + game.ANCHOR_POS[slot] + Vector2(115, 75)


func _berth_point(game: Control, slot: int) -> Vector2:
    return game.surface.position + game.BERTH_POS[slot] + Vector2(140, 83)


func _drag(from: Vector2, to: Vector2) -> void:
    var motion := InputEventMouseMotion.new()
    motion.position = from
    root.push_input(motion)
    await process_frame
    var press := InputEventMouseButton.new()
    press.position = from
    press.button_index = MOUSE_BUTTON_LEFT
    press.pressed = true
    root.push_input(press)
    await process_frame
    for step in range(1, 8):
        motion = InputEventMouseMotion.new()
        motion.position = from.lerp(to, step / 7.0)
        motion.relative = (to - from) / 7.0
        motion.button_mask = MOUSE_BUTTON_MASK_LEFT
        root.push_input(motion)
        await process_frame
    press = InputEventMouseButton.new()
    press.position = to
    press.button_index = MOUSE_BUTTON_LEFT
    press.pressed = false
    root.push_input(press)
    await process_frame


func _closing_help_focus() -> void:
    var game = DayOne.instantiate()
    root.add_child(game)
    game.advance(int(game.day.scenario["end_minute"]) - game.day.minute_of_day)
    _press_accessible(game, "盡忠職守說明")
    var close: Button
    var replay: Button
    for button: Button in game.find_children("*", "Button", true, false):
        if button.text == "關閉說明":
            close = button
        elif button.text == "重玩第一日":
            replay = button
    _expect(close != null and replay != null, "closing-screen duty help and replay controls exist")
    if close != null and replay != null:
        _expect(replay.disabled and replay.focus_mode == Control.FOCUS_NONE and root.gui_get_focus_owner() == close, "duty help starts with keyboard focus and disables the controls behind it")
        await _gui_key(KEY_TAB, true)
        _expect(root.gui_get_focus_owner() == close, "Shift+Tab cannot focus the replay button behind duty help")
        await _gui_key(KEY_ENTER)
        _expect(game.day.closed() and not game.detail_open, "Enter closes duty help without replaying the completed watch")
        _press_text(game, "重玩第一日")
        _expect(not game.day.closed(), "replay is available again after closing duty help")
    game.queue_free()
    await process_frame


func _gui_key(key: Key, shift := false) -> void:
    var event := InputEventKey.new()
    event.keycode = key
    event.shift_pressed = shift
    event.pressed = true
    root.push_input(event)
    await process_frame
    event.pressed = false
    root.push_input(event)
    await process_frame


func _button_exists(node: Node, caption: String) -> bool:
    for button in node.find_children("*", "Button", true, false):
        if button.text == caption:
            return true
    return false


func _accessible_button(node: Node, caption: String) -> Button:
    for button in node.find_children("*", "Button", true, false):
        if button.accessibility_name == caption and button.is_visible_in_tree():
            return button
    return null


func _has_painting(node: Node, path: String, dimensions: Vector2) -> bool:
    return node.find_children("*", "TextureRect", true, false).any(
        func(picture: TextureRect) -> bool: return picture.texture != null and picture.texture.resource_path == path and picture.texture.get_size() == dimensions
    )


func _sack_paint(node: Node, caption: String) -> Texture2D:
    var button := _accessible_button(node, caption)
    return button.get_child(0).get("paint") if button != null else null


func _press_accessible(node: Node, caption: String) -> void:
    var button := _accessible_button(node, caption)
    _expect(button != null, "button %s exists" % caption)
    if button != null:
        button.pressed.emit()


func _expired_rice_reminder() -> void:
    var game = DayOne.instantiate()
    root.add_child(game)
    _expect(_label_containing(game, "兩船共用十五分鐘查驗，蓋印才卸貨"), "the shared inspection-time reminder is present before the opening tide")
    game.advance(75)
    _expect(game.day.minute_of_day == 615 and game.day.rice == 0, "the missed-rice path reaches its 10:15 departure tide")
    _expect(not _label_containing(game, "兩船共用十五分鐘查驗") and _label_containing(game, "米船已離港"), "the expired reminder changes to the departed status")
    _expect(_label_containing(game, "爪哇米船已離港，未能及時靠泊") and not _label_containing(game, "未能及時蓋印"), "a ship that never berthed is not reported as having missed a stamp")
    _press_text(game, "港口同僚")
    _expect(game.notes_open and game.notes_id == "day_01_turn_of_the_monsoon", "the colleague still opens the full briefing after the tide")
    game.queue_free()
    await process_frame


func _timing_and_departure() -> void:
    var game = DayOne.instantiate()
    root.add_child(game)
    game.request_berth("rice", 0)
    _press_text(game, "不必再教")
    game.inspect_berth(0)
    _expect(not _button_exists(game, "不必再教") and not _label_containing(game, "翻閱手冊則不計時"), "dismissing the berth tip also disables later inspection teaching")
    _press_accessible(game, "開封二十四號袋")
    _expect(game.opened_crates.has(23) and game.day.minute_of_day == 545, "a last-row sack can be the first sample")
    _press_text(game, "聽取船長陳述")
    _expect(game.day.minute_of_day == 548 and not game.detail_open and game.day.pending_case["remaining"] == 60 and _text_shown(game, "米袋共二十四袋"), "the captain costs three minutes and answers in-world without starting unloading")
    _press_text(game, "聽取船長陳述")
    _expect(game.day.minute_of_day == 548, "revisiting an introduction costs nothing")
    _press_text(game, "詢問船員")
    _expect(game.day.minute_of_day == 553 and game.viewed.has("testimony") and not game.detail_open and _text_shown(game, "昨夜下過大雨"), "crew questions cost five minutes and uncover testimony in the speech bubble")
    _press_text(game, "查閱完整貨單")
    _expect(game.day.minute_of_day == 555 and game.viewed.has("manifest"), "reading the manifest costs two minutes and uncovers the declaration")
    _press_text(game, "返回驗貨桌")
    game.open_manual()
    _expect(game.day.minute_of_day == 555 and game.manual_open, "the first manual consult does not advance time")
    _press_text(game, "合上手冊")
    _expect(_label_containing(game, "可選擇已查驗的證據引用") and not _label_containing(game, "請先查驗"), "after opening a sack and reading the manual, the desk invites citing evidence already uncovered")
    game.choose_stamp("clear")
    game.apply_stamp()
    _expect(game.day.completed == 0 and game.day.ship_at_berth(0)["remaining"] == 60 and game.day.duty == 0 and game.day.watch_stock == 12, "stamping at the latest start permits unloading but does not settle trade")
    _expect(_text_shown(game, "卸貨完成後會向您報告"), "the stamp confirmation reports that unloading is still ahead")
    _expect(not _button_exists(game, "不必再教") and not _label_containing(game, "卸妥後，結果會反映"), "dismissing teaching lasts through stamping")
    _press_text(game, "返回港口")
    game.advance(50)
    _expect(game.day.minute_of_day == 605 and _label_containing(game, "金豐號已來不及卸貨"), "at 10:05 the colleague identifies the 11:00 ship that cannot unload in time")
    _expect(not game.drop_block("porcelain", 0).is_empty() and _accessible_button(game, "請金豐號離港") != null, "an impossible berth has an explicit departure action")
    var score: int = game.day.watch_score
    _press_accessible(game, "請金豐號離港")
    _expect(game.day.flags.has("porcelain_requested_departure") and not game.day.flags.has("porcelain_unhappy_departure") and game.day.watch_score == score - 1 and game.day.duty == 0, "requesting departure loses its tax and costs one point instead of two")
    _expect(game._waiting_ship("porcelain").is_empty() and _accessible_button(game, "請金豐號離港") == null, "departing immediately frees the anchorage and removes the action")
    _expect(_label_containing(game, "大人，已請金豐號離港。未能收稅，盡忠職守減一分。") and not _label_containing(game, "米船已離港"), "when asked to leave, the porcelain ship replaces the stale rice status on the colleague card")
    game.advance(10)
    _expect(game.day.completed == 1 and game.day.duty == 8 and game.day.watch_stock == 10, "a stamp at the latest start completes unloading at the tide")
    game.queue_free()
    await process_frame


func _declaration_during_other_inspection() -> void:
    var game = DayOne.instantiate()
    root.add_child(game)
    game.advance(15)
    game.request_berth("rice", 0)
    game.request_berth("porcelain", 1)
    game.advance(45)
    game.inspect_berth(1)
    _expect(game.day.minute_of_day == 600 and game.day.pending_case.get("id") == "porcelain", "porcelain inspection starts while the untouched rice ship waits for its own ruling")
    _press_text(game, "聽取船長陳述")
    _press_text(game, "查驗封印與過磅")
    _press_text(game, "詢問船員")
    _press_text(game, "查閱完整貨單")
    _press_text(game, "返回驗貨桌")
    game.open_manual()
    _press_text(game, "合上手冊")
    game.show_evidence(2, true)
    _expect(game.day.minute_of_day == 614 and game.day.ship_at_berth(0)["remaining"] == 60 and game.day.duty == 0, "rice has not unloaded one minute before its tide")
    game.show_evidence(1, true)
    _expect(game.day.minute_of_day == 616 and game.day.pending_case.get("id") == "porcelain" and game.detail_open, "a normal evidence action crosses the rice tide without closing or clearing porcelain")
    _expect(not game.day.flags.has("day_1_rice_clear") and game.day.flags.has("rice_unhappy_departure") and game.day.ship_at_berth(0).is_empty(), "the untouched rice ship leaves at its own tide without a ruling even from another desk")
    _expect(game.day.duty == 0 and game.day.watch_stock == 12, "rice never settles tax or stock without a ruling")
    game.restart()
    game.request_berth("rice", 0)
    game.request_berth("porcelain", 1)
    game.advance(60)
    _expect(game.day.duty == 0 and game.day.awaiting_inspection().size() == 2 and game._next_bell_minute() == 610, "the bell ignores the hypothetical unloading finish of unruled ships")
    game.advance(15)
    _expect(game.day.flags.has("rice_unhappy_departure") and game.day.ship_at_berth(1).get("inspection_open", false), "the first tide loses only the unruled rice ship")
    game.advance(45)
    _expect(game.day.flags.has("porcelain_unhappy_departure") and not game.day.flags.has("case_001_clear") and game.day.duty == 0 and game.day.completed == 0, "the other unruled ship also leaves without auto-clear")
    game.queue_free()
    await process_frame


func _non_rice_tide() -> void:
    var game = DayOne.instantiate()
    root.add_child(game)
    game.assign_berth("rice", 0, false)
    game.assign_berth("pepper", 1, false)
    game.advance(175)
    game.request_berth("resin", 0)
    game.advance(60)
    game.inspect_berth(0)
    _expect(game.day.minute_of_day == 775 and game.day.pending_case.get("id") == "resin" and _label_containing(game, "再花五分鐘查驗便來不及蓋印"), "the colleague warns before a non-rice package would take the watch to the tide")
    game.open_crate(0)
    _expect(game.day.minute_of_day == 780 and game.day.pending_case.is_empty() and game.day.flags.has("resin_unhappy_departure"), "a non-rice inspection that misses the tide loses the ship before it can be stamped")
    game.queue_free()
    await process_frame


func _label_containing(node: Node, fragment: String) -> bool:
    for label in node.find_children("*", "Label", true, false):
        if label.text.contains(fragment):
            return true
    return false


func _text_shown(node: Node, part: String) -> bool:
    for label in node.find_children("*", "Label", true, false):
        if (label as Label).text.contains(part):
            return true
    return false


func _press_text(node: Node, caption: String) -> void:
    for button: Button in node.find_children("*", "Button", true, false):
        if button.text == caption:
            button.pressed.emit()
            return
    for button in node.find_children("*", "Button", true, false):
        if _label_containing(button, caption):
            (button as Button).pressed.emit()
            return
    _expect(false, "button %s exists" % caption)


func _label_exists(node: Node, caption: String) -> bool:
    for label in node.find_children("*", "Label", true, false):
        if label.text == caption:
            return true
    return false


func _expect(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error("FAILED: " + message)
