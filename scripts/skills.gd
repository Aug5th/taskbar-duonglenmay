extends RefCounted
## Each hero's skill tree. Every tree has a root move and two branches for two build directions.
## How each move works is in battle_sim.gd: _cast_hero (active) and the places that read unit.mod (passive).

const Loc := preload("res://scripts/loc.gd")

## 1 point every this many levels. The max level (180) has 36 points: enough for one branch (28 points) with a few
## left over, not enough for both, so a direction must be chosen.
const LEVELS_PER_POINT := 5
## Number of active skills carried at once.
const SLOTS := 2
## Points required in earlier tiers of the same branch to unlock this tier.
const TIER_NEED: Array[int] = [0, 4, 8, 12, 18]

## v: each stat is [value at level 1, added per level]; the words in curly braces in desc come from here.
## With "cd" it is an active skill, without it a passive: passive stat names match unit.mod in battle_sim.gd.
## need: extra condition to use the move (hurt = someone is wounded, poisoned = some enemy is poisoned).
## auto: a body cultivator move that triggers by itself, has no cooldown and takes no slot; also a passive stat,
## when it goes off is in battle_sim.gd.
const TREES: Dictionary = {
	"thuan": {
		"root": {
			"name": "SKILL_THUAN_ROOT_NAME", "icon": "mountain", "color": "e8b84a", "max": 5, "cd": [8.0, 0.0], "range": 110.0,
			"v": {"dmg": [180, 30], "stun": [1.4, 0.1]},
			"desc": "SKILL_THUAN_ROOT_DESC",
		},
		"branches": [
			{"name": "SKILL_THUAN_BRANCH_1_NAME", "hint": "SKILL_THUAN_BRANCH_1_HINT", "color": "5fb8d9", "nodes": [
				{"id": "thuan_kim", "tier": 0, "name": "SKILL_THUAN_KIM_NAME", "icon": "heart", "color": "e2574c", "max": 5, "v": {"hp_pct": [6, 6]}, "desc": "SKILL_THUAN_KIM_DESC"},
				{"id": "thuan_cuong_khi", "tier": 0, "name": "SKILL_THUAN_CUONG_KHI_NAME", "icon": "shield", "color": "7fa8d0", "max": 5, "v": {"guard": [3, 3]}, "desc": "SKILL_THUAN_CUONG_KHI_DESC"},
				{"id": "thuan_vung", "tier": 1, "name": "SKILL_THUAN_VUNG_NAME", "icon": "taunt", "color": "f0a63c", "max": 5, "cd": [12.0, 0.0], "range": 260.0, "v": {"shield": [18, 4], "time": [3, 0.4]}, "desc": "SKILL_THUAN_VUNG_DESC"},
				{"id": "thuan_phan", "tier": 2, "name": "SKILL_THUAN_PHAN_NAME", "icon": "thorns", "color": "9fd84a", "max": 5, "v": {"thorns": [10, 10]}, "desc": "SKILL_THUAN_PHAN_DESC"},
				{"id": "thuan_ho", "tier": 3, "name": "SKILL_THUAN_HO_NAME", "icon": "dome", "color": "8fe0ff", "max": 5, "cd": [14.0, 0.0], "range": 260.0, "v": {"shield": [12, 3]}, "desc": "SKILL_THUAN_HO_DESC"},
				{"id": "thuan_diet", "tier": 4, "name": "SKILL_THUAN_DIET_NAME", "icon": "phoenix", "color": "ffd75e", "max": 3, "v": {"undying": [15, 10]}, "desc": "SKILL_THUAN_DIET_DESC"},
			]},
			{"name": "SKILL_THUAN_BRANCH_2_NAME", "hint": "SKILL_THUAN_BRANCH_2_HINT", "color": "f08a5a", "nodes": [
				{"id": "thuan_trong", "tier": 0, "name": "SKILL_THUAN_TRONG_NAME", "icon": "sword", "color": "cfdbe4", "max": 5, "v": {"atk_pct": [6, 6]}, "desc": "SKILL_THUAN_TRONG_DESC"},
				{"id": "thuan_giap", "tier": 0, "name": "SKILL_THUAN_GIAP_NAME", "icon": "crack", "color": "c98a4a", "max": 5, "v": {"sunder": [3, 3]}, "desc": "SKILL_THUAN_GIAP_DESC"},
				{"id": "thuan_khai", "tier": 1, "name": "SKILL_THUAN_KHAI_NAME", "icon": "slash", "color": "8fe0ff", "max": 5, "cd": [7.0, 0.0], "range": 110.0, "v": {"dmg": [340, 50]}, "desc": "SKILL_THUAN_KHAI_DESC"},
				{"id": "thuan_khi", "tier": 2, "name": "SKILL_THUAN_KHI_NAME", "icon": "wind", "color": "8fd6ae", "max": 5, "v": {"cleave": [12, 12]}, "desc": "SKILL_THUAN_KHI_DESC"},
				{"id": "thuan_cuong", "tier": 3, "name": "SKILL_THUAN_CUONG_NAME", "icon": "rage", "color": "ff6a4a", "max": 5, "cd": [14.0, 0.0], "range": 130.0, "v": {"haste": [40, 8], "leech": [8, 2]}, "desc": "SKILL_THUAN_CUONG_DESC"},
				{"id": "thuan_suc", "tier": 4, "name": "SKILL_THUAN_SUC_NAME", "icon": "fist", "color": "ffb04a", "max": 3, "v": {"hp_atk": [1, 1]}, "desc": "SKILL_THUAN_SUC_DESC"},
			]},
		],
	},
	"kiem": {
		"root": {
			"name": "SKILL_KIEM_ROOT_NAME", "icon": "rain", "color": "8fe0ff", "max": 5, "cd": [7.0, 0.0], "range": 250.0,
			"v": {"count": [6, 1], "dmg": [110, 5]},
			"desc": "SKILL_KIEM_ROOT_DESC",
		},
		"branches": [
			{"name": "SKILL_KIEM_BRANCH_1_NAME", "hint": "SKILL_KIEM_BRANCH_1_HINT", "color": "8fe0ff", "nodes": [
				{"id": "kiem_khoai", "tier": 0, "name": "SKILL_KIEM_KHOAI_NAME", "icon": "wind", "color": "8fd6ae", "max": 5, "v": {"haste": [5, 5]}, "desc": "SKILL_KIEM_KHOAI_DESC"},
				{"id": "kiem_phan", "tier": 0, "name": "SKILL_KIEM_PHAN_NAME", "icon": "twin", "color": "cfdbe4", "max": 5, "v": {"multi": [8, 8]}, "desc": "SKILL_KIEM_PHAN_DESC"},
				{"id": "kiem_tran", "tier": 1, "name": "SKILL_KIEM_TRAN_NAME", "icon": "circle", "color": "5fb8d9", "max": 5, "cd": [11.0, 0.0], "range": 260.0, "v": {"dmg": [55, 10], "slow": [35, 5]}, "desc": "SKILL_KIEM_TRAN_DESC"},
				{"id": "kiem_quy", "tier": 2, "name": "SKILL_KIEM_QUY_NAME", "icon": "star", "color": "ffd75e", "max": 5, "v": {"skill_dmg": [7, 7]}, "desc": "SKILL_KIEM_QUY_DESC"},
				{"id": "kiem_ha", "tier": 3, "name": "SKILL_KIEM_HA_NAME", "icon": "river", "color": "7cc4ea", "max": 5, "cd": [12.0, 0.0], "range": 330.0, "v": {"dmg": [240, 35]}, "desc": "SKILL_KIEM_HA_DESC"},
				{"id": "kiem_tan", "tier": 4, "name": "SKILL_KIEM_TAN_NAME", "icon": "clock", "color": "b8a0ff", "max": 3, "v": {"flow": [0.1, 0.1]}, "desc": "SKILL_KIEM_TAN_DESC"},
			]},
			{"name": "SKILL_KIEM_BRANCH_2_NAME", "hint": "SKILL_KIEM_BRANCH_2_HINT", "color": "ffd75e", "nodes": [
				{"id": "kiem_nhan", "tier": 0, "name": "SKILL_KIEM_NHAN_NAME", "icon": "eye", "color": "ffd75e", "max": 5, "v": {"crit": [3, 3]}, "desc": "SKILL_KIEM_NHAN_DESC"},
				{"id": "kiem_cot", "tier": 0, "name": "SKILL_KIEM_COT_NAME", "icon": "sword", "color": "cfdbe4", "max": 5, "v": {"crit_dmg": [12, 12]}, "desc": "SKILL_KIEM_COT_DESC"},
				{"id": "kiem_nhat", "tier": 1, "name": "SKILL_KIEM_NHAT_NAME", "icon": "pierce", "color": "f4fbff", "max": 5, "cd": [9.0, 0.0], "range": 300.0, "v": {"dmg": [300, 45]}, "desc": "SKILL_KIEM_NHAT_DESC"},
				{"id": "kiem_truy", "tier": 2, "name": "SKILL_KIEM_TRUY_NAME", "icon": "skull", "color": "e06a9c", "max": 5, "v": {"finish": [8, 8]}, "desc": "SKILL_KIEM_TRUY_DESC"},
				{"id": "kiem_tam", "tier": 3, "name": "SKILL_KIEM_TAM_NAME", "icon": "rage", "color": "8fe0ff", "max": 5, "cd": [14.0, 0.0], "range": 260.0, "v": {"crit": [25, 5], "atk": [15, 5]}, "desc": "SKILL_KIEM_TAM_DESC"},
				{"id": "kiem_doat", "tier": 4, "name": "SKILL_KIEM_DOAT_NAME", "icon": "moon", "color": "c06af0", "max": 3, "v": {"execute": [5, 4], "boss_dmg": [8, 8]}, "desc": "SKILL_KIEM_DOAT_DESC"},
			]},
		],
	},
	"phap": {
		"root": {
			"name": "SKILL_PHAP_ROOT_NAME", "icon": "drop", "color": "8fe388", "max": 5, "cd": [10.0, 0.0], "range": 290.0,
			"v": {"heal": [220, 30], "life": [8, 1], "dmg": [110, 15]},
			"desc": "SKILL_PHAP_ROOT_DESC",
		},
		"branches": [
			{"name": "SKILL_PHAP_BRANCH_1_NAME", "hint": "SKILL_PHAP_BRANCH_1_HINT", "color": "8fe388", "nodes": [
				{"id": "phap_tam", "tier": 0, "name": "SKILL_PHAP_TAM_NAME", "icon": "heart", "color": "f09aa0", "max": 5, "v": {"heal_pct": [8, 8]}, "desc": "SKILL_PHAP_TAM_DESC"},
				{"id": "phap_duong", "tier": 0, "name": "SKILL_PHAP_DUONG_NAME", "icon": "sprout", "color": "7fc46b", "max": 5, "v": {"aura_regen": [0.3, 0.3]}, "desc": "SKILL_PHAP_DUONG_DESC"},
				{"id": "phap_lien", "tier": 1, "name": "SKILL_PHAP_LIEN_NAME", "icon": "lotus", "color": "ff9ac8", "max": 5, "cd": [9.0, 0.0], "range": 290.0, "need": "hurt", "v": {"shield": [25, 5]}, "desc": "SKILL_PHAP_LIEN_DESC"},
				{"id": "phap_thanh", "tier": 2, "name": "SKILL_PHAP_THANH_NAME", "icon": "clock", "color": "8fe0ff", "max": 5, "v": {"cdr": [4, 4]}, "desc": "SKILL_PHAP_THANH_DESC"},
				{"id": "phap_vu", "tier": 3, "name": "SKILL_PHAP_VU_NAME", "icon": "cloud", "color": "b6fff0", "max": 5, "cd": [14.0, 0.0], "range": 290.0, "need": "hurt", "v": {"heal": [4, 0.8]}, "desc": "SKILL_PHAP_VU_DESC"},
				{"id": "phap_sinh", "tier": 4, "name": "SKILL_PHAP_SINH_NAME", "icon": "phoenix", "color": "ffd75e", "max": 3, "v": {"aura_revive": [30, 30]}, "desc": "SKILL_PHAP_SINH_DESC"},
			]},
			{"name": "SKILL_PHAP_BRANCH_2_NAME", "hint": "SKILL_PHAP_BRANCH_2_HINT", "color": "ff8a4a", "nodes": [
				{"id": "phap_hoa_tam", "tier": 0, "name": "SKILL_PHAP_HOA_TAM_NAME", "icon": "star", "color": "ffb04a", "max": 5, "v": {"atk_pct": [6, 6]}, "desc": "SKILL_PHAP_HOA_TAM_DESC"},
				{"id": "phap_thieu", "tier": 0, "name": "SKILL_PHAP_THIEU_NAME", "icon": "flame", "color": "ff6a4a", "max": 5, "v": {"burn": [8, 8]}, "desc": "SKILL_PHAP_THIEU_DESC"},
				{"id": "phap_loi", "tier": 1, "name": "SKILL_PHAP_LOI_NAME", "icon": "bolt", "color": "ffe27a", "max": 5, "cd": [9.0, 0.0], "range": 300.0, "v": {"count": [3, 0.5], "dmg": [200, 30]}, "desc": "SKILL_PHAP_LOI_DESC"},
				{"id": "phap_lan", "tier": 2, "name": "SKILL_PHAP_LAN_NAME", "icon": "blast", "color": "6ff0d0", "max": 5, "v": {"splash": [15, 15]}, "desc": "SKILL_PHAP_LAN_DESC"},
				{"id": "phap_hai", "tier": 3, "name": "SKILL_PHAP_HAI_NAME", "icon": "rage", "color": "ff5a3a", "max": 5, "cd": [13.0, 0.0], "range": 290.0, "v": {"dmg": [75, 12]}, "desc": "SKILL_PHAP_HAI_DESC"},
				{"id": "phap_nghich", "tier": 4, "name": "SKILL_PHAP_NGHICH_NAME", "icon": "circle", "color": "8fe388", "max": 3, "v": {"mercy": [8, 6]}, "desc": "SKILL_PHAP_NGHICH_DESC"},
			]},
		],
	},
	"anh": {
		"root": {
			"name": "SKILL_ANH_ROOT_NAME", "icon": "dagger", "color": "ff5a6e", "max": 5, "cd": [7.0, 0.0], "range": 230.0,
			"v": {"dmg": [170, 30]},
			"desc": "SKILL_ANH_ROOT_DESC",
		},
		"branches": [
			{"name": "SKILL_ANH_BRANCH_1_NAME", "hint": "SKILL_ANH_BRANCH_1_HINT", "color": "ff5a6e", "nodes": [
				{"id": "anh_y", "tier": 0, "name": "SKILL_ANH_Y_NAME", "icon": "eye", "color": "ff5a6e", "max": 5, "v": {"crit": [3, 3]}, "desc": "SKILL_ANH_Y_DESC"},
				{"id": "anh_huyet", "tier": 0, "name": "SKILL_ANH_HUYET_NAME", "icon": "crack", "color": "e06a9c", "max": 5, "v": {"crit_dmg": [12, 12]}, "desc": "SKILL_ANH_HUYET_DESC"},
				{"id": "anh_lien", "tier": 1, "name": "SKILL_ANH_LIEN_NAME", "icon": "slash", "color": "ff8f7a", "max": 5, "cd": [8.0, 0.0], "range": 130.0, "v": {"dmg": [85, 12]}, "desc": "SKILL_ANH_LIEN_DESC"},
				{"id": "anh_co", "tier": 2, "name": "SKILL_ANH_CO_NAME", "icon": "pierce", "color": "f4fbff", "max": 5, "v": {"opener": [9, 9]}, "desc": "SKILL_ANH_CO_DESC"},
				{"id": "anh_vu_dieu", "tier": 3, "name": "SKILL_ANH_VU_DIEU_NAME", "icon": "twin", "color": "c06af0", "max": 5, "cd": [13.0, 0.0], "range": 260.0, "v": {"dmg": [160, 25]}, "desc": "SKILL_ANH_VU_DIEU_DESC"},
				{"id": "anh_doat", "tier": 4, "name": "SKILL_ANH_DOAT_NAME", "icon": "skull", "color": "ff5a6e", "max": 3, "v": {"reap": [0.8, 0.6]}, "desc": "SKILL_ANH_DOAT_DESC"},
			]},
			{"name": "SKILL_ANH_BRANCH_2_NAME", "hint": "SKILL_ANH_BRANCH_2_HINT", "color": "9fd84a", "nodes": [
				{"id": "anh_doc", "tier": 0, "name": "SKILL_ANH_DOC_NAME", "icon": "drop", "color": "9fd84a", "max": 5, "v": {"poison": [6, 6]}, "desc": "SKILL_ANH_DOC_DESC"},
				{"id": "anh_bo", "tier": 0, "name": "SKILL_ANH_BO_NAME", "icon": "wind", "color": "9a68c4", "max": 5, "v": {"dodge": [4, 4]}, "desc": "SKILL_ANH_BO_DESC"},
				{"id": "anh_vu", "tier": 1, "name": "SKILL_ANH_VU_NAME", "icon": "cloud", "color": "9fd84a", "max": 5, "cd": [12.0, 0.0], "range": 250.0, "v": {"dmg": [45, 8], "slow": [25, 5]}, "desc": "SKILL_ANH_VU_DESC"},
				{"id": "anh_coc", "tier": 2, "name": "SKILL_ANH_COC_NAME", "icon": "bone", "color": "e8e4d0", "max": 5, "v": {"rot": [3, 3]}, "desc": "SKILL_ANH_COC_DESC"},
				{"id": "anh_boc", "tier": 3, "name": "SKILL_ANH_BOC_NAME", "icon": "blast", "color": "b4f05a", "max": 5, "cd": [10.0, 0.0], "range": 280.0, "need": "poisoned", "v": {"dmg": [120, 20], "burst": [150, 20]}, "desc": "SKILL_ANH_BOC_DESC"},
				{"id": "anh_hut", "tier": 4, "name": "SKILL_ANH_HUT_NAME", "icon": "heart", "color": "9fd84a", "max": 3, "v": {"drain": [15, 10]}, "desc": "SKILL_ANH_HUT_DESC"},
			]},
		],
	},
	"trieu": {
		"root": {
			"name": "SKILL_TRIEU_ROOT_NAME", "icon": "paw", "color": "ffc46a", "max": 5, "cd": [7.0, -0.5], "range": 290.0,
			"v": {"heal": [50, 10]},
			"desc": "SKILL_TRIEU_ROOT_DESC",
		},
		"branches": [
			{"name": "SKILL_TRIEU_BRANCH_1_NAME", "hint": "SKILL_TRIEU_BRANCH_1_HINT", "color": "ffc46a", "nodes": [
				{"id": "trieu_khe", "tier": 0, "name": "SKILL_TRIEU_KHE_NAME", "icon": "heart", "color": "5fd0c0", "max": 5, "v": {"pet_hp": [9, 9]}, "desc": "SKILL_TRIEU_KHE_DESC"},
				{"id": "trieu_da", "tier": 0, "name": "SKILL_TRIEU_DA_NAME", "icon": "claw", "color": "f0a63c", "max": 5, "v": {"pet_atk": [9, 9]}, "desc": "SKILL_TRIEU_DA_DESC"},
				{"id": "trieu_hong", "tier": 1, "name": "SKILL_TRIEU_HONG_NAME", "icon": "rage", "color": "ffb04a", "max": 5, "cd": [12.0, 0.0], "range": 290.0, "v": {"haste": [45, 8], "heal": [10, 2]}, "desc": "SKILL_TRIEU_HONG_DESC"},
				{"id": "trieu_bay", "tier": 2, "name": "SKILL_TRIEU_BAY_NAME", "icon": "paw", "color": "e8b84a", "max": 5, "v": {"pack": [2, 2]}, "desc": "SKILL_TRIEU_BAY_DESC"},
				{"id": "trieu_giang", "tier": 3, "name": "SKILL_TRIEU_GIANG_NAME", "icon": "mountain", "color": "8ff0dc", "max": 5, "cd": [13.0, 0.0], "range": 290.0, "v": {"dmg": [110, 18]}, "desc": "SKILL_TRIEU_GIANG_DESC"},
				{"id": "trieu_song", "tier": 4, "name": "SKILL_TRIEU_SONG_NAME", "icon": "twin", "color": "ffd75e", "max": 2, "v": {"twin": [1, 1]}, "desc": "SKILL_TRIEU_SONG_DESC"},
			]},
			{"name": "SKILL_TRIEU_BRANCH_2_NAME", "hint": "SKILL_TRIEU_BRANCH_2_HINT", "color": "d69aff", "nodes": [
				{"id": "trieu_dieu", "tier": 0, "name": "SKILL_TRIEU_DIEU_NAME", "icon": "butterfly", "color": "ffb04a", "max": 5, "v": {"atk_pct": [6, 6]}, "desc": "SKILL_TRIEU_DIEU_DESC"},
				{"id": "trieu_phan", "tier": 0, "name": "SKILL_TRIEU_PHAN_NAME", "icon": "star", "color": "d69aff", "max": 5, "v": {"daze": [6, 6]}, "desc": "SKILL_TRIEU_PHAN_DESC"},
				{"id": "trieu_loan", "tier": 1, "name": "SKILL_TRIEU_LOAN_NAME", "icon": "swarm", "color": "ffc46a", "max": 5, "cd": [8.0, 0.0], "range": 290.0, "v": {"count": [6, 1], "dmg": [80, 8]}, "desc": "SKILL_TRIEU_LOAN_DESC"},
				{"id": "trieu_co", "tier": 2, "name": "SKILL_TRIEU_CO_NAME", "icon": "note", "color": "ffe9a0", "max": 5, "v": {"aura_dmg": [2, 2]}, "desc": "SKILL_TRIEU_CO_DESC"},
				{"id": "trieu_mien", "tier": 3, "name": "SKILL_TRIEU_MIEN_NAME", "icon": "moon", "color": "b8a0ff", "max": 5, "cd": [13.0, 0.0], "range": 290.0, "v": {"dmg": [120, 20], "stun": [1.6, 0.2]}, "desc": "SKILL_TRIEU_MIEN_DESC"},
				{"id": "trieu_ho", "tier": 4, "name": "SKILL_TRIEU_HO_NAME", "icon": "butterfly", "color": "d69aff", "max": 3, "v": {"multi": [20, 15]}, "desc": "SKILL_TRIEU_HO_DESC"},
			]},
		],
	},
	"quyen": {
		# Innate: owned from the start, costs no points, read only. brief: the reminder line on moves that make use of it.
		"innate": {"name": "SKILL_QUYEN_BLOOD_NAME", "icon": "blood", "color": "ff3c3c", "desc": "SKILL_QUYEN_BLOOD_DESC", "gain": "SKILL_QUYEN_BLOOD_GAIN", "loss": "SKILL_QUYEN_BLOOD_LOSS", "keep": "SKILL_QUYEN_BLOOD_KEEP", "brief": "SKILL_QUYEN_BLOOD_BRIEF"},
		"root": {
			"name": "SKILL_QUYEN_ROOT_NAME", "icon": "knuckle", "color": "f08a4a", "max": 5, "auto": true,
			"v": {"heavy": [185, 6]}, "desc": "SKILL_QUYEN_ROOT_DESC",
		},
		"branches": [
			{"name": "SKILL_QUYEN_BRANCH_1_NAME", "hint": "SKILL_QUYEN_BRANCH_1_HINT", "color": "d99a5a", "nodes": [
				{"id": "quyen_dichcan", "tier": 0, "name": "SKILL_QUYEN_DICHCAN_NAME", "icon": "muscle", "color": "e2574c", "max": 5, "v": {"hp_pct": [6, 6]}, "desc": "SKILL_QUYEN_DICHCAN_DESC"},
				{"id": "quyen_dongbi", "tier": 0, "name": "SKILL_QUYEN_DONGBI_NAME", "icon": "hide", "color": "d99a5a", "max": 5, "v": {"hide": [4, 4]}, "desc": "SKILL_QUYEN_DONGBI_DESC"},
				{"id": "quyen_an", "tier": 1, "name": "SKILL_QUYEN_AN_NAME", "icon": "bond", "color": "e2475a", "max": 5, "auto": true, "v": {"share": [9, 1.2]}, "desc": "SKILL_QUYEN_AN_DESC"},
				{"id": "quyen_sinhco", "tier": 2, "name": "SKILL_QUYEN_SINHCO_NAME", "icon": "vigor", "color": "8fe388", "max": 5, "v": {"regrow": [0.6, 0.3]}, "desc": "SKILL_QUYEN_SINHCO_DESC"},
				{"id": "quyen_kim", "tier": 3, "name": "SKILL_QUYEN_KIM_NAME", "icon": "diamond", "color": "ffd75e", "max": 5, "auto": true, "v": {"iron": [2.5, 0.2], "plate": [35, 3]}, "desc": "SKILL_QUYEN_KIM_DESC"},
				{"id": "quyen_tuchien", "tier": 4, "name": "SKILL_QUYEN_TUCHIEN_NAME", "icon": "banner", "color": "ff6a5a", "max": 3, "v": {"last": [2, 1]}, "desc": "SKILL_QUYEN_TUCHIEN_DESC"},
			]},
			{"name": "SKILL_QUYEN_BRANCH_2_NAME", "hint": "SKILL_QUYEN_BRANCH_2_HINT", "color": "ff6a4a", "nodes": [
				{"id": "quyen_manluc", "tier": 0, "name": "SKILL_QUYEN_MANLUC_NAME", "icon": "horns", "color": "e8c890", "max": 5, "v": {"atk_pct": [6, 6]}, "desc": "SKILL_QUYEN_MANLUC_DESC"},
				{"id": "quyen_lien", "tier": 0, "name": "SKILL_QUYEN_LIEN_NAME", "icon": "fists", "color": "f0a63c", "max": 5, "v": {"haste": [12, 7]}, "desc": "SKILL_QUYEN_LIEN_DESC"},
				{"id": "quyen_liet", "tier": 1, "name": "SKILL_QUYEN_LIET_NAME", "icon": "barrage", "color": "ff8a4a", "max": 5, "auto": true, "v": {"flurry": [96, 4]}, "desc": "SKILL_QUYEN_LIET_DESC"},
				{"id": "quyen_no", "tier": 2, "name": "SKILL_QUYEN_NO_NAME", "icon": "glare", "color": "ff4a4a", "max": 5, "v": {"fury": [0.2, 0.2]}, "desc": "SKILL_QUYEN_NO_DESC"},
				{"id": "quyen_nhien", "tier": 3, "name": "SKILL_QUYEN_NHIEN_NAME", "icon": "burn", "color": "ff6a3a", "max": 5, "auto": true, "v": {"ember": [20, 3], "zeal": [14, 2]}, "desc": "SKILL_QUYEN_NHIEN_DESC"},
				{"id": "quyen_chien", "tier": 4, "name": "SKILL_QUYEN_CHIEN_NAME", "icon": "thirst", "color": "e0506a", "max": 3, "v": {"thirst": [8, 4]}, "desc": "SKILL_QUYEN_CHIEN_DESC"},
			]},
		],
	},
}

