class_name Recruit
extends RefCounted

## 征兵：一次按权重随机抽 BATCH 个一级守卫（DESIGN §2.9）。字库只有兵 / 弓 / 炮 / 士。

const BATCH := 6

const POOL := {
	"bing": {"weight": 35, "glyph": preload("res://art/tile/bing_glyph.png")},
	"gong": {"weight": 30, "glyph": preload("res://art/tile/gong_glyph.png")},
	"shi": {"weight": 20, "glyph": preload("res://art/tile/shi_glyph.png")},
	"pao": {"weight": 15, "glyph": preload("res://art/tile/pao_glyph.png")},
}


static func roll(rng: RandomNumberGenerator) -> Array[String]:
	var total := 0
	for k in POOL:
		total += int(POOL[k]["weight"])
	var out: Array[String] = []
	for i in BATCH:
		var r := rng.randi_range(1, total)
		for k in POOL:
			r -= int(POOL[k]["weight"])
			if r <= 0:
				out.append(k)
				break
	return out


static func glyph(key: String) -> Texture2D:
	return POOL[key]["glyph"] if POOL.has(key) else null
