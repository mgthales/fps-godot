extends Node3D

# Arena industrial assimetrica: tres rotas, galpao central e dois patios laterais.
var round_number := 1
var blue_score := 0
var red_score := 0
var money := 800
var round_active := false
var side_swapped := false
var intermission_pending := false
var round_timer: Timer
var score_label: Label
var economy_label: Label
var phase_label: Label
var shop_panel: PanelContainer
var shop_status: Label

func _ready() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _build_industrial_map()
    _create_match_hud()
    _create_shop_menu()
    round_timer = Timer.new()
    round_timer.one_shot = true
    add_child(round_timer)
    round_timer.timeout.connect(_next_round)
    _prepare_round()

func _create_match_hud() -> void:
    var hud := get_node("HUD") as CanvasLayer
    score_label = Label.new()
    score_label.position = Vector2(490, 20)
    score_label.size = Vector2(320, 36)
    score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    score_label.add_theme_font_size_override("font_size", 25)
    hud.add_child(score_label)
    economy_label = Label.new()
    economy_label.position = Vector2(24, 205)
    economy_label.add_theme_font_size_override("font_size", 20)
    hud.add_child(economy_label)
    phase_label = Label.new()
    phase_label.position = Vector2(350, 250)
    phase_label.size = Vector2(580, 170)
    phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    phase_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    phase_label.add_theme_font_size_override("font_size", 24)
    phase_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
    phase_label.visible = false
    hud.add_child(phase_label)
    var old_crosshair := hud.get_node_or_null("Crosshair")
    if old_crosshair:
        old_crosshair.visible = false
    _create_crosshair(hud)
    _update_match_hud()


func _create_shop_menu() -> void:
    var hud := get_node("HUD") as CanvasLayer
    shop_panel = PanelContainer.new()
    shop_panel.name = "BuyMenu"
    shop_panel.set_anchors_preset(Control.PRESET_CENTER)
    shop_panel.position = Vector2(-300, -285)
    shop_panel.custom_minimum_size = Vector2(600, 570)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color(0.035, 0.055, 0.075, 0.97)
    panel_style.border_color = Color(0.20, 0.48, 0.64)
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(8)
    panel_style.content_margin_left = 18
    panel_style.content_margin_right = 18
    panel_style.content_margin_top = 16
    panel_style.content_margin_bottom = 16
    shop_panel.add_theme_stylebox_override("panel", panel_style)
    hud.add_child(shop_panel)
    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 7)
    shop_panel.add_child(layout)
    var title := Label.new()
    title.text = "ARSENAL  /  FASE DE COMPRA"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 25)
    title.add_theme_color_override("font_color", Color(0.42, 0.78, 0.98))
    layout.add_child(title)
    shop_status = Label.new()
    shop_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    shop_status.add_theme_color_override("font_color", Color(1.0, 0.82, 0.38))
    layout.add_child(shop_status)
    _shop_section(layout, "ARMAS PRINCIPAIS")
    _shop_button(layout, "1   SMG          $1.200     19 dano  |  35 balas", 1)
    _shop_button(layout, "2   RIFLE         $2.700     27 dano  |  30 balas", 2)
    _shop_button(layout, "3   SHOTGUN   $1.800     72 dano  |  8 balas", 3)
    _shop_button(layout, "4   SNIPER       $4.750     85 dano  |  5 balas", 4)
    _shop_section(layout, "SECUNDÁRIA E EQUIPAMENTO")
    _shop_button(layout, "5   PISTOLA      $500        34 dano  |  15 balas", 5)
    _shop_button(layout, "6   MUNIÇÃO     $300        +90 reservas", 6)
    _shop_button(layout, "7   COLETE        $650        +50 proteção", 7)
    var close_button := Button.new()
    close_button.text = "FECHAR LOJA  [B / ESC]"
    close_button.custom_minimum_size.y = 38
    close_button.pressed.connect(_close_shop)
    layout.add_child(close_button)
    shop_panel.visible = false

func _shop_section(parent: VBoxContainer, caption: String) -> void:
    var label := Label.new()
    label.text = caption
    label.add_theme_font_size_override("font_size", 14)
    label.add_theme_color_override("font_color", Color(0.45, 0.72, 0.82))
    parent.add_child(label)

func _shop_button(parent: VBoxContainer, caption: String, option: int) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size.y = 43
    button.alignment = HORIZONTAL_ALIGNMENT_LEFT
    button.add_theme_font_size_override("font_size", 15)
    button.pressed.connect(func(): _purchase_option(option))
    parent.add_child(button)

