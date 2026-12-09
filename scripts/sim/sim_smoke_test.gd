extends SceneTree

func _init() -> void:
	# 1. Verify initial state: 8 Cores + 16 Pylons + 8 Shared Blank-Slate Hero Golems = 32 units, 0 Essence
	var sim := GolemSim.new({
		"seed": 42, "mode": "ffa", "prep_seconds": 10.0,
		"draft_schedule": [20.0, 60.0],
	})
	assert(sim.players.size() == 8)
	assert(not sim.battle_started)
	assert(sim.units.size() == 32)
	for p in sim.players:
		assert(p.essence == 0.0)
		var hero := sim.get_unit(p.hero_id)
		assert(hero != null and hero.alive and hero.is_hero and hero.kind == "hero_golem")

	# 2. Verify explicit +35% RPS counter triangle
	assert(is_equal_approx(FactionData.get_rps_multiplier("vanguard", "swarm"), 1.35))
	assert(is_equal_approx(FactionData.get_rps_multiplier("swarm", "marksman"), 1.35))
	assert(is_equal_approx(FactionData.get_rps_multiplier("disruptor", "swarm"), 1.35))
	assert(is_equal_approx(FactionData.get_rps_multiplier("marksman", "vanguard"), 1.35))
	assert(is_equal_approx(FactionData.get_rps_multiplier("marksman", "disruptor"), 1.35))
	assert(is_equal_approx(FactionData.get_rps_multiplier("vanguard", "vanguard"), 1.0))

	# 3. Pick starting unit during prep and run past 10s
	sim.enqueue_command({"type": "set_spawn_line", "player_id": 0, "line": "hound"})
	for _i in range(220):
		sim.step()
	assert(sim.battle_started)
	assert(sim.players[0].active_line == "hound")
	assert(sim.units.size() > 32)

	# 4. Run forward until Synchronized Global 4-Card Roguelike Draft triggers at 20s!
	for _i in range(420):
		if sim.draft_active:
			break
		sim.step()
		sim.consume_events()
	assert(sim.draft_active)
	assert(sim.draft_round == 1)
	assert(sim.players[0].draft_choices.size() == 4)
	assert(sim.players[0].draft_rerolls_left == 1)

	# Test Reroll + Pick + AI auto-drafting completion
	sim.enqueue_command({"type": "draft_reroll", "player_id": 0})
	sim.step_draft(0.1)
	assert(sim.players[0].draft_rerolls_left == 0)
	assert(sim.players[0].draft_choices.size() == 4)

	var chosen_card_id: String = str(sim.players[0].draft_choices[0]["id"])
	sim.enqueue_command({"type": "draft_pick", "player_id": 0, "card_index": 0})
	for _k in range(60):
		if not sim.draft_active:
			break
		sim.step_draft(0.1)
	assert(not sim.draft_active)
	assert(sim.players[0].hero_build.drafted_cards.size() == 1)
	assert(sim.players[0].hero_build.drafted_cards[0] == chosen_card_id)

	# 5. Verify Base Upgrades + Hero Respawn keeping all drafted Ascension Cards!
	sim.players[0].essence = 300.0
	sim.enqueue_command({"type": "buy_upgrade", "player_id": 0, "upgrade": "weapons"})
	sim.enqueue_command({"type": "buy_upgrade", "player_id": 0, "upgrade": "outpost"})
	sim.step()
	assert(sim.players[0].upgrades["weapons"] == 1)
	assert(sim.players[0].upgrades["outpost"] == 1)

	# Slay player 0's Hero Golem and confirm respawn timer starts & revives with card intact
	var h0 := sim.get_unit(sim.players[0].hero_id)
	assert(h0 != null)
	sim._apply_damage(h0, 99999.0, sim.players[1])
	assert(not h0.alive)
	assert(sim.players[0].hero_respawn_timer >= 14.9)
	for _r in range(340):
		sim.step()
		sim.consume_events()
	var h0_new := sim.get_unit(sim.players[0].hero_id)
	assert(h0_new != null and h0_new.alive and h0_new.is_hero)
	assert(sim.players[0].hero_build.drafted_cards.size() == 1)

	# 6. Verify all 3 Starter Races, Racial Traits, and 3 Homeworld Maps!
	var sim_mal := GolemSim.new({"seed": 7, "map_id": "malakor", "human_race": "nocthral", "prep_seconds": 0.0})
	assert(sim_mal.map.map_id == "malakor")
	assert(sim_mal.map.pillars.size() == 12) # 8 inner bloodspires + 4 outer obelisks
	var rav := sim_mal.spawn_unit(0, "blade", Vector2(0, 0))
	assert(rav.model_key == "nocthral_ravager")
	assert(rav.max_shield == 0.0) # Predatory Frenzy trait: 0 shields, +18% HP, +14% speed!
	assert(rav.move_speed > float(FactionData.UNIT_ARCHETYPES["blade"]["speed"]) * 1.1)
	# Race-unique base structures
	assert(sim_mal.get_unit(sim_mal.players[0].core_id).model_key == "nocthral_core")
	assert(sim.get_unit(sim.players[0].core_id).model_key == "core")
	assert(RaceRegistry.get_structure_spec("meridian", "pylon")["model"] == "meridian_pylon")
	assert(RaceRegistry.get_structure_spec("voidborn", "core")["model"] == "voidborn_core")
	assert(RaceRegistry.get_structure_spec("abyssal", "core")["model"] == "cryovex_core")
	# All 8 slots receive unique starter races when initialized!
	var uniq_races := {}
	for p_chk in sim.players:
		uniq_races[p_chk.race_id] = true
	assert(uniq_races.size() == 8)

	var sim_mer := GolemSim.new({"seed": 8, "map_id": "meridian", "human_race": "meridian", "prep_seconds": 0.0})
	assert(sim_mer.map.map_id == "meridian")
	var trp := sim_mer.spawn_unit(0, "blade", Vector2(0, 0))
	assert(trp.model_key == "meridian_trooper")
	assert(trp.armor >= float(FactionData.UNIT_ARCHETYPES["blade"]["armor"]) + 2.0)

	# 7. Verify Valor Points, 100-Race Unlock Flow, Mastery & Hero Golem Skins in PlayerProfile
	var prof := PlayerProfile.new()
	assert(prof.is_race_unlocked("aetherian"))
	assert(prof.is_race_unlocked("solari"))
	assert(prof.is_race_unlocked("sylvanora"))
	assert(not prof.is_race_unlocked("abyssal"))
	prof.valor_points = 1000
	assert(prof.unlock_race("abyssal"))
	assert(prof.is_race_unlocked("abyssal"))
	assert(prof.valor_points == 500)
	var m_gain := prof.award_race_mastery("pyronis", 1100, true, 80)
	assert(int(m_gain["new_level"]) >= 5)
	assert(prof.is_avatar_unlocked("pyronis:deity"))
	assert(prof.is_skin_unlocked("monolith"))
	assert(not prof.is_skin_unlocked("obsidian_monarch"))
	assert(prof.unlock_skin("obsidian_monarch"))
	assert(prof.is_skin_unlocked("obsidian_monarch"))
	assert(prof.selected_hero_skin == "obsidian_monarch")

	# 8. Verify Combat Stats + Bit-for-Bit Deterministic Replay Recording & Playback!
	var sim_a := GolemSim.new({
		"seed": 9001, "mode": "ffa", "difficulty": "standard",
		"map_id": "vaelora", "human_race": "aetherian", "human_hero_skin": "obsidian_monarch",
		"prep_seconds": 5.0, "draft_schedule": [8.0, 90.0],
	})
	assert(sim_a.players[0].hero_skin == "obsidian_monarch")
	sim_a.enqueue_command({"type": "set_spawn_line", "player_id": 0, "line": "hound"})
	var ran_draft := false
	for step_i in range(900):
		if sim_a.draft_active:
			ran_draft = true
			sim_a.enqueue_command({"type": "draft_pick", "player_id": 0, "card_index": 0})
			for _d in range(40):
				if not sim_a.draft_active:
					break
				sim_a.step_draft(0.1)
			continue
		if step_i == 220 or step_i == 420:
			sim_a.enqueue_command({"type": "mass_attack", "player_id": 0, "pos": Vector2(0.0, 0.0)})
			sim_a.enqueue_command({"type": "mass_attack", "player_id": 1, "pos": Vector2(0.0, 0.0)})
		sim_a.step()
		sim_a.consume_events()
	assert(ran_draft)
	var total_dmg := 0.0
	for p in sim_a.players:
		total_dmg += p.damage_dealt
	assert(total_dmg > 0.0)

	var rep_json := ReplayManager.replay_to_json(sim_a)
	var rep_data := ReplayManager.parse_replay_json(rep_json)
	var rcfg: Dictionary = (rep_data["config"] as Dictionary).duplicate(true)
	rcfg["is_replay"] = true
	var sim_b := GolemSim.new(rcfg)
	var rec_cmds: Array = rep_data["commands"]
	var cursor := 0
	var guard := 0
	while (sim_b.tick < sim_a.tick or sim_b.draft_active) and guard < 1500:
		guard += 1
		if sim_b.draft_active:
			while cursor < rec_cmds.size():
				var e: Dictionary = rec_cmds[cursor]
				if int(e["tick"]) == sim_b.tick and bool(e["draft"]):
					sim_b.enqueue_replay_command(e["cmd"])
					cursor += 1
				else:
					break
			sim_b.step_draft(0.1)
		else:
			while cursor < rec_cmds.size():
				var e: Dictionary = rec_cmds[cursor]
				if int(e["tick"]) == sim_b.tick + 1 and not bool(e["draft"]):
					sim_b.enqueue_replay_command(e["cmd"])
					cursor += 1
				else:
					break
			sim_b.step()
		sim_b.consume_events()

	assert(sim_b.tick == sim_a.tick)
	assert(sim_b.units.size() == sim_a.units.size())
	for pi in range(8):
		assert(sim_b.players[pi].kills == sim_a.players[pi].kills)
		assert(is_equal_approx(sim_b.players[pi].damage_dealt, sim_a.players[pi].damage_dealt))
		assert(sim_b.players[pi].hero_build.drafted_cards == sim_a.players[pi].hero_build.drafted_cards)

	# 9. Verify Multi-Human Slot Configs, State Hash, Placement Elo MMR & Leaderboard!
	var slots_cfg := []
	for si in range(8):
		if si == 0 or si == 1:
			slots_cfg.append({"active": true, "is_human": true, "name": "Human %d" % si, "race_id": "nocthral" if si == 1 else "aetherian", "hero_skin": "monolith"})
		elif si < 6:
			slots_cfg.append({"active": true, "is_human": false, "name": "Bot %d" % si, "race_id": "meridian", "hero_skin": "monolith"})
		else:
			slots_cfg.append({"active": false, "is_human": false})
	var msim_a := GolemSim.new({"seed": 777, "slot_configs": slots_cfg, "human_slot": 0, "prep_seconds": 0.0})
	var msim_b := GolemSim.new({"seed": 777, "slot_configs": slots_cfg, "human_slot": 1, "prep_seconds": 0.0})
	assert(msim_a.units.size() == 24) # 6 active slots * (1 Core + 2 Pylons + 1 Hero) = 24
	assert(msim_a.players[6].alive == false and msim_a.players[7].alive == false)
	for _t in range(40):
		msim_a.step()
		msim_b.step()
	assert(msim_a.compute_state_hash() == msim_b.compute_state_hash())
	msim_a._apply_damage(msim_a.get_unit(msim_a.players[5].core_id), 99999.0, msim_a.players[0])
	assert(msim_a.get_player_placement(5) == 6)

	var mmr_gain := prof.calculate_elo_delta(1, 8, 1200)
	var mmr_loss := prof.calculate_elo_delta(8, 8, 900)
	assert(mmr_gain > 0 and mmr_loss < 0)
	var pre_mmr := prof.mmr
	var rinfo := prof.record_match_detailed(1, 8, 1100, 120, true, "aetherian", "vaelora")
	assert(int(rinfo["mmr_delta"]) > 0 and prof.mmr > pre_mmr)
	assert(prof.match_history.size() >= 1)

	var ls := LeaderboardService.new()
	var ladder := ls.get_ladder_entries(prof)
	assert(ladder.size() >= 10)
	var found_self := false
	for le in ladder:
		if bool(le["is_self"]):
			found_self = true
			assert(int(le["mmr"]) == prof.mmr)
	assert(found_self)

	# 10. Verify all 8 launch races' Hero Deity, 4 unit, and 3 structure .glb models exist + skeletal animations + soft racial counterplay
	var anim_verified := 0
	for s_rid in RaceRegistry.get_starter_race_ids():
		var sr: Dictionary = RaceRegistry.get_race(s_rid)
		var dm: String = str(sr.get("deity_model", ""))
		var dm_path := "res://assets/models/%s.glb" % dm
		assert(dm != "" and FileAccess.file_exists(dm_path))
		var dscn := load(dm_path) as PackedScene
		assert(dscn != null)
		var dinst := dscn.instantiate()
		var d_skel := _find_skel(dinst)
		var d_ap := _find_ap(dinst)
		assert(d_skel != null and d_skel.get_bone_count() > 0)
		assert(d_ap != null)
		var d_clips := 0
		for cname in d_ap.get_animation_list():
			if str(cname) != "RESET":
				d_clips += 1
		assert(d_clips >= 4)
		dinst.free()
		anim_verified += 1
		for slot_id in ["blade", "hound", "ember", "bolt"]:
			var umk: String = str(RaceRegistry.get_unit_spec(s_rid, slot_id).get("model", ""))
			assert(umk != "" and FileAccess.file_exists("res://assets/models/%s.glb" % umk))
		for st_id in ["core", "pylon", "mini_factory"]:
			var smk: String = str(RaceRegistry.get_structure_spec(s_rid, st_id).get("model", ""))
			assert(smk != "" and FileAccess.file_exists("res://assets/models/%s.glb" % smk))
	assert(anim_verified == 8)

	for m_spec in RaceRegistry.HOMEWORLD_MAPS:
		var mid: String = str(m_spec["id"])
		assert(FileAccess.file_exists("res://assets/models/citadel_%s.glb" % mid))
		assert(FileAccess.file_exists("res://assets/models/pillar_%s.glb" % mid))

	var cp_slots := []
	var cp_races := ["pyronis", "solari", "cryovex", "aetherian", "nocthral", "meridian", "voidborn", "sylvanora"]
	for i in range(8):
		cp_slots.append({"active": true, "is_human": i == 0, "name": "CP %d" % i, "race_id": cp_races[i], "hero_skin": "monolith"})
	var csim := GolemSim.new({"seed": 888, "slot_configs": cp_slots, "human_slot": 0, "prep_seconds": 0.0})
	var p_pyr: GolemSim.PlayerData = csim.players[0]
	var p_sol: GolemSim.PlayerData = csim.players[1]
	var p_cry: GolemSim.PlayerData = csim.players[2]
	var v_aeth: GolemSim.UnitData = csim.get_unit(csim.players[3].hero_id)
	assert(v_aeth != null)
	csim._apply_damage(v_aeth, 20.0, p_pyr)
	assert(v_aeth.shred_timer > 0.0)
	csim._apply_damage(v_aeth, 20.0, p_sol)
	assert(v_aeth.sear_timer > 0.0)
	csim._apply_damage(v_aeth, 20.0, p_cry)
	assert(v_aeth.slow_timer > 0.0)

	# 11. Verify Shift-Queue, Patrol bounce, Under-Attack Alert & Profile Controls Persistence
	var q_hero := csim.get_unit(p_pyr.hero_id)
	assert(q_hero != null)
	csim.consume_events()
	csim.enqueue_command({"type": "move", "player_id": 0, "unit_ids": [q_hero.id], "pos": q_hero.pos + Vector2(0.0, -3.0), "queue": false})
	csim.enqueue_command({"type": "attack_move", "player_id": 0, "unit_ids": [q_hero.id], "pos": Vector2(0.0, 0.0), "queue": true})
	csim.step()
	assert(q_hero.order == "move")
	assert(q_hero.order_queue.size() == 1)
	assert(str(q_hero.order_queue[0]["order"]) == "attack_move")

	# Patrol order toggles patrol_origin <-> target_pos cleanly upon arrival
	var p_start := q_hero.pos
	var p_end := q_hero.pos + Vector2(0.0, -0.5)
	csim.enqueue_command({"type": "patrol", "player_id": 0, "unit_ids": [q_hero.id], "pos": p_end, "queue": false})
	for _s in range(6):
		csim.step()
	assert(q_hero.order == "patrol")
	assert(q_hero.order_queue.is_empty())

	# Hero damage emits "under_attack" event for minimap alerts & Space jump
	csim.consume_events()
	var dmg_tick_start := csim.tick
	csim._apply_damage(q_hero, 15.0, p_sol)
	var u_evs := csim.consume_events()
	var saw_alert := false
	for ev in u_evs:
		if str(ev.get("type", "")) == "under_attack" and int(ev.get("player_id", -1)) == 0:
			saw_alert = true
	assert(saw_alert and dmg_tick_start >= 0)

	# Persisted Profile Controls settings round-trip
	var p2 := PlayerProfile.new()
	p2.health_bar_mode = "always"
	p2.quick_cast = true
	p2.edge_scroll_speed = 1.6
	p2.minimap_right_click = "attack_move"
	p2.show_range_rings = false
	var d_prof: Dictionary = p2._to_dict()
	var p3 := PlayerProfile.new()
	p3._apply_dict(d_prof)
	assert(p3.health_bar_mode == "always")
	assert(p3.quick_cast)
	assert(is_equal_approx(p3.edge_scroll_speed, 1.6))
	assert(p3.minimap_right_click == "attack_move")
	assert(not p3.show_range_rings)

	# 11. Milestone 9A: Obstacles, Destructible Flank Barricades, Attack-Barricade & Passage
	assert(csim.map.obstacles.size() >= 16)
	assert(csim.barricades.size() == 8)
	var bar0 := csim.barricades[0]
	assert(bar0.alive and bar0.hp == bar0.max_hp)
	var pushed := csim.map.push_out_of_obstacles(bar0.pos + Vector2(0.4, 0.0), 0.6, csim.barricades)
	assert(pushed.distance_to(bar0.pos) >= bar0.radius + 0.59)
	var breaker := csim.spawn_unit(0, "blade", bar0.pos + Vector2(3.5, 0.0))
	breaker.damage = 600.0
	breaker.attack_cd = 0.25
	breaker.attack_timer = 0.0
	csim.consume_events()
	csim.enqueue_command({"type": "attack_barricade", "player_id": 0, "unit_ids": [breaker.id], "barricade_id": bar0.id, "queue": false})
	var saw_bar_dest := false
	for _bk in range(25):
		csim.step()
		for ev in csim.consume_events():
			if str(ev.get("type", "")) == "barricade_destroyed" and int(ev.get("barricade_id", -1)) == bar0.id:
				saw_bar_dest = true
		if not bar0.alive:
			break
	assert(not bar0.alive and saw_bar_dest)
	var free_pass := csim.map.push_out_of_obstacles(bar0.pos, 0.6, csim.barricades)
	assert(free_pass.distance_to(bar0.pos) < 0.05)

	# 11b. Milestone 9B: All 8 Homeworlds have PBR terrain textures, skyboxes & Tripo prop kits
	for hm_raw in RaceRegistry.HOMEWORLD_MAPS:
		var hid: String = str((hm_raw as Dictionary).get("id", ""))
		for suf in ["ground_albedo", "ground_normal", "ground_rough", "road_albedo", "road_normal", "road_rough", "sky"]:
			assert(FileAccess.file_exists("res://assets/textures/terrain/%s_%s.png" % [hid, suf]))
		for pk in ["env_%s_cliff", "env_%s_choke", "barricade_%s", "env_%s_brazier"]:
			assert(FileAccess.file_exists("res://assets/models/%s.glb" % (pk % hid)))

	print("GODOT_SIM_SMOKE_OK units=%d tick=%d round=%d cards=%d races=%d maps=%d replay=OK mp_ready=OK" % [
		sim.units.size(), sim.tick, sim.draft_round, sim.players[0].hero_build.drafted_cards.size(),
		RaceRegistry.RACES.size(), RaceRegistry.HOMEWORLD_MAPS.size()
	])
	quit(0)

func _find_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n as AnimationPlayer
	for ch in n.get_children():
		var f := _find_ap(ch)
		if f != null:
			return f
	return null

func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n as Skeleton3D
	for ch in n.get_children():
		var f := _find_skel(ch)
		if f != null:
			return f
	return null
