extends SceneTree
## Headless test for the game server's side of a party's attack on the realm map (docs/design/realm.md, Friends in an
## attack): a siege request from the throne room's map table that names a territory begins the Kingdom's attack and
## marches the members standing there, the refusals say why, the result settles the realm exactly once by the realm's
## rule (the land, the dead, the spoils), and an attack everyone abandons ends as lost. No sockets. Run with:
##   godot --headless --path . --script res://tests/test_realm_party_server.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const HALL: ThroneRoomLayout = preload("res://data/kingdom/throne_room.tres")
const REALM: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const DIR := "user://test_realm_party_server"

var _failures: Array[String] = []
var _state: ServerState


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _ask(op: Dictionary) -> Dictionary:
	var got := [{}]
	_state.handle(op, func(a: Dictionary): got[0] = a)
	return got[0]


func _account(email: String, name: String, invite: String, hero: String) -> Dictionary:
	var a := _ask({"op": "register", "email": email, "name": name, "password": "longpassword", "invite": invite})
	var sheet := CharacterSheet.new()
	sheet.name = hero
	_ask({"op": "vault_put", "token": a.token, "rev": 0, "roster": {"slots": [sheet.to_dict(), null, null]}, "chest": {}})
	return a


func _rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


func _hall(room: Gateway.Room, id: String, at: Vector2i) -> void:
	var r: WorldLink.Remote = room.link.remotes[room.link.player_of(id)]
	r.place = WorldLink.PLACE_HALL
	r.pos = at * CombatSim.UNITS_PER_PX


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	var now := [1000]
	_state.kingdoms.clock = func() -> int: return now[0]
	var ann := _account("a@x.com", "Ann", _state.ensure_bootstrap(), "Una")
	var bob := _account("b@x.com", "Bob", _ask({"op": "make_access", "token": ann.token}).token, "Bran")
	var yard := HALL.map_yard()
	var gateway := Gateway.new(_rules(), Vector2i(5000, 6000), _state, Rect2i(), Rect2i(), Rect2i())
	gateway.siege_yard = Rect2i(100, 100, 50, 50)
	gateway.map_yard = yard
	var room := gateway._open_room("KING1")
	_check(room.link.map_yard == yard and room.link.attack_kit.is_valid(), "the room's host knows the map table and can begin attacks")
	var realm := _state.realm("KING1")
	realm.army = {"grunt": 5, "champion": 1}
	realm.treasury = 100
	var accounts := {1: ann, 2: bob}
	for id in accounts:
		gateway._account_of[id] = accounts[id].account.id
		gateway._clients[id] = null
		gateway._enter(id, room)
		var sheet := CharacterSheet.new()
		sheet.name = "Hero%d" % id
		room.transport.deliver(str(id), "ctl", "H|" + sheet.to_code())
		room.transport.deliver(str(id), "ctl", "R|SLOT|0")
	var land: int = int(REALM.home_touches[0])
	var far := -1
	for t in REALM.territory_count():
		if realm.map.can_attack(t, realm.keep_level(), REALM) == "not_adjacent":
			far = t
			break
	var ask := "S|%d|0|1|0|0|%d"

	# Refusals: standing in the courtyard, standing off the table, a land too far, a bad number.
	for id in [1, 2]:
		room.link.remotes[room.link.player_of(str(id))].pos = yard.get_center() * CombatSim.UNITS_PER_PX
	room.transport.deliver("1", "ctl", ask % [BattleGame.SIEGE_KIND, land])
	_check(room.referees.is_empty() and realm.map.attacking < 0, "in the courtyard the table is out of reach and nothing is locked")
	_hall(room, "1", Vector2i(-400, 280))
	room.transport.deliver("1", "ctl", ask % [BattleGame.SIEGE_KIND, land])
	_check(room.referees.is_empty() and realm.map.attacking < 0, "off the map table is refused")
	_hall(room, "1", yard.get_center())
	_hall(room, "2", yard.get_center())
	room.transport.deliver("1", "ctl", ask % [BattleGame.SIEGE_KIND, far])
	_check(room.referees.is_empty() and realm.map.attacking < 0, "land too far is refused and nothing is locked")
	room.transport.deliver("1", "ctl", ask % [BattleGame.SIEGE_KIND, 999])
	_check(room.referees.is_empty() and realm.map.attacking < 0, "a territory that does not exist is refused")
	room.transport.deliver("1", "ctl", "S|%d|0|1|0|0" % BattleGame.SIEGE_KIND)
	_check(room.referees.is_empty(), "a request that names no territory is the Marshal's, refused from the hall")

	# The march: both at the table go, the starter first, the attack is locked and the kit says attack.
	room.transport.deliver("2", "ctl", ask % [BattleGame.SIEGE_KIND, land])
	_check(room.referees.size() == 1 and room.referees[0] is SiegeKeeper, "a siege keeper follows the party")
	var keeper: SiegeKeeper = room.referees[0]
	_check(keeper.territory == land and realm.map.attacking == land, "the Kingdom's attack on the land is begun")
	_check(keeper.ids.size() == 2 and keeper.ids[0] == room.link.player_of("2"), "both at the table go, the one who asked first")
	var setup: Dictionary = {}
	for run in room.link._runs:
		setup = room.link._runs[run].setup
	var kit: Dictionary = setup.get("kit", {})
	_check(kit.get("mode", "") == "attack" and kit.get("defender", {}).get("race", "") == REALM.defender_kit(land).race, "the kit is an attack on the land's defender")
	_check(int(kit.get("army", {}).get("grunt", 0)) == 5 and int(setup.monster_level) == REALM.threat_of(land), "with the army, at the land's threat")
	_check(room.link.runs.values().all(func(r): return r.free == 0), "the march shows no free seat")
	room.transport.deliver("1", "ctl", ask % [BattleGame.SIEGE_KIND, land])
	_check(room.referees.size() == 1, "one siege at a time per Kingdom")

	# Only the settling seat's word counts, once: the land is taken, two grunts leave the army, spoils are paid.
	now[0] += 120
	room.transport.deliver("1", "ctl", "R|SIEGE|1|grunt:3")
	_check(not keeper.settled, "a seat that is not the settling one cannot settle")
	room.transport.deliver("2", "ctl", "R|SIEGE|1|grunt:2")
	_check(keeper.settled, "the starter's word settles")
	_check(realm.map.is_held(land) and realm.map.attacking < 0, "the land is the Kingdom's")
	_check(realm.army_count(&"grunt") == 3, "the lost soldiers left the army: %d grunts" % realm.army_count(&"grunt"))
	_check(realm.treasury > 100, "the spoils went to the treasury")
	var treasury := realm.treasury
	room.transport.deliver("2", "ctl", "R|SIEGE|1|grunt:2")
	_check(realm.treasury == treasury and realm.army_count(&"grunt") == 3 and realm.map.held.count(land) == 1, "the realm is settled once")
	var before := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": bob.token}).roster.slots[0])
	room.transport.deliver("2", "ctl", "R|SIEGEPAY|600|1|8")
	var after := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": bob.token}).roster.slots[0])
	_check(after.xp > before.xp or after.level > before.level, "each player is paid their own XP")
	_check(not _ask({"op": "vault_get", "token": bob.token}).chest.is_empty(), "and a chest")
	room.transport.deliver("1", "ctl", "O")
	room.transport.deliver("2", "ctl", "O")
	for t in 60:
		gateway.tick()
	_check(room.referees.is_empty(), "when everyone has left the keeper is dropped")

	# A lost attack: no land, the dead gone, the lock open. A win too fast counts as a loss.
	var next := -1
	for t in REALM.territory_count():
		if realm.map.can_attack(t, realm.keep_level(), REALM) == "" and t != land:
			next = t
			break
	_check(next >= 0, "there is more land to attack")
	_hall(room, "1", yard.get_center())
	_hall(room, "2", yard.get_center())
	if next >= 0:
		room.transport.deliver("1", "ctl", ask % [BattleGame.SIEGE_KIND, next])
		_check(room.referees.size() == 1 and realm.map.attacking == next, "the next march begins")
		room.transport.deliver("1", "ctl", "R|SIEGE|1|champion:1")
		_check(not realm.map.is_held(next) and realm.map.attacking < 0 and realm.army_count(&"champion") == 0,
				"a win sooner than the clock allows counts as lost: no land, the champion fell")
		room.transport.deliver("1", "ctl", "O")
		room.transport.deliver("2", "ctl", "O")
		for t in 60:
			gateway.tick()

		# Abandoned: both leave without a word and the attack ends as lost.
		# The other member walked away from the table (the room knows a player by what their game reports).
		_hall(room, "2", yard.get_center() + Vector2i(4000, 4000))
		_hall(room, "1", yard.get_center())
		room.transport.deliver("1", "ctl", ask % [BattleGame.SIEGE_KIND, next])
		_check(room.referees.size() == 1 and realm.map.attacking == next, "a lone member marches alone: a party of one")
		room.transport.deliver("1", "ctl", "O")
		_check(realm.map.attacking < 0 and not realm.map.is_held(next), "an abandoned attack ends as lost")

	# Step 2, the defence of the raid in the air (8th field = 1): refused with no raid, then a party goes, once.
	var defend := "S|%d|0|1|0|0|-1|1" % BattleGame.SIEGE_KIND
	_check(room.link.defence_kit.is_valid(), "the room's host can begin defences")
	for t in 60:
		gateway.tick()
	_hall(room, "1", yard.get_center())
	_hall(room, "2", yard.get_center())
	room.transport.deliver("1", "ctl", defend)
	_check(room.referees.is_empty(), "no raid in the air: refused")
	var raided := false
	for step in 60:
		now[0] += 6 * 3600
		realm.realm_settle(now[0], REALM, _state.CASTLE_CONFIG)
		if not realm.map.raid.is_empty():
			raided = true
			break
	_check(raided, "a raid is announced")
	if raided:
		var tre := realm.treasury
		realm.army = {"grunt": 6}
		_hall(room, "2", yard.get_center() + Vector2i(4000, 4000))
		room.transport.deliver("1", "ctl", "S|%d|0|1|0|0|-1" % BattleGame.SIEGE_KIND)
		_check(room.referees.is_empty() and int(realm.map.raid.begun_at) < 0, "a request without the 8th field is no defence")
		_hall(room, "2", yard.get_center())
		room.transport.deliver("2", "ctl", defend)
		_check(room.referees.size() == 1 and room.referees[0].defending and int(realm.map.raid.begun_at) >= 0, "the party rides out and the raid is locked")
		var guard: SiegeKeeper = room.referees[0]
		_check(guard.ids.size() == 2 and guard.ids[0] == room.link.player_of("2") and guard.territory == -1, "both at the table go, the one who asked first")
		var gsetup: Dictionary = {}
		for run in room.link._runs:
			gsetup = room.link._runs[run].setup
		var gkit: Dictionary = gsetup.get("kit", {})
		var post: Dictionary = gkit.get("outpost", {})
		_check(post.get("territory", -1) == realm.map.raid.territory and post.has("threat") and post.has("race") and post.has("level") and post.has("soldiers") \
				and post.has("fort") and post.has("garrison") and post.has("governor") and int(gkit.get("army", {}).get("grunt", 0)) == 6, "the kit is the castle's plus the outpost")
		_check(int(gsetup.monster_level) == int(realm.map.raid.threat) and not gkit.has("defender"), "at the raid's threat, no attack defender")
		room.transport.deliver("1", "ctl", defend)
		_check(room.referees.size() == 1, "one siege at a time per Kingdom")
		var hold := realm.map.hold_of(int(post.territory))
		now[0] += 120
		room.transport.deliver("1", "ctl", "R|SIEGE|1|grunt:3")
		_check(not guard.settled, "a seat that is not the settling one cannot settle")
		room.transport.deliver("2", "ctl", "R|SIEGE|1|grunt:2")
		_check(guard.settled and realm.map.raid.is_empty() and realm.map.hold_of(int(post.territory)) == hold + 25, "the starter's word beats the raid")
		_check(realm.army_count(&"grunt") == 4 and realm.treasury > tre, "the dead left the army and spoils were paid")
		var after_treasury := realm.treasury
		room.transport.deliver("2", "ctl", "R|SIEGE|1|grunt:2")
		_check(realm.army_count(&"grunt") == 4 and realm.treasury == after_treasury, "settled once")
		room.transport.deliver("1", "ctl", "O")
		room.transport.deliver("2", "ctl", "O")
		for t in 60:
			gateway.tick()
		# Abandoned: the next raid's defence left by everyone ends as lost.
		raided = false
		for step in 80:
			now[0] += 6 * 3600
			realm.realm_settle(now[0], REALM, _state.CASTLE_CONFIG)
			if not realm.map.raid.is_empty():
				raided = true
				break
		_check(raided, "another raid is announced")
		if raided:
			var held_hold := realm.map.hold_of(int(realm.map.raid.territory))
			_hall(room, "1", yard.get_center())
			_hall(room, "2", yard.get_center() + Vector2i(4000, 4000))
			room.transport.deliver("1", "ctl", defend)
			_check(room.referees.size() == 1 and int(realm.map.raid.begun_at) >= 0, "a lone member rides out")
			room.transport.deliver("1", "ctl", "O")
			_check(realm.map.raid.is_empty() and realm.map.hold_of(int(realm.map.news.back().territory)) < held_hold, "an abandoned defence ends as lost")
			_check(realm.map.news.back().kind == "lost_raid", "the news tells it")
	gateway.close()
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + f))
	if _failures.is_empty():
		print("test_realm_party_server: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
