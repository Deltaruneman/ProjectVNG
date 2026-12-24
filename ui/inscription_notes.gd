extends RefCounted
## Keyword colours and short explanations shown inside an inscription card on hover.
## Numbers mirror the rules in arcana_rewards.gd, enemy.gd and player.gd.
const BURN := "ff9a4d"
const SLOW := "7fd0ff"
const RAGE := "ff826e"
const STAMINA := "8fe3a0"
const SPELL := "6fe0cf"
const WAIT := "ffd478"
## Keeps a coloured phrase on one line.
const NBSP := "\u00a0"
const TERMS := {
	"burn": ["Thiêu đốt", BURN, "mất thêm máu trong 1 giây"],
	"slow": ["Làm chậm", SLOW, "quái chỉ còn 50% tốc độ"],
	"spell": ["Hồi phép", SPELL, "thời gian chờ của kỹ năng"],
	"rage": ["Nộ", RAGE, "đầy 100 thì dùng được Tuyệt kỹ"],
	"stamina": ["Thể lực", STAMINA, "dùng để lướt, đỡ và tung chiêu"],
	"wait": ["Hồi", WAIT, "thời gian chờ giữa 2 lần kích hoạt"],
}
const CARD_TERMS := {
	"ember": ["burn", "wait"], "frost": ["slow", "wait"], "tempo": ["spell", "wait"],
	"fury": ["rage", "wait"], "resolve": ["stamina", "wait"], "reprise": ["spell", "rage", "wait"],
}
## Longest phrases first, so "hồi phép" is not split by a shorter match.
const HIGHLIGHTS := {
	"ember": [["Thiêu đốt", BURN]], "frost": [["làm chậm 1,5s", SLOW]],
	"tempo": [["−0,5s hồi phép", SPELL]], "fury": [["+5 Nộ", RAGE]],
	"resolve": [["+20 Thể lực", STAMINA]],
	"reprise": [["−1s hồi phép", SPELL], ["+10 Nộ", RAGE]],
}

static func description(id: String, text: String) -> String:
	var result := text
	var phrases: Array = HIGHLIGHTS.get(id, [])
	for entry: Array in phrases:
		# Two unbreakable phrases would push the longest card onto a third line.
		var phrase := str(entry[0]).replace(" ", NBSP) if phrases.size() == 1 else str(entry[0])
		result = result.replace(entry[0], "[color=#%s]%s[/color]" % [entry[1], phrase])
	var at := result.rfind("Hồi: ")
	if at >= 0:
		var value := result.substr(at + 5).trim_suffix(".")
		result = result.left(at) + "Hồi: [color=#%s]%s[/color]." % [WAIT, value]
	return result

static func notes(id: String) -> String:
	var lines: PackedStringArray = []
	for key: String in CARD_TERMS.get(id, []):
		var term: Array = TERMS[key]
		lines.append("[color=#%s]%s[/color] · %s" % [term[1], term[0], term[2]])
	return "\n".join(lines)
