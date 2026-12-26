extends Node
class_name KLBankSystem

const INTEREST := 0.005
const INTEREST_CAP := 100000

var state: KLGameState

func setup(s: KLGameState) -> void:
	state = s

func deposit(amount: int) -> String:
	if amount < 1 or state.cash < amount:
		return "!Uang tunai tidak cukup."
	state.cash -= amount
	state.bank += amount
	return "Menabung %s." % KLGameState.money(amount)

func withdraw(amount: int) -> String:
	if amount < 1 or state.bank < amount:
		return "!Saldo tabungan tidak cukup."
	state.bank -= amount
	state.cash += amount
	return "Menarik %s." % KLGameState.money(amount)

func on_new_day() -> void:
	state.bank += mini(INTEREST_CAP, int(state.bank * INTEREST))
