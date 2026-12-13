extends Node
## Monetization test double (MONETIZATION.md requires this order).
## This is a FAKE version for safe testing only. No real ads, no real
## payments, no network, no SDK. A real adapter may replace it only
## after store review and child-safety checks.

signal purchase_completed(product_id: String)
signal ad_finished(ad_type: String, rewarded: bool)

const PRODUCTS := {
	"remove_ads": {"name": "Remove ads", "price_display": "KSh 299 (test)", "premium": true},
	"premium_pack": {"name": "Premium pack", "price_display": "KSh 599 (test)", "premium": true},
}

var _owned: Dictionary = {}
var _test_mode := true


func is_test_mode() -> bool:
	return _test_mode


func is_premium() -> bool:
	return bool(_owned.get("premium_pack", false)) or bool(_owned.get("remove_ads", false))


func owns(product_id: String) -> bool:
	return bool(_owned.get(product_id, false))


func purchase(product_id: String) -> bool:
	# Test double: always succeeds instantly, charges nothing.
	if not PRODUCTS.has(product_id):
		return false
	_owned[product_id] = true
	purchase_completed.emit(product_id)
	return true


func restore_purchases() -> void:
	# Test double: nothing to restore. Kept so screens can call it safely.
	pass


func show_ad(ad_type: String) -> bool:
	# Test double: no ad is shown. Rewarded ads report success at once.
	if is_premium():
		return false
	ad_finished.emit(ad_type, true)
	return true


func load_owned(data: Dictionary) -> void:
	_owned = data.duplicate()


func owned_data() -> Dictionary:
	return _owned.duplicate()
