extends Control

const PuzzleBank = preload("res://scripts/puzzle_bank.gd")
const TOTAL_QUESTIONS := 10
const LEVEL_BUTTON_MIN_HEIGHT := 58

var language := "en"
var question_index := 0
var score := 0
var answered := false
var last_answer_correct := false

var puzzles := [
    {"q": "2, 4, 6, 8, ?", "a": 10, "o": [9, 10, 12, 14], "hint": "Add 2 each time.", "hint_sw": "Ongeza 2 kila mara."},
    {"q": "3, 6, 12, 24, ?", "a": 48, "o": [36, 42, 48, 54], "hint": "Double the previous number.", "hint_sw": "Zidisha namba iliyotangulia mara mbili."},
    {"q": "5, 10, 15, 20, ?", "a": 25, "o": [22, 25, 30, 35], "hint": "Add 5 each time.", "hint_sw": "Ongeza 5 kila mara."},
    {"q": "1, 1, 2, 3, 5, ?", "a": 8, "o": [6, 7, 8, 9], "hint": "Add the previous two numbers.", "hint_sw": "Jumlisha namba mbili zilizotangulia."},
    {"q": "100, 90, 80, 70, ?", "a": 60, "o": [50, 55, 60, 65], "hint": "Subtract 10 each time.", "hint_sw": "Punguza 10 kila mara."},
    {"q": "2, 5, 8, 11, ?", "a": 14, "o": [12, 13, 14, 15], "hint": "Add 3 each time.", "hint_sw": "Ongeza 3 kila mara."},
    {"q": "1, 4, 9, 16, ?", "a": 25, "o": [20, 24, 25, 36], "hint": "These are square numbers.", "hint_sw": "Hizi ni namba za mraba."},
    {"q": "64, 32, 16, 8, ?", "a": 4, "o": [2, 4, 6, 8], "hint": "Divide by 2 each time.", "hint_sw": "Gawanya kwa 2 kila mara."},
    {"q": "7, 14, 21, 28, ?", "a": 35, "o": [32, 35, 36, 42], "hint": "Add 7 each time.", "hint_sw": "Ongeza 7 kila mara."},
    {"q": "2, 3, 5, 8, 12, ?", "a": 17, "o": [15, 16, 17, 18], "hint": "The added amount increases by 1.", "hint_sw": "Kiasi kinachoongezwa huongezeka kwa 1."}
]

var root_box: VBoxContainer
var language_button: Button
var title_label: Label
var subtitle_label: Label
var progress_label: Label
var question_label: Label
var hint_label: Label
var feedback_label: Label
var answer_buttons: Array[Button] = []
var next_button: Button
var score_label: Label
var home_panel: Control
var home_title_label: Label
var home_tagline_label: Label
var play_button: Button
var word_button: Button
var memory_button: Button
var how_button: Button
var settings_button: Button
var about_button: Button
var home_button: Button
var level_panel: Control
var level_title_label: Label
var level_home_button: Button
var level_language_button: Button
var level_buttons: Array[Button] = []
var level_description_labels: Array[Label] = []

func _ready() -> void:
    _build_interface()
    _build_home_screen()
    _build_level_screen()
    _show_home_screen()

