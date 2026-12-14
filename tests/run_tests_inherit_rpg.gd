## 从 RPG 挑回的格子战斗规则:导电近战打湿引雷;光射八向直线;暗蔽致盲。
extends RefCounted

const Rules = preload("res://core/rules.gd")
const Board = preload("res://core/board.gd")
const C = preload("res://core/combat.gd")
const Db = preload("res://core/db.gd")

const NAMES := ["t_blade_conduct_wet", "t_light_ray_line", "t_dark_veil_blind"]

var t: Object
var db: Dictionary

func run(main: Object) -> void:
	t = main
	db = Db.get_data()
	for n in NAMES:
		var before: int = t.fails
		db.config.difficulty = "normal"
		call(n)
		print(("PASS " if t.fails == before else "FAIL ") + n)
	db.config.difficulty = "normal"

func ok(c: bool, m: String) -> void:
	t.check(c, m)

func U(s, id):
	return Rules.unit(s, id)

func A(spec: Array) -> Dictionary:
	return t.arena(spec)

func texts(res: Dictionary) -> String:
	var out := ""
	for e in res.get("ev", []):
		if e is Dictionary and e.has("s"):
			out += str(e.s) + "|"
	return out

func t_blade_conduct_wet() -> void:
	var s := A([["hero", Vector2i(1, 1)], ["mage", Vector2i(2, 1)]])
	var h = U(s, "hero")
	h.equip.append("copper_dagger")
	var m = U(s, "mage")
	Board.tile(s, m.pos).type = "puddle"
	C.enter_cell(s, db, [], m)
	ok(C.has(s, m, "wet"), "目标站水洼变湿")
	var r: Dictionary = Rules.apply(s, {"type": "skill", "id": "hero", "skill": "strike", "target": m.pos})
	ok(r.ok, "重击打出")
	ok(texts(r).contains("刃上引雷"), "铜刃打湿目标出现刃上引雷 %s" % texts(r))
	ok(C.has(s, U(s, "mage"), "shocked") or C.has(s, U(s, "mage"), "exposed"), "湿+导电近战走雷反应")

	var dry := A([["hero", Vector2i(1, 1)], ["mage", Vector2i(2, 1)]])
	U(dry, "hero").equip.append("copper_dagger")
	var r2: Dictionary = Rules.apply(dry, {"type": "skill", "id": "hero", "skill": "strike", "target": Vector2i(2, 1)})
	ok(not texts(r2).contains("刃上引雷"), "干地铜刃不引雷 %s" % texts(r2))

func t_light_ray_line() -> void:
	var s := A([["hero", Vector2i(2, 2)]])
	var h = U(s, "hero")
	var east := Vector2i(5, 2)
	var diag := Vector2i(4, 4)
	var skew := Vector2i(5, 3)
	var cells: Array = Rules.targets(s, h, "light_ray")
	ok(east in cells, "正向空地可光射")
	ok(diag in cells, "45度斜向可光射")
	ok(not skew in cells, "非45度斜向不能光射")
	Board.tile(s, Vector2i(3, 2)).type = "wall"
	cells = Rules.targets(s, h, "light_ray")
	ok(not east in cells, "中途有墙不能光射")
	var corner := A([["hero", Vector2i(2, 2)]])
	Board.tile(corner, Vector2i(3, 2)).type = "wall"
	var hc = U(corner, "hero")
	ok(not Vector2i(3, 3) in Rules.targets(corner, hc, "light_ray"), "斜向不能穿墙角")

func t_dark_veil_blind() -> void:
	var s := A([["hero", Vector2i(1, 1)], ["mage", Vector2i(3, 1)]])
	var h = U(s, "hero")
	h.skills.append("dark_veil")
	var cells: Array = Rules.targets(s, h, "dark_veil")
	ok(Vector2i(3, 1) in cells, "暗蔽可指定敌人")
	ok(not Vector2i(2, 1) in cells, "暗蔽不能打空地")
	var r: Dictionary = Rules.apply(s, {"type": "skill", "id": "hero", "skill": "dark_veil", "target": Vector2i(3, 1)})
	ok(r.ok, "暗蔽打出")
	ok(C.has(s, U(s, "mage"), "blind"), "暗蔽使目标致盲")
