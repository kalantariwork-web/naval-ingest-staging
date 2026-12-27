class_name Rewards
extends RefCounted
## قواعد غنیمت، غرق شدن و تعمیر.

const REPAIR_COST_PER_HP := 0.25
const SINK_CARGO_LOSS := 0.5


## غرق شدن: ۵۰٪ محموله سفر از بین می‌رود. مقدارهای فرد به بالا گرد می‌شوند (باقی‌مانده به نفع بازیکن).
static func apply_sink_loss(cargo: Dictionary) -> Dictionary:
	var kept := {}
	var lost := {}
	for k in cargo:
		var v: int = int(cargo[k])
		var k_keep: int = int(round(float(v) * (1.0 - SINK_CARGO_LOSS)))
		kept[k] = k_keep
		lost[k] = v - k_keep
	return {"kept": kept, "lost": lost}


## هزینه تعمیر بر حسب سکه: هر HP ربع سکه، رو به بالا.
static func repair_cost(missing_hp: float) -> int:
	return int(ceil(maxf(missing_hp, 0.0) * REPAIR_COST_PER_HP))