func _tr(key: String) -> String:
    var words = {
        "en": {
            "subtitle": "THINK • PLAY • CHALLENGE YOURSELF",
            "daily": "NUMBER CHALLENGE",
            "instruction": "Find the missing number in the sequence.",
            "hint": "HINT",
            "correct": "Correct! Great thinking.",
            "wrong": "Not quite. The correct answer is %s.",
            "next": "NEXT PUZZLE",
            "finish": "SEE MY RESULTS",
            "play_again": "PLAY AGAIN",
            "complete": "Challenge complete!",
            "score": "Your score: %s / %s",
            "excellent": "Excellent work!",
            "good": "Good effort! Keep practising.",
            "try_again": "Every puzzle is a chance to learn.",
            "language": "Kiswahili",
            "question": "Puzzle %s of %s",
            "home": "AFRIMIND",
            "choose_level": "CHOOSE YOUR LEVEL",
            "level_beginner": "BEGINNER",
            "level_easy": "EASY",
            "level_intermediate": "INTERMEDIATE",
            "level_advanced": "ADVANCED",
            "level_expert": "EXPERT",
            "level_desc_beginner": "One simple step each time.",
            "level_desc_easy": "Bigger steps, multiplying or dividing by 2 or 3, and well-known patterns.",
            "level_desc_intermediate": "Multiplying or dividing by 4 or more, squares, cubes, and steps that take turns or grow.",
            "level_desc_advanced": "Multiplying then adding, bigger cubes, large products and changing steps.",
            "level_desc_expert": "The toughest sequences. Think carefully.",
            "level_current": "Level: %s",
            "change_level": "CHANGE LEVEL",
            "back_home": "HOME",
            "round_unavailable": "No puzzles for this level yet.",
            "how_title": "HOW TO PLAY",
            "how_body": "Choose a level, then answer %d number-sequence puzzles. Pick one of four answers. Each correct answer earns 1 point. Use the hint if you get stuck.",
            "about_title": "ABOUT AFRIMIND",
            "about_body": "AfriMind is a collection of fun brain games designed to help you think, learn and challenge yourself. The Number Challenge has five levels, with %d puzzles in each round."
        },
        "sw": {
            "subtitle": "FIKIRI • CHEZA • JARIBU UWEZO WAKO",
            "daily": "FUMBO LA NAMBARI",
            "instruction": "Tafuta namba inayokosekana kwenye mfuatano.",
            "hint": "KIDOKEZO",
            "correct": "Sahihi! Umefikiria vizuri.",
            "wrong": "Umekosea. Jibu sahihi ni %s.",
            "next": "FUMBO LINALOFUATA",
            "finish": "ANGALIA MATOKEO",
            "play_again": "CHEZA TENA",
            "complete": "Changamoto imekamilika!",
            "score": "Alama zako: %s / %s",
            "excellent": "Hongera sana!",
            "good": "Umejitahidi! Endelea kufanya mazoezi.",
            "try_again": "Kila fumbo ni nafasi ya kujifunza.",
            "language": "English",
            "question": "Fumbo %s kati ya %s",
            "home": "AFRIMIND",
            # Kiswahili pending native-speaker review (task 15.3)
            "choose_level": "CHAGUA KIWANGO CHAKO",
            "level_beginner": "MWANZO",
            "level_easy": "RAHISI",
            "level_intermediate": "WASTANI",
            "level_advanced": "YA JUU",
            "level_expert": "MTAALAMU",
            "level_desc_beginner": "Hatua moja rahisi kila mara.",
            "level_desc_easy": "Hatua kubwa zaidi, kuzidisha au kugawanya kwa 2 au 3, na mifumo maarufu.",
            "level_desc_intermediate": "Kuzidisha au kugawanya kwa 4 au zaidi, namba za mraba, namba za mchemraba, na hatua zinazopokezana au kuongezeka.",
            "level_desc_advanced": "Kuzidisha kisha kuongeza, namba kubwa za mchemraba, matokeo makubwa ya kuzidisha, na hatua zinazobadilika.",
            "level_desc_expert": "Mfuatano mgumu zaidi. Fikiria kwa makini.",
            "level_current": "Kiwango: %s",
            "change_level": "BADILISHA KIWANGO",
            "back_home": "NYUMBANI",
            "round_unavailable": "Hakuna vitendawili vya kiwango hiki bado.",
            "how_title": "JINSI YA KUCHEZA",
            "how_body": "Chagua kiwango, kisha jibu vitendawili %d vya mfuatano wa namba. Chagua jibu moja kati ya manne. Kila jibu sahihi hupata alama 1. Tumia dokezo ukikwama.",
            "about_title": "KUHUSU AFRIMIND",
            "about_body": "AfriMind ni michezo ya kufikirisha inayokusaidia kujifunza na kujiburudisha. Changamoto ya Namba ina viwango vitano, na kila raundi ina mafumbo %d."
        }
    }
    return words[language].get(key, key)

