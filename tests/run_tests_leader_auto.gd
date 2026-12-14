## 主角手动加点,同伴升级自动加点。主角 = new_run 打的 u.leader 标记。
extends RefCounted

const Db = preload("res://core/db.gd")
const Run = preload("res://core/run.gd")
const Learn = preload("res://core/learn.gd")
const SkTree = preload("res://core/tree.gd")
const Xp = preload("res://core/xp.gd")
const RB = preload("res://core/run_battle.gd")

const NAMES := ["t_leader_mark", "t_leader_levels_ui", "t_companion_auto", "t_both_level_only_leader", "t_permadeath_leader_gone"]

var t: Object
var db: Dictionary

func run(main: Object) -> void:
	t = main
	db = Db.get_data()
	for n in NAMES:
		var before: int = t.fails
		call(n)
		print(("PASS " if t.fails == before else "FAIL ") + n)

func ok(c: bool, m: String) -> void:
	t.check(c, m)

func _level(u: Dictionary) -> int:
	return Xp.gain(db, u, int(db.run.xp.levels[int(u.level)]))

func _first_node(u: Dictionary) -> String:
	return str(SkTree.spec_of(db, u.tpl).branches[0].nodes[0].id)

func t_leader_mark() -> void:
	for tpl in ["hero", "hero_dwarf", "ally_mage"]:
		var run := Run.new_run(tpl, "normal", 2)
		var marked: Array = run.party.filter(func(u): return u.get("leader", false))
		ok(marked.size() == 1 and marked[0] == run.party[0] and marked[0].tpl == tpl, "%s 开局只有起始角色带 leader 标记" % tpl)
		var pet := Run.add_member(run, "ally_blade")
		ok(not pet.get("leader", false), "之后加入的队员不带标记")

func t_leader_levels_ui() -> void:
	var run := Run.new_run("hero", "normal", 3)
	run.phase = "map"
	var h: Dictionary = run.party[0]
	var ups := _level(h)
	var entered := Learn.enter(run, {h.id: ups}, "map")
	ok(entered and run.phase == "learn" and run.pending.learn.size() == 1 and run.pending.learn[0].id == h.id, "主角升级仍进入加点界面")
	ok(int(h.tree.points) == 2, "主角的点留给手动分配")

func t_companion_auto() -> void:
	var run := Run.new_run("hero", "normal", 3)
	run.phase = "map"
	var c: Dictionary = run.party[1]
	ok(not c.get("leader", false) and SkTree.has_tree(db, c.tpl), "开局随行是同伴且有技能树")
	var ups := _level(c)
	ok(ups == 1 and int(c.tree.points) == 2, "同伴升级发 2 点")
	var entered := Learn.enter(run, {c.id: ups}, "map")
	ok(not entered and run.phase == "map" and not run.pending.has("learn"), "只有同伴升级不进入加点界面,留在原阶段")
	ok(int(c.tree.points) == 0, "同伴未分配点数被花掉")
	ok(SkTree.lit(c, _first_node(c)), "同伴第一条分支首节点已点亮")

func t_both_level_only_leader() -> void:
	var run := Run.new_run("hero", "normal", 3)
	var h: Dictionary = run.party[0]
	var c: Dictionary = run.party[1]
	var ups := {h.id: _level(h), c.id: _level(c)}
	var entered := Learn.enter(run, ups, "map")
	var ids: Array = run.pending.get("learn", []).map(func(q): return q.id)
	ok(entered and run.phase == "learn" and ids == [h.id], "同时升级时队列只剩主角 %s" % str(ids))
	ok(int(c.tree.points) == 0 and SkTree.lit(c, _first_node(c)), "同时升级时同伴已自动加点")

func t_permadeath_leader_gone() -> void:
	var run := Run.new_run("hero", "hard", 3)
	run.pace_all = true
	var h: Dictionary = run.party[0]
	var c: Dictionary = run.party[1]
	var battle: Dictionary = RB.build(run, {"id": 3, "type": "battle"})
	var bh = battle.units.filter(func(u): return u.id == h.id)
	ok(bh.size() == 1, "主角在战场上")
	bh[0].hp = 0
	battle.over = "win"
	RB.finish(run, battle)
	ok(not run.party.any(func(u): return u.get("leader", false)), "困难永久死亡后队伍里没有带标记的主角")
	ok(run.party.has(c) and run.party[0] == c, "剩下的同伴现在排在 party[0]")
	run.phase = "map"
	run.pending = {}
	var ups := _level(c)
	var entered := Learn.enter(run, {c.id: ups}, "map")
	ok(not entered and run.phase == "map", "主角移出后,同伴升级不进入手动加点界面")
	ok(int(c.tree.points) == 0 and SkTree.lit(c, _first_node(c)), "主角移出后,同伴仍自动加点")