func _create_crosshair(hud: CanvasLayer) -> void:
    var root := Control.new()
    root.name = "CrosshairRoot"
    root.set_anchors_preset(Control.PRESET_CENTER)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(root)
    for piece in ["Top", "Bottom", "Left", "Right", "Dot"]:
        var bar := ColorRect.new()
        bar.name = piece
        bar.color = Color(0.92, 0.96, 1.0, 0.95)
        bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
        root.add_child(bar)
    _position_crosshair(5.0)

func _position_crosshair(gap: float) -> void:
    var root := get_node_or_null("HUD/CrosshairRoot")
    if root == null:
        return
    root.get_node("Top").position = Vector2(-1, -gap - 8)
    root.get_node("Top").size = Vector2(2, 8)
    root.get_node("Bottom").position = Vector2(-1, gap)
    root.get_node("Bottom").size = Vector2(2, 8)
    root.get_node("Left").position = Vector2(-gap - 8, -1)
    root.get_node("Left").size = Vector2(8, 2)
    root.get_node("Right").position = Vector2(gap, -1)
    root.get_node("Right").size = Vector2(8, 2)
    root.get_node("Dot").position = Vector2(-1, -1)
    root.get_node("Dot").size = Vector2(2, 2)

func _open_shop() -> void:
    if round_active or not is_instance_valid(shop_panel):
        return
    shop_panel.visible = true
    shop_status.text = "SALDO DISPONÍVEL: $%d" % money
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _close_shop() -> void:
    if is_instance_valid(shop_panel):
        shop_panel.visible = false
    if round_active:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _purchase_option(option: int) -> void:
    if round_active:
        return
    if option <= 5:
        _buy_weapon(option)
    elif option == 6:
        _buy_ammo()
    elif option == 7:
        _buy_armor()
    shop_status.text = "SALDO DISPONÍVEL: $%d" % money

func _update_match_hud() -> void:
    if is_instance_valid(score_label):
        score_label.text = "AZUL  %d  :  %d  VERMELHO" % [blue_score, red_score]
    if is_instance_valid(economy_label):
        economy_label.text = "$ %d   |   B: LOJA" % money

func _prepare_round() -> void:
    round_active = false
    for bot in get_tree().get_nodes_in_group("bots"):
        bot.queue_free()
    var p := get_node_or_null("Player")
    if is_instance_valid(p):
        p.set("is_dead", false)
        p.set("health", p.get("max_health"))
        p.set("armor", 0.0)
        p.global_position = Vector3(0, 1, 12 if not side_swapped else -18)
        p.velocity = Vector3.ZERO
        p.remove_from_group("team_1")
        p.remove_from_group("team_2")
        p.add_to_group("team_1" if not side_swapped else "team_2")
        p.call("_update_health_hud")
        var w := p.get_node_or_null("Head/Camera3D/Weapon")
        if is_instance_valid(w):
            w.set("ammo_in_magazine", w.get("magazine_size"))
            w.set("reserve_ammo", int(w.get("magazine_size")) * 3)
            w.set("can_fire", true)
            w.set("reloading", false)
            w.call("_update_hud")
    _spawn_competitive_teams()
    phase_label.text = "ROUND %d  •  PREPARE-SE" % round_number
    phase_label.visible = true
    _open_shop()
    round_timer.start(8.0)
    _update_match_hud()

func _next_round() -> void:
    if intermission_pending:
        intermission_pending = false
        _prepare_round()
    else:
        _start_round()

func _start_round() -> void:
    round_active = true
    phase_label.visible = false
    _close_shop()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _finish_round(winner: int) -> void:
    if not round_active:
        return
    round_active = false
    if winner == 1:
        blue_score += 1
        money += 3250
        phase_label.text = "ROUND VENCIDO  +$3250"
    else:
        red_score += 1
        money += 1900
        phase_label.text = "ROUND PERDIDO  +$1900"
    phase_label.visible = true
    _update_match_hud()
    round_number += 1
    if round_number == 13:
        side_swapped = not side_swapped
        phase_label.text += "\nTROCA DE LADOS!"
    if blue_score >= 13 or red_score >= 13 or round_number > 24:
        phase_label.text = "FIM DE PARTIDA\nAZUL %d  :  %d VERMELHO\nENTER para reiniciar" % [blue_score, red_score]
        return
    intermission_pending = true
    round_timer.start(4.0)

func _on_bot_died(bot: Node) -> void:
    if not round_active:
        return
    var player_team := 2 if side_swapped else 1
    if int(bot.get("team_id")) != player_team:
        money += 300
    _check_round_end()