func _build_interface() -> void:
    var bg := ColorRect.new()
    bg.color = Color("#091326")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 34)
    margin.add_theme_constant_override("margin_right", 34)
    margin.add_theme_constant_override("margin_top", 36)
    margin.add_theme_constant_override("margin_bottom", 36)
    add_child(margin)

    root_box = VBoxContainer.new()
    root_box.add_theme_constant_override("separation", 20)
    margin.add_child(root_box)

    var top := HBoxContainer.new()
    top.alignment = BoxContainer.ALIGNMENT_END
    root_box.add_child(top)

    home_button = Button.new()
    home_button.text = "HOME"
    home_button.pressed.connect(_show_home_screen)
    top.add_child(home_button)

    language_button = Button.new()
    language_button.text = "Kiswahili"
    language_button.pressed.connect(_toggle_language)
    top.add_child(language_button)

    title_label = Label.new()
    title_label.text = "AFRIMIND"
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_label.add_theme_font_size_override("font_size", 38)
    title_label.add_theme_color_override("font_color", Color("#F8C547"))
    root_box.add_child(title_label)

    subtitle_label = Label.new()
    subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle_label.add_theme_font_size_override("font_size", 13)
    subtitle_label.add_theme_color_override("font_color", Color("#B8C4D9"))
    root_box.add_child(subtitle_label)

    var spacer := Control.new()
    spacer.custom_minimum_size.y = 18
    root_box.add_child(spacer)

    var card := PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#14233D")
    style.set_corner_radius_all(22)
    style.content_margin_left = 24
    style.content_margin_right = 24
    style.content_margin_top = 26
    style.content_margin_bottom = 26
    card.add_theme_stylebox_override("panel", style)
    root_box.add_child(card)

    var card_box := VBoxContainer.new()
    card_box.name = "CardVBox"
    card_box.add_theme_constant_override("separation", 18)
    card.add_child(card_box)

    progress_label = Label.new()
    progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    progress_label.add_theme_color_override("font_color", Color("#F8C547"))
    progress_label.add_theme_font_size_override("font_size", 15)
    card_box.add_child(progress_label)

    var category := Label.new()
    category.text = "✦"
    category.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    category.add_theme_color_override("font_color", Color("#F8C547"))
    category.add_theme_font_size_override("font_size", 25)
    card_box.add_child(category)

    question_label = Label.new()
    question_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    question_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    question_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    question_label.add_theme_font_size_override("font_size", 31)
    question_label.add_theme_color_override("font_color", Color.WHITE)
    question_label.custom_minimum_size.y = 100
    card_box.add_child(question_label)

    var instruction := Label.new()
    instruction.name = "InstructionLabel"
    instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    instruction.add_theme_color_override("font_color", Color("#B8C4D9"))
    instruction.add_theme_font_size_override("font_size", 15)
    card_box.add_child(instruction)

    hint_label = Label.new()
    hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint_label.add_theme_color_override("font_color", Color("#F8C547"))
    hint_label.add_theme_font_size_override("font_size", 14)
    card_box.add_child(hint_label)

    var options_grid := GridContainer.new()
    options_grid.columns = 2
    options_grid.add_theme_constant_override("h_separation", 12)
    options_grid.add_theme_constant_override("v_separation", 12)
    card_box.add_child(options_grid)

    for i in range(4):
        var answer_button := Button.new()
        answer_button.custom_minimum_size = Vector2(0, 64)
        answer_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        answer_button.add_theme_font_size_override("font_size", 22)
        answer_button.add_theme_color_override("font_color", Color.WHITE)
        answer_button.add_theme_stylebox_override("normal", _button_style("#263B5D"))
        answer_button.add_theme_stylebox_override("hover", _button_style("#35527B"))
        answer_button.add_theme_stylebox_override("pressed", _button_style("#F8C547"))
        answer_button.pressed.connect(_on_answer_pressed.bind(i))
        options_grid.add_child(answer_button)
        answer_buttons.append(answer_button)

    feedback_label = Label.new()
    feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    feedback_label.custom_minimum_size.y = 42
    feedback_label.add_theme_font_size_override("font_size", 16)
    feedback_label.add_theme_color_override("font_color", Color("#F8C547"))
    card_box.add_child(feedback_label)

    next_button = Button.new()
    next_button.custom_minimum_size.y = 58
    next_button.add_theme_font_size_override("font_size", 16)
    next_button.add_theme_color_override("font_color", Color("#091326"))
    next_button.add_theme_stylebox_override("normal", _button_style("#F8C547"))
    next_button.add_theme_stylebox_override("hover", _button_style("#FFD66B"))
    next_button.pressed.connect(_on_next_pressed)
    card_box.add_child(next_button)

    var bottom_spacer := Control.new()
    bottom_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
    root_box.add_child(bottom_spacer)

    score_label = Label.new()
    score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    score_label.add_theme_color_override("font_color", Color("#B8C4D9"))
    score_label.add_theme_font_size_override("font_size", 14)
    root_box.add_child(score_label)

    _update_language_text()

