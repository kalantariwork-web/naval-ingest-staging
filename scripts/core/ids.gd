class_name Ids
extends RefCounted
## سازنده شناسه‌های یکتا و ساده برای اتصال آینده به سرور EGHLIM.
## انواع شناسه: Player، Harbor، Ship، Crew، Mission، Reward Transaction.

const PREFIXES := {
	"player": "plr",
	"harbor": "hrb",
	"ship": "shp",
	"crew": "cre",
	"mission": "msn",
	"transaction": "txn",
}

static var _counter := 0

static func new_id(kind: String, rng: RandomNumberGenerator = null) -> String:
	_counter += 1
	var r := rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()
	var prefix: String = PREFIXES.get(kind, kind)
	var stamp: int = int(Time.get_unix_time_from_system())
	return "%s_%x%06x%03x" % [prefix, stamp, r.randi() & 0xFFFFFF, _counter % 0x1000]

static func player_id() -> String:
	return new_id("player")

static func harbor_id() -> String:
	return new_id("harbor")

static func ship_id() -> String:
	return new_id("ship")

static func crew_id() -> String:
	return new_id("crew")

static func transaction_id() -> String:
	return new_id("transaction")