func on_player_eliminated() -> void:
    _check_round_end()

func _check_round_end() -> void:
    var blue_alive := 0
    var red_alive := 0
    var p := get_node_or_null("Player")
    if is_instance_valid(p) and not p.get("is_dead"):
        if p.is_in_group("team_1"):
            blue_alive += 1
        elif p.is_in_group("team_2"):
            red_alive += 1
    for bot in get_tree().get_nodes_in_group("bots"):
        if bot.get("is_dead"):
            continue
        if bot.get("team_id") == 1:
            blue_alive += 1
        else:
            red_alive += 1
    if blue_alive == 0:
        _finish_round(2)
    elif red_alive == 0:
        _finish_round(1)

func _unhandled_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    if event.keycode == KEY_ENTER and (blue_score >= 13 or red_score >= 13 or round_number > 24):
        get_tree().reload_current_scene()
    if round_active:
        return
    if event.keycode == KEY_B or event.keycode == KEY_ESCAPE:
        if is_instance_valid(shop_panel) and shop_panel.visible:
            _close_shop()
        else:
            _open_shop()

func _shop_text() -> String:
    return "LOJA DE ARMAS  |  ROUND %d\n1 - SMG: $1200 | 19 dano | rápida\n2 - RIFLE: $2700 | 27 dano | equilibrado\n3 - SHOTGUN: $1800 | 72 dano | curta distância\n4 - SNIPER: $4750 | 85 dano | longo alcance\n5 - PISTOLA: $500 | 34 dano | secundária\n6 - Munição: $300\n7 - Colete +50: $650\nB - Fechar loja" % round_number

func _buy_weapon(option: int) -> void:
    var weapon_id := ""
    var price := 0
    match option:
        1:
            weapon_id = "SMG"
            price = 1200
        2:
            weapon_id = "RIFLE"
            price = 2700
        3:
            weapon_id = "SHOTGUN"
            price = 1800
        4:
            weapon_id = "SNIPER"
            price = 4750
        5:
            weapon_id = "PISTOLA"
            price = 500
        _:
            return
    if money < price:
        phase_label.text = "DINHEIRO INSUFICIENTE\n%s custa $%d" % [weapon_id, price]
        phase_label.visible = true
        return
    money -= price
    var weapon := get_node("Player/Head/Camera3D/Weapon")
    weapon.call("equip_weapon", weapon_id)
    _update_match_hud()
    if is_instance_valid(shop_status):
        shop_status.text = "%s EQUIPADA  •  SALDO: $%d" % [weapon_id, money]

func _buy_ammo() -> void:
    if money < 300:
        phase_label.text = "DINHEIRO INSUFICIENTE"
        phase_label.visible = true
        return
    money -= 300
    var w := get_node("Player/Head/Camera3D/Weapon")
    w.set("reserve_ammo", int(w.get("reserve_ammo")) + 90)
    w.call("_update_hud")
    _update_match_hud()
    if is_instance_valid(shop_status):
        shop_status.text = "MUNIÇÃO COMPRADA  •  SALDO: $%d" % money

func _buy_armor() -> void:
    if money < 650:
        phase_label.text = "DINHEIRO INSUFICIENTE"
        phase_label.visible = true
        return
    money -= 650
    var p := get_node("Player")
    p.set("armor", minf(float(p.get("armor")) + 50.0, 100.0))
    _update_match_hud()
    if is_instance_valid(shop_status):
        shop_status.text = "COLETE COMPRADO  •  SALDO: $%d" % money