func _button_style(hex_color: String) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = Color(hex_color)
    s.set_corner_radius_all(14)
    s.content_margin_top = 10
    s.content_margin_bottom = 10
    return s

func _get_hint(puzzle: Dictionary) -> String:
    return puzzle["hint"] if language == "en" else puzzle["hint_sw"]

func _update_language_text() -> void:
    subtitle_label.text = _tr("subtitle")
    language_button.text = _tr("language")
    home_button.text = "NYUMBANI" if language == "sw" else "HOME"
    score_label.text = _tr("score") % [score, TOTAL_QUESTIONS]
    var instruction = get_node_or_null("MarginContainer/VBoxContainer/PanelContainer/CardVBox/InstructionLabel")
    if instruction:
        instruction.text = _tr("instruction")
    if question_index < TOTAL_QUESTIONS:
        progress_label.text = _tr("question") % [question_index + 1, TOTAL_QUESTIONS]
        hint_label.text = _tr("hint") + ": " + _get_hint(puzzles[question_index])
    else:
        progress_label.text = _tr("complete")
    next_button.text = _tr("next") if question_index < TOTAL_QUESTIONS - 1 else _tr("finish")
    if answered and question_index < TOTAL_QUESTIONS:
        var p = puzzles[question_index]
        if last_answer_correct:
            feedback_label.text = _tr("correct")
            feedback_label.add_theme_color_override("font_color", Color("#72E0A2"))
        else:
            feedback_label.text = _tr("wrong") % p["a"]
            feedback_label.add_theme_color_override("font_color", Color("#FF8B8B"))

func _show_question() -> void:
    answered = false
    for b in answer_buttons:
        b.visible = true
    if question_index >= TOTAL_QUESTIONS:
        _show_results()
        return
    var p = puzzles[question_index]
    progress_label.text = _tr("question") % [question_index + 1, TOTAL_QUESTIONS]
    question_label.text = p["q"]
    hint_label.text = _tr("hint") + ": " + _get_hint(p)
    feedback_label.text = ""
    next_button.text = _tr("next") if question_index < TOTAL_QUESTIONS - 1 else _tr("finish")
    next_button.disabled = true
    for i in range(4):
        answer_buttons[i].text = str(p["o"][i])
        answer_buttons[i].disabled = false
        answer_buttons[i].modulate = Color.WHITE
    score_label.text = _tr("score") % [score, TOTAL_QUESTIONS]
    _update_instruction()

func _update_instruction() -> void:
    var instruction = get_node_or_null("MarginContainer/VBoxContainer/PanelContainer/CardVBox/InstructionLabel")
    if instruction:
        instruction.text = _tr("instruction")