static var _nodes: Dictionary = {}


## Every node in a hero's tree, root move first: {id: node}. The root move's id equals the hero's id.
static func nodes(kind: String) -> Dictionary:
	if not _nodes.has(kind):
		var tree: Dictionary = TREES[kind]
		var root: Dictionary = tree.root.duplicate()
		root.merge({"id": kind, "tier": -1, "branch": -1})
		var result := {kind: root}
		for i in tree.branches.size():
			for raw: Dictionary in tree.branches[i].nodes:
				var node := raw.duplicate()
				node.branch = i
				result[raw.id] = node
		_nodes[kind] = result
	return _nodes[kind]


## The node with this id. The part before the first underscore is the hero id.
static func node(id: String) -> Dictionary:
	var kind := id.get_slice("_", 0)
	return nodes(kind).get(id, {}) if TREES.has(kind) else {}


static func is_active(id: String) -> bool:
	return node(id).has("cd")


static func value(id: String, key: String, rank: int) -> float:
	var pair: Array = node(id).v[key]
	return float(pair[0]) + float(pair[1]) * (rank - 1)


static func cooldown(id: String, rank: int) -> float:
	var pair: Array = node(id).cd
	return float(pair[0]) + float(pair[1]) * (rank - 1)


static func points(level: int) -> int:
	@warning_ignore("integer_division")
	return level / LEVELS_PER_POINT


## Description at this level. With next = true, the stats that will rise are written like "20→24".
static func describe(id: String, rank: int, next := false) -> String:
	var texts := {}
	for key: String in node(id).v:
		var now := _number(key, value(id, key, rank))
		var then := _number(key, value(id, key, rank + 1))
		texts[key] = "%s→%s" % [now, then] if next and now != then else now
	return Loc.t(node(id).desc).format(texts)


static func _number(key: String, amount: float) -> String:
	return str(int(amount)) if key == "count" else ("%.1f" % amount).trim_suffix(".0")