func _build_industrial_map() -> void:
    # Piso e limites externos
    _add_box("Ground", Vector3(56, 0.5, 48), Vector3(0, -0.25, 0), Color(0.16, 0.18, 0.19))
    _add_box("WallNorth", Vector3(56, 4, 1), Vector3(0, 2, -24), Color(0.27, 0.29, 0.30))
    _add_box("WallSouth", Vector3(56, 4, 1), Vector3(0, 2, 24), Color(0.27, 0.29, 0.30))
    _add_box("WallWest", Vector3(1, 4, 48), Vector3(-28, 2, 0), Color(0.27, 0.29, 0.30))
    _add_box("WallEast", Vector3(1, 4, 48), Vector3(28, 2, 0), Color(0.27, 0.29, 0.30))

    # Galpao central com entrada larga e saida pelos fundos.
    _add_box("WarehouseLeft", Vector3(1, 4, 10), Vector3(-5, 2, -5), Color(0.34, 0.36, 0.36))
    _add_box("WarehouseRight", Vector3(1, 4, 10), Vector3(5, 2, -5), Color(0.34, 0.36, 0.36))
    _add_box("WarehouseFrontLeft", Vector3(3.5, 4, 1), Vector3(-3.25, 2, 0), Color(0.38, 0.37, 0.33))
    _add_box("WarehouseFrontRight", Vector3(3.5, 4, 1), Vector3(3.25, 2, 0), Color(0.38, 0.37, 0.33))
    _add_box("WarehouseLintel", Vector3(3, 1, 1), Vector3(0, 3.5, 0), Color(0.30, 0.32, 0.33))
    _add_box("WarehouseBackLeft", Vector3(3.5, 4, 1), Vector3(-3.25, 2, -10), Color(0.34, 0.36, 0.36))
    _add_box("WarehouseBackRight", Vector3(3.5, 4, 1), Vector3(3.25, 2, -10), Color(0.34, 0.36, 0.36))
    _add_box("WarehouseBackLintel", Vector3(3, 1, 1), Vector3(0, 3.5, -10), Color(0.30, 0.32, 0.33))
    _add_box("WarehousePillarA", Vector3(0.65, 3.5, 0.65), Vector3(-2.8, 1.75, -2.4), Color(0.25, 0.27, 0.28))
    _add_box("WarehousePillarB", Vector3(0.65, 3.5, 0.65), Vector3(2.8, 1.75, -7.6), Color(0.25, 0.27, 0.28))
    _add_box("WarehouseCrate", Vector3(2.2, 1.5, 2.0), Vector3(0, 0.75, -5), Color(0.43, 0.32, 0.21))

    # Rota esquerda: patio de carga, contêineres e corredor em zigue-zague.
    _add_box("LeftContainerA", Vector3(7, 2.8, 2.6), Vector3(-17, 1.4, -8), Color(0.22, 0.34, 0.36))
    _add_box("LeftContainerB", Vector3(2.6, 2.8, 7), Vector3(-22, 1.4, 2), Color(0.24, 0.36, 0.37))
    _add_box("LeftContainerC", Vector3(6, 2.8, 2.6), Vector3(-15, 1.4, 10), Color(0.29, 0.35, 0.31))
    _add_box("LeftLowCoverA", Vector3(4, 1.15, 1.1), Vector3(-10, 0.575, -14), Color(0.42, 0.34, 0.25))
    _add_box("LeftLowCoverB", Vector3(1.1, 1.15, 4), Vector3(-12, 0.575, 3), Color(0.42, 0.34, 0.25))
    _add_box("LeftStack", Vector3(2.4, 1.5, 2.4), Vector3(-20, 0.75, -15), Color(0.39, 0.30, 0.21))

    # Rota direita: patio aberto com abrigo, muro quebrado e cobertura alta.
    _add_box("RightContainerA", Vector3(7, 2.8, 2.6), Vector3(17, 1.4, -8), Color(0.38, 0.29, 0.22))
    _add_box("RightContainerB", Vector3(2.6, 2.8, 7), Vector3(22, 1.4, 2), Color(0.39, 0.31, 0.23))
    _add_box("RightShelterPostA", Vector3(0.45, 3.2, 0.45), Vector3(12, 1.6, -14), Color(0.29, 0.30, 0.31))
    _add_box("RightShelterPostB", Vector3(0.45, 3.2, 0.45), Vector3(20, 1.6, -14), Color(0.29, 0.30, 0.31))
    _add_box("RightShelterRoof", Vector3(8.5, 0.35, 4), Vector3(16, 3.3, -14), Color(0.25, 0.27, 0.28))
    _add_box("RightBrokenWallA", Vector3(4, 1.6, 0.65), Vector3(11, 0.8, 5), Color(0.36, 0.35, 0.31))
    _add_box("RightBrokenWallB", Vector3(0.65, 1.6, 3), Vector3(15, 0.8, 6), Color(0.36, 0.35, 0.31))
    _add_box("RightHighCover", Vector3(5, 2.2, 1.2), Vector3(21, 1.1, 13), Color(0.33, 0.34, 0.32))

    # Meio do mapa: barreiras desencontradas criam duelos em varias distancias.
    _add_box("MidCoverA", Vector3(5, 1.25, 1), Vector3(-7, 0.625, 8), Color(0.40, 0.34, 0.27))
    _add_box("MidCoverB", Vector3(1, 1.25, 5), Vector3(7, 0.625, 11), Color(0.40, 0.34, 0.27))
    _add_box("MidCoverC", Vector3(4, 1.8, 1.2), Vector3(0, 0.9, 15), Color(0.32, 0.34, 0.35))
    _add_box("MidPillarA", Vector3(1.2, 2.8, 1.2), Vector3(-8, 1.4, -3), Color(0.29, 0.31, 0.32))
    _add_box("MidPillarB", Vector3(1.2, 2.8, 1.2), Vector3(8, 1.4, -3), Color(0.29, 0.31, 0.32))
    _add_box("MidBarricade", Vector3(6, 1.1, 0.8), Vector3(0, 0.55, -16), Color(0.40, 0.32, 0.23))

    # Marcas de solo e faixas de seguranca (sem colisao).
    _add_box("LaneMarkLeft", Vector3(0.16, 0.025, 34), Vector3(-9, 0.015, 0), Color(0.72, 0.57, 0.22), false)
    _add_box("LaneMarkRight", Vector3(0.16, 0.025, 34), Vector3(9, 0.015, 0), Color(0.72, 0.57, 0.22), false)
    _add_box("LoadingStripeA", Vector3(8, 0.025, 0.14), Vector3(-17, 0.018, -11), Color(0.78, 0.63, 0.24), false)
    _add_box("LoadingStripeB", Vector3(8, 0.025, 0.14), Vector3(17, 0.018, -11), Color(0.78, 0.63, 0.24), false)

    # Barris como cobertura pequena e elementos de leitura visual.
    _add_barrel("BarrelLeftA", Vector3(-13, 0, -3), Color(0.48, 0.29, 0.16))
    _add_barrel("BarrelLeftB", Vector3(-19, 0, 6), Color(0.48, 0.29, 0.16))
    _add_barrel("BarrelRightA", Vector3(13, 0, -3), Color(0.43, 0.31, 0.18))
    _add_barrel("BarrelRightB", Vector3(19, 0, 8), Color(0.43, 0.31, 0.18))