func _on_answer_pressed(option_index: int) -> void:
    if answered:
        return
    answered = true
    var p = puzzles[question_index]
    var chosen = int(p["o"][option_index])
    var is_correct = chosen == int(p["a"])
    last_answer_correct = is_correct
    if is_correct:
        score += 1
        feedback_label.text = _tr("correct")
        feedback_label.add_theme_color_override("font_color", Color("#72E0A2"))
    else:
        feedback_label.text = _tr("wrong") % p["a"]
        feedback_label.add_theme_color_override("font_color", Color("#FF8B8B"))
    for i in range(4):
        answer_buttons[i].disabled = true
        if int(p["o"][i]) == int(p["a"]):
            answer_buttons[i].add_theme_stylebox_override("normal", _button_style("#246B50"))
        elif i == option_index and not is_correct:
            answer_buttons[i].add_theme_stylebox_override("normal", _button_style("#813F4B"))
    next_button.disabled = false
    score_label.text = _tr("score") % [score, TOTAL_QUESTIONS]

func _on_next_pressed() -> void:
    if question_index >= TOTAL_QUESTIONS:
        question_index = 0
        score = 0
    else:
        question_index += 1
    _restore_button_styles()
    _show_question()

func _restore_button_styles() -> void:
    for b in answer_buttons:
        b.add_theme_stylebox_override("normal", _button_style("#263B5D"))
        b.add_theme_stylebox_override("hover", _button_style("#35527B"))

func _show_results() -> void:
    progress_label.text = _tr("complete")
    question_label.text = _tr("score") % [score, TOTAL_QUESTIONS]
    hint_label.text = _tr("excellent") if score >= 8 else (_tr("good") if score >= 5 else _tr("try_again"))
    feedback_label.text = ""
    for b in answer_buttons:
        b.visible = false
    next_button.text = _tr("play_again")
    next_button.disabled = false
    score_label.text = "AFRIMIND"

func _toggle_language() -> void:
    language = "sw" if language == "en" else "en"
    _update_language_text()
    _refresh_home_text()
    if question_index < TOTAL_QUESTIONS and not answered:
        _show_question()
    elif question_index >= TOTAL_QUESTIONS:
        _show_results()

func _build_home_screen() -> void:
    home_panel = Control.new()
    home_panel.name = "HomeScreen"
    home_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(home_panel)

    var outer_margin := MarginContainer.new()
    outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    outer_margin.add_theme_constant_override("margin_left", 28)
    outer_margin.add_theme_constant_override("margin_right", 28)
    outer_margin.add_theme_constant_override("margin_top", 28)
    outer_margin.add_theme_constant_override("margin_bottom", 28)
    home_panel.add_child(outer_margin)

    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 14)
    outer_margin.add_child(content)

    var language_row := HBoxContainer.new()
    language_row.alignment = BoxContainer.ALIGNMENT_END
    content.add_child(language_row)
    var home_language_button := Button.new()
    home_language_button.text = "Kiswahili"
    home_language_button.pressed.connect(_toggle_language)
    language_row.add_child(home_language_button)

    home_title_label = Label.new()
    home_title_label.text = "AFRIMIND"
    home_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    home_title_label.add_theme_font_size_override("font_size", 40)
    home_title_label.add_theme_color_override("font_color", Color("#F8C547"))
    content.add_child(home_title_label)

    home_tagline_label = Label.new()
    home_tagline_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    home_tagline_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    home_tagline_label.add_theme_font_size_override("font_size", 13)
    home_tagline_label.add_theme_color_override("font_color", Color("#B8C4D9"))
    content.add_child(home_tagline_label)

    var spacer := Control.new()
    spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_child(spacer)

    play_button = _make_home_button("PLAY NUMBER CHALLENGE", true)
    play_button.pressed.connect(_on_play_pressed)
    content.add_child(play_button)

    var games_title := Label.new()
    games_title.text = "MORE CHALLENGES"
    games_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    games_title.add_theme_font_size_override("font_size", 14)
    games_title.add_theme_color_override("font_color", Color("#F8C547"))
    content.add_child(games_title)

    word_button = _make_home_button("WORD CHALLENGE  •  COMING SOON", false)
    word_button.disabled = true
    content.add_child(word_button)

    memory_button = _make_home_button("MEMORY CHALLENGE  •  COMING SOON", false)
    memory_button.disabled = true
    content.add_child(memory_button)

    var spacer_bottom := Control.new()
    spacer_bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_child(spacer_bottom)

    how_button = _make_home_button("HOW TO PLAY", false)
    how_button.pressed.connect(_show_how_to_play)
    content.add_child(how_button)

    settings_button = _make_home_button("SETTINGS / LUGHA", false)
    settings_button.pressed.connect(_toggle_language)
    content.add_child(settings_button)

    about_button = _make_home_button("ABOUT AFRIMIND", false)
    about_button.pressed.connect(_show_about)
    content.add_child(about_button)

    _refresh_home_text()

