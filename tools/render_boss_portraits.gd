extends SceneTree
## Merender potret lengkap semua 10 boss (tubuh + lengan + senjata + aura/overlay khasnya)
## langsung dari EnemyVisuals agar 100% sama dengan tampilan asli di arena & tidak pernah terpotong!

class PortraitDrawer extends Node2D:
	var ev_script
	var sprite_lib
	var type_id := "warden"
	var facing := 1
	var state := "idle"
	var is_boss := true
	var flying := false
	var width := 48.0
	var height := 64.0
	var hp := 100.0
	var max_hp := 100.0
	var hit_flash := 0.0
	var stagger_left := 0.0
	var stun_left := 0.0
	var invuln_left := 0.0
	var windup_left := 0.0
	var windup_total := 0.0
	var windup_blockable := true
	var windup_heavy := false
	var windup_kind := ""
	var attack_fx_t := 0.0
	var attack_fx_total := 0.25
	var attack_fx_kind := ""
	var anim_t := 0.35
	var velocity := Vector2.ZERO
	var sac_hp := [100.0, 100.0, 100.0]
	var vent_open := true
	var armor_front := true
	var mirrored := "tmp"
	var _t := 0.4
	var guard := 0
	var telegraph := ""
	var _walk_phase := 0.0
	var _walk_blend := 0.0

	func _draw() -> void:
		if ev_script == null or sprite_lib == null:
			return
		var tex: Texture2D = sprite_lib.get_tex("res://assets/visuals/enemies/%s.png" % type_id)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0))
		ev_script._draw_far_arm(self, type_id, anim_t, 0.0, "", 0.0, 0.0, 0.0)
		if tex != null:
			var sz := tex.get_size()
			var dst := Rect2(-sz.x * 0.5, -sz.y, sz.x, sz.y)
			draw_texture_rect(tex, dst, false, Color.WHITE)
		ev_script._draw_articulated_weapons_and_telegraphs(self, type_id, anim_t, 0.0, "", "", 0.0, 0.0, 0.0)
		ev_script._draw_special_overlays(self, type_id, anim_t)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _initialize() -> void:
	var out_dir := "res://assets/visuals/ui/boss_portraits/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))

	var vp := SubViewport.new()
	vp.size = Vector2i(260, 260)
	vp.transparent_bg = true
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)

	var drawer := PortraitDrawer.new()
	drawer.ev_script = load("res://scripts/components/enemy_visuals.gd")
	drawer.sprite_lib = load("res://scripts/components/sprite_lib.gd")
	drawer.position = Vector2(130, 224)
	vp.add_child(drawer)

	for bid_v in GameConfig.BOSS_ORDER:
		var bid := String(bid_v)
		drawer.type_id = bid
		drawer.flying = (bid == "matron" or bid == "architect")
		drawer.queue_redraw()
		await process_frame
		await process_frame
		await process_frame

		var raw := vp.get_texture().get_image()
		var rect := _used_rect(raw)
		if rect.size.x <= 0 or rect.size.y <= 0:
			print("WARN empty portrait for ", bid)
			continue
		var cropped := raw.get_region(rect)
		# Bungkus ke kanvas persegi rapi dengan padding 6% di sekeliling agar tidak pernah mentok bingkai
		var max_d := maxi(cropped.get_width(), cropped.get_height())
		var pad := maxi(4, int(round(float(max_d) * 0.07)))
		var sq_side := max_d + pad * 2
		var sq := Image.create(sq_side, sq_side, false, Image.FORMAT_RGBA8)
		var ox := (sq_side - cropped.get_width()) / 2
		var oy := (sq_side - cropped.get_height()) / 2
		sq.blit_rect(cropped, Rect2i(0, 0, cropped.get_width(), cropped.get_height()), Vector2i(ox, oy))
		var dst_path := ProjectSettings.globalize_path(out_dir + bid + ".png")
		sq.save_png(dst_path)
		print("SAVED ", bid, " crop=", rect.size, " -> sq=", sq_side)

	quit(0)

func _used_rect(img: Image) -> Rect2i:
	var w := img.get_width()
	var h := img.get_height()
	var min_x := w
	var min_y := h
	var max_x := -1
	var max_y := -1
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.45:
				if x < min_x: min_x = x
				if y < min_y: min_y = y
				if x > max_x: max_x = x
				if y > max_y: max_y = y
	if max_x < min_x or max_y < min_y:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)