func _add_box(box_name: String, box_size: Vector3, box_position: Vector3, box_color: Color, solid: bool = true) -> void:
    var holder: Node3D
    if solid:
        var body := StaticBody3D.new()
        body.name = box_name
        body.position = box_position
        holder = body
    else:
        var visual := Node3D.new()
        visual.name = box_name
        visual.position = box_position
        holder = visual

    var mesh_instance := MeshInstance3D.new()
    var box_mesh := BoxMesh.new()
    box_mesh.size = box_size
    mesh_instance.mesh = box_mesh

    var material := StandardMaterial3D.new()
    material.albedo_color = box_color
    material.roughness = 0.9
    mesh_instance.material_override = material
    holder.add_child(mesh_instance)

    if solid:
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = box_size
        collision.shape = shape
        holder.add_child(collision)

    add_child(holder)

func _add_barrel(barrel_name: String, barrel_position: Vector3, barrel_color: Color) -> void:
    var body := StaticBody3D.new()
    body.name = barrel_name
    body.position = barrel_position + Vector3(0, 0.65, 0)

    var mesh_instance := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = 0.48
    mesh.bottom_radius = 0.48
    mesh.height = 1.3
    mesh_instance.mesh = mesh

    var material := StandardMaterial3D.new()
    material.albedo_color = barrel_color
    material.metallic = 0.35
    material.roughness = 0.62
    mesh_instance.material_override = material
    body.add_child(mesh_instance)

    var collision := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = 0.48
    shape.height = 1.3
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _spawn_competitive_teams() -> void:
    var ally_positions := [Vector3(-4,0,16),Vector3(4,0,16),Vector3(-7,0,19),Vector3(7,0,19)]
    var enemy_positions := [Vector3(-17,0,-17),Vector3(-8,0,-19),Vector3(0,0,-18),Vector3(8,0,-19),Vector3(17,0,-17)]
    var ally_team := 1 if not side_swapped else 2
    var enemy_team := 2 if not side_swapped else 1
    for i in range(4):
        _create_bot(ally_positions[i] if ally_team == 1 else enemy_positions[i], "Aliado_%02d" % (i+1), ally_team)
    for i in range(5):
        _create_bot(enemy_positions[i] if enemy_team == 2 else ally_positions[i % 4], "Adversario_%02d" % (i+1), enemy_team)

func _create_bot(spawn_position: Vector3, bot_name: String, team_id: int) -> void:
    var bot := CharacterBody3D.new()
    bot.name = bot_name
    bot.set_script(load("res://scripts/ai/bot_controller.gd"))
    bot.set("team_id", team_id)
    add_child(bot)
    bot.global_position = spawn_position
    bot.died.connect(_on_bot_died)