func _make_home_button(button_text: String, is_primary: bool) -> Button:
    var button := Button.new()
    button.text = button_text
    button.custom_minimum_size = Vector2(0, 52 if is_primary else 44)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.add_theme_font_size_override("font_size", 15 if is_primary else 13)
    button.add_theme_color_override("font_color", Color("#091326") if is_primary else Color.WHITE)
    button.add_theme_stylebox_override("normal", _button_style("#F8C547" if is_primary else "#263B5D"))
    button.add_theme_stylebox_override("hover", _button_style("#FFD66B" if is_primary else "#35527B"))
    button.add_theme_stylebox_override("disabled", _button_style("#1B2B43"))
    return button

func _refresh_level_text() -> void:
    if level_title_label == null:
        return
    level_title_label.text = _tr("choose_level")
    level_home_button.text = _tr("back_home")
    level_language_button.text = _tr("language")
    for index in range(level_buttons.size()):
        var level: String = PuzzleBank.LEVELS[index]
        level_buttons[index].text = _tr("level_" + level)
        level_description_labels[index].text = _tr("level_desc_" + level)

func _refresh_home_text() -> void:
    _refresh_level_text()
    if home_title_label == null:
        return
    if language == "en":
        home_tagline_label.text = "THINK • PLAY • CHALLENGE YOURSELF"
        play_button.text = "PLAY NUMBER CHALLENGE"
        word_button.text = "WORD CHALLENGE  •  COMING SOON"
        memory_button.text = "MEMORY CHALLENGE  •  COMING SOON"
        how_button.text = "HOW TO PLAY"
        settings_button.text = "SETTINGS / LANGUAGE"
        about_button.text = "ABOUT AFRIMIND"
    else:
        home_tagline_label.text = "FIKIRI • CHEZA • JARIBU UWEZO WAKO"
        play_button.text = "CHEZA CHANGAMOTO YA NAMBA"
        word_button.text = "CHANGAMOTO YA MANENO  •  HIVI KARIBUNI"
        memory_button.text = "CHANGAMOTO YA KUMBUKUMBU  •  HIVI KARIBUNI"
        how_button.text = "JINSI YA KUCHEZA"
        settings_button.text = "MIPANGILIO / LUGHA"
        about_button.text = "KUHUSU AFRIMIND"

func _show_home_screen() -> void:
    if home_panel != null:
        home_panel.visible = true
    if root_box != null:
        root_box.visible = false
    if level_panel != null:
        level_panel.visible = false

func _build_level_screen() -> void:
    level_panel = Control.new()
    level_panel.name = "LevelScreen"
    level_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    level_panel.visible = false
    add_child(level_panel)

    var outer_margin := MarginContainer.new()
    outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    outer_margin.add_theme_constant_override("margin_left", 28)
    outer_margin.add_theme_constant_override("margin_right", 28)
    outer_margin.add_theme_constant_override("margin_top", 28)
    outer_margin.add_theme_constant_override("margin_bottom", 28)
    level_panel.add_child(outer_margin)

    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 14)
    outer_margin.add_child(content)

    var top_row := HBoxContainer.new()
    top_row.add_theme_constant_override("separation", 12)
    content.add_child(top_row)

    level_home_button = _make_home_button(_tr("back_home"), false)
    level_home_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    level_home_button.pressed.connect(_show_home_screen)
    top_row.add_child(level_home_button)

    var top_spacer := Control.new()
    top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_row.add_child(top_spacer)

    level_language_button = _make_home_button(_tr("language"), false)
    level_language_button.size_flags_horizontal = Control.SIZE_SHRINK_END
    level_language_button.pressed.connect(_toggle_language)
    top_row.add_child(level_language_button)

    level_title_label = Label.new()
    level_title_label.text = _tr("choose_level")
    level_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    level_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    level_title_label.add_theme_font_size_override("font_size", 38)
    level_title_label.add_theme_color_override("font_color", Color("#F8C547"))
    content.add_child(level_title_label)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    content.add_child(scroll)

    var level_list := VBoxContainer.new()
    level_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    level_list.add_theme_constant_override("separation", 20)
    scroll.add_child(level_list)

    level_buttons.clear()
    level_description_labels.clear()
    for level in PuzzleBank.LEVELS:
        var group := VBoxContainer.new()
        group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        group.add_theme_constant_override("separation", 6)
        level_list.add_child(group)

        var level_button := _make_home_button(_tr("level_" + level), false)
        level_button.custom_minimum_size.y = LEVEL_BUTTON_MIN_HEIGHT
        level_button.add_theme_font_size_override("font_size", 15)
        level_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        group.add_child(level_button)
        level_buttons.append(level_button)
        level_button.pressed.connect(_on_level_pressed.bind(level))

        var description := Label.new()
        description.text = _tr("level_desc_" + level)
        description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        description.add_theme_font_size_override("font_size", 14)
        description.add_theme_color_override("font_color", Color("#B8C4D9"))
        group.add_child(description)
        level_description_labels.append(description)

func _show_level_screen() -> void:
    if level_panel == null:
        return
    if home_panel != null:
        home_panel.visible = false
    if root_box != null:
        root_box.visible = false
    _refresh_level_text()
    level_panel.visible = true

func _on_play_pressed() -> void:
    _show_level_screen()

func _on_level_pressed(_level: String) -> void:
    # Task 10.1 replaces this with _start_round(level).
    _start_number_game()

func _start_number_game() -> void:
    home_panel.visible = false
    if level_panel != null:
        level_panel.visible = false
    root_box.visible = true
    question_index = 0
    score = 0
    answered = false
    _restore_button_styles()
    _show_question()
    _update_language_text()

func _show_how_to_play() -> void:
    var dialog := AcceptDialog.new()
    dialog.title = "JINSI YA KUCHEZA" if language == "sw" else "HOW TO PLAY"
    dialog.dialog_text = "Jibu maswali 10 ya mfuatano wa namba. Chagua jibu moja kati ya manne. Kila jibu sahihi hupata alama 1." if language == "sw" else "Answer 10 number-sequence puzzles. Choose one of four answers. Each correct answer earns 1 point. Use the hint if you get stuck."
    add_child(dialog)
    dialog.confirmed.connect(dialog.queue_free)
    dialog.close_requested.connect(dialog.queue_free)
    dialog.popup_centered(Vector2i(420, 220))

func _show_about() -> void:
    var dialog := AcceptDialog.new()
    dialog.title = "KUHUSU AFRIMIND" if language == "sw" else "ABOUT AFRIMIND"
    dialog.dialog_text = "AfriMind ni michezo ya kufikirisha inayokusaidia kujifunza na kujiburudisha." if language == "sw" else "AfriMind is a collection of fun brain games designed to help you think, learn and challenge yourself."
    add_child(dialog)
    dialog.confirmed.connect(dialog.queue_free)
    dialog.close_requested.connect(dialog.queue_free)
    dialog.popup_centered(Vector2i(420, 220))
