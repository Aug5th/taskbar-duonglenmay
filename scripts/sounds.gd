extends Node
## Battle sound effects: listens to battle_sim.gd events and picks the sound, volume and pitch.
## The files are in audio/sfx/, all normalized to the same loudness;
## loudness in battle comes from the tables below.
##
## Each row in the tables is [file name, volume (dB), pitch (1.0 is as in the file)].

const Data := preload("res://scripts/data.gd")
const Sim := preload("res://scripts/battle_sim.gd")
const State := preload("res://scripts/state.gd")
const Skills := preload("res://scripts/skills.gd")
const Legacy := preload("res://scripts/legacy.gd")
const Relics := preload("res://scripts/relics.gd")

const FOLDER := "res://audio/sfx/%s.wav"
## Number of sounds playing at once. When full, a more important sound takes the place of the least important one.
const VOICES := 14
## A dedicated audio bus with a limiter, so many sounds piling up at once do not distort.
const BUS := "Sfx"
## Impacts are heard throughout a battle so they are the quietest, then skills, boss moves and Ultimates.
enum Rank { HIT, MINOR, SKILL, BOSS }
## The same sound must be at least this many milliseconds apart; any two impact sounds are also HIT_GAP apart.
const GAPS: Array[int] = [90, 220, 160, 160]
const HIT_GAP := 45
const LONG_GAPS := {"heal": 1200, "relic": 900, "heartbeat": 2500, "level_up": 500, "hero_fall": 300}
## Random pitch deviation each time, so repeated attacks do not sound mechanical.
const VARY := 0.07
const HIT_DB := -5.0
const SHOOT_DB := -12.0
const DEATH_DB := -5.0

## Impact and flight sounds of each projectile style; "" means no separate flight sound.
const STYLES := {
	"sword": ["hit_blade", "shoot_blade"], "spell": ["hit_spell", "shoot_spell"], "spirit": ["hit_spirit", "shoot_spell"],
	"hex": ["hit_spirit", "shoot_spell"], "venom": ["hit_venom", "shoot_spit"], "ink": ["hit_water", "shoot_spit"],
	"bubble": ["hit_water", "shoot_spit"], "thorn": ["hit_wood", "shoot_bow"], "arrow": ["hit_wood", "shoot_bow"],
	"leaf": ["hit_wood", "shoot_bow"], "ember": ["hit_fire", "shoot_fire"], "flame": ["hit_fire", "shoot_fire"],
	"plume": ["hit_fire", "shoot_fire"], "magma": ["hit_fire", "shoot_fire"], "geyser": ["hit_fire", ""],
	"spark": ["hit_spark", "shoot_spell"], "smash": ["hit_stone", "shoot_heavy"], "claw": ["hit_claw", "shoot_heavy"],
	"cut": ["hit_slash", ""], "fist": ["hit_fist", ""],
}
## Impact sounds of heroes and spirit beasts.
const WEAPONS := {
	"thuan": "hit_blunt", "kiem": "hit_blade", "phap": "hit_spell", "anh": "hit_slash", "trieu": "hit_spirit", "quyen": "hit_fist",
	"linhtru": "hit_bite", "linhlang": "hit_claw", "linhbuc": "hit_spirit", "cuthu": "hit_claw",
}
## Enemy body types: they determine the bite, cry and death sounds.
const BODIES := {
	"beast": {"kinds": ["soi", "heo", "langvuong", "truvuong", "sonquan", "cuthu", "giap", "giapvuong", "saho", "viemnguu", "viemho", "hoakylan"], "bite": "hit_bite", "cry": "roar_beast", "die": "die_flesh"},
	"bird": {"kinds": ["doi", "docvuong", "ran", "xavuong", "bocap", "bohung", "kenken", "satrung", "hatvuong", "ungvuong", "trungmau", "hoatien", "hoahau", "hoanha", "tatphuong"], "bite": "hit_bite", "cry": "roar_bird", "die": "die_bug"},
	"sea": {"kinds": ["slime", "nhaycon", "nhayvuong", "canoc", "cua", "nhangu", "sua", "muc", "cauhon", "haima", "donvuong", "giaivuong", "suahau", "muclao", "cauvuong", "huyenquy", "xuctu", "huyenxa"], "bite": "hit_water", "cry": "roar_sea", "die": "die_water"},
	"ghost": {"kinds": ["matranh", "thi", "matu", "oan", "thituong", "truonglao", "oannuong", "quyvuong", "xathu", "vuchuc", "tienvuong", "daivu", "kiemto", "thachto", "duocto", "anhto", "thuto", "quyento"], "bite": "hit_claw", "cry": "roar_ghost", "die": "die_ghost"},
	"wood": {"kinds": ["xuongrong", "thulao", "mocdong", "mocve", "conam", "thaokhoi", "mocvuong", "covuong", "kienmoc", "linhqua", "namcon", "trusinh", "truchien", "moctam"], "bite": "hit_wood", "cry": "roar_wood", "die": "die_wood"},
	"stone": {"kinds": ["chienky", "quymon", "hoatich", "nhamnhan", "hoalinh", "phunham", "cotru", "trotan", "luyenkhi", "nhamtam"], "bite": "hit_fire", "cry": "roar_wood", "die": "die_stone"},
	"dragon": {"kinds": ["longvuong", "hoalong"], "bite": "hit_claw", "cry": "roar_dragon", "die": "die_flesh"},
}
## The team's skills and Ultimates, keyed by the move's icon in the skill tree.
const ICONS := {
	"mountain": ["quake", -3.0, 1.0], "taunt": ["shield", -3.0, 0.85], "dome": ["shield", -3.0, 1.0], "slash": ["slash", -3.0, 1.0],
	"rage": ["fury", -4.0, 1.0], "rain": ["blades", -4.0, 1.0], "circle": ["ring_blades", -4.0, 1.0], "river": ["river", -3.0, 1.0],
	"pierce": ["pierce", -3.0, 1.0], "drop": ["heal", -5.0, 1.0], "lotus": ["heal", -5.0, 0.84], "cloud": ["poison", -4.0, 1.0],
	"bolt": ["thunder", -3.0, 1.0], "dagger": ["shadow", -3.0, 1.0], "twin": ["flurry", -3.0, 1.0], "blast": ["blast", -3.0, 1.0],
	"paw": ["summon", -4.0, 1.0], "swarm": ["summon", -4.0, 1.2], "moon": ["moon", -4.0, 1.0],
	"titan": ["quake", -2.0, 0.8], "cleave": ["fury", -1.0, 0.8], "domain": ["ring_blades", 0.0, 0.85], "sever": ["fury", -1.0, 1.1],
	"rebirth": ["rebirth", 0.0, 1.0], "firebird": ["firebird", 0.0, 1.0], "shades": ["shadow", 0.0, 0.8], "blacklotus": ["poison", 0.0, 0.8],
	"beast": ["roar_beast", 0.0, 0.9], "dream": ["moon", 0.0, 0.85],
}
## Moves that borrow another move's icon but work very differently.
## For the body cultivator this includes self-triggering moves; Blood Pact and Ignite Blood are always on, so they are in AMBIENT.
const SPECIAL := {
	"quyen": ["punch", -3.0, 1.0], "quyen_kim": ["shield", -3.0, 0.7], "quyen_liet": ["barrage", -2.0, 1.0],
	"quyen_the": ["fury", 0.0, 0.7], "quyen_hu": ["punch", 1.0, 0.75],
	"phap_vu": ["heal", -5.0, 0.75], "trieu_giang": ["roar_beast", -4.0, 1.05]}
const AMBIENT: Array[String] = ["quyen_an", "quyen_nhien"]
const BOSS_SKILLS := {
	"taisinh": ["heal", -4.0, 0.7], "goibay": ["roar_beast", 0.0, 1.15], "hutmau": ["drain", -1.0, 1.0], "muadoc": ["poison", -1.0, 1.0],
	"diachan": ["quake", 0.0, 1.0], "goithi": ["dark", -1.0, 1.0], "khoalinh": ["dark", -1.0, 1.2], "oankhoc": ["wail", 0.0, 1.0],
	"docham": ["poison", -1.0, 1.25], "lannghien": ["quake", 0.0, 1.1], "vanthu": ["flurry", -1.0, 0.8], "cuongsa": ["wind", 0.0, 1.0],
	"trungtrieu": ["roar_bird", 0.0, 1.2], "khihai": ["wave_crash", -2.0, 1.25], "kiemtoa": ["snap", 0.0, 0.85], "loiphat": ["thunder", 0.0, 1.0],
	"machai": ["dark", 0.0, 0.85], "dungu": ["summon", -2.0, 0.8], "sinhsinh": ["growth", 0.0, 0.85], "mehon": ["poison", -1.0, 0.85],
	"mihoac": ["charm", 0.0, 1.0], "truyhon": ["pierce", -1.0, 1.1], "gieomam": ["growth", 0.0, 1.0], "cuuvi": ["fire", 0.0, 1.15],
	"lietdia": ["quake", 0.0, 0.9], "phanvu": ["firebird", -1.0, 1.1], "daphoa": ["fire", 0.0, 1.0], "phuntrao": ["blast", 0.0, 0.75],
	"saobao": ["wind", 1.0, 0.8], "haikhieu": ["wave_crash", 1.0, 0.85], "ketqua": ["growth", 1.0, 0.75], "longviem": ["roar_dragon", 1.0, 0.95],
	"kiemvuc": ["ring_blades", 0.0, 0.85], "tramthien": ["fury", 0.0, 1.1], "tuongson": ["quake", -1.0, 0.8], "doannhac": ["fury", 0.0, 0.8],
	"hoisinh": ["rebirth", 0.0, 1.0], "hoaphung": ["firebird", 0.0, 1.0], "anhquy": ["shadow", 0.0, 0.8], "doclien": ["poison", 0.0, 0.8],
	"chienthe": ["fury", 0.0, 0.7], "toaihu": ["fury", 0.0, 0.95],
	"hopthe": ["roar_beast", 0.0, 0.9], "mongdiep": ["moon", 0.0, 0.85],
}
## What a main road boss does when its health falls to a mark (Data.BOSS_ACTS).
const BOSS_ACTS := {
	"phanthan": ["die_water", 1.0, 0.7], "huyetnguyet": ["roar_beast", 2.0, 0.75], "huyetken": ["heartbeat", 2.0, 0.8], "lotxac": ["rebirth", 0.0, 0.85],
	"xungtran": ["war_drum", 1.0, 0.85], "matranh": ["wail", 0.0, 0.8], "hienhinh": ["roar_beast", 3.0, 0.65], "cuongno": ["fury", 1.0, 0.8],
	"chienky": ["war_drum", 1.0, 0.75], "tamphu": ["relic", 0.0, 0.8], "oanniem": ["wail", 0.0, 1.15], "quymon": ["dark", 2.0, 0.7],
	"quyanh": ["roar_ghost", 3.0, 0.7], "docbao": ["poison", 1.0, 0.8], "vogiap": ["shatter", 2.0, 0.7], "khaihoa": ["growth", 1.0, 1.1],
	"bonhao": ["roar_bird", 2.0, 0.8], "nuot": ["roar_bird", 2.0, 0.6], "satlong": ["roar_dragon", 1.0, 0.85], "longcot": ["roar_dragon", 2.0, 0.7],
	"lienhoan": ["wave_crash", 1.0, 1.2], "songkiem": ["snap", 2.0, 0.7], "tichloi": ["thunder", 1.0, 0.8], "battrao": ["dark", 1.0, 0.8],
	"tatden": ["dark", 1.0, 1.15], "songthan": ["roar_sea", 2.0, 0.7], "phanthe": ["roar_bird", 2.0, 0.55], "camre": ["growth", 1.0, 0.7],
	"nammoc": ["die_wood", 2.0, 0.7], "khovinh": ["charm", 1.0, 0.8], "liepan": ["pierce", 0.0, 0.7], "songtru": ["war_drum", 1.0, 0.7],
	"doanvi": ["fire", 2.0, 0.8], "toibinh": ["war_drum", 1.0, 1.0], "hoadiem": ["fire", 1.0, 0.65], "phanno": ["roar_beast", 2.0, 0.85],
	"lolo": ["blast", 2.0, 0.6], "longphi": ["roar_dragon", 2.0, 1.1], "nghichlan": ["roar_dragon", 1.0, 0.95], "longhon": ["roar_dragon", 3.0, 0.6],
	"ketqua": ["growth", 1.0, 0.8], "khomoc": ["die_wood", 2.0, 0.55],
}
## Skills of the team's spirit pet, by species.
const MATE_SKILLS := {
	"gau": ["hit_wood", -1.0, 0.75], "meo": ["shadow", -2.0, 1.15], "cao": ["wind", -5.0, 1.35], "ca": ["wave_crash", -8.0, 1.5],
	"moclinh": ["growth", -10.0, 1.3], "rong": ["fire", -1.0, 1.05],
}
## Events that only need one fixed sound.
const EVENTS := {
	# Ultimate finishers.
	"quake": ["quake", 1.0, 0.8, Rank.BOSS], "sever": ["sever", 1.0, 1.0, Rank.BOSS], "cleave": ["slash", 1.0, 0.75, Rank.BOSS],
	"rebirth": ["rebirth", -1.0, 1.0, Rank.BOSS], "reap": ["slash", -1.0, 1.15, Rank.SKILL], "shade": ["hit_slash", -8.0, 1.1, Rank.MINOR],
	"pact": ["heartbeat", -11.0, 1.0, Rank.MINOR],
	"laststand": ["heartbeat", 1.0, 0.8, Rank.BOSS], "standup": ["rebirth", -5.0, 1.2, Rank.SKILL],
	"fuse": ["summon", -1.0, 0.75, Rank.SKILL], "awake": ["shatter", -2.0, 1.0, Rank.SKILL], "dream": ["charm", -8.0, 1.2, Rank.MINOR],
	"invoke": ["relic", -1.0, 0.8, Rank.BOSS],
	# Unique skills and functions.
	"river": ["river", -3.0, 1.0, Rank.SKILL], "bolt": ["thunder", -4.0, 1.05, Rank.SKILL], "burst": ["blast", -6.0, 1.2, Rank.SKILL],
	"shield": ["shield", -8.0, 1.1, Rank.MINOR], "heal": ["heal", -11.0, 1.0, Rank.MINOR], "mend": ["heal", -12.0, 1.2, Rank.MINOR],
	"summon": ["summon", -8.0, 1.1, Rank.MINOR], "relic": ["relic", -9.0, 1.1, Rank.MINOR], "blink": ["shadow", -7.0, 1.2, Rank.MINOR],
	"dodge": ["dodge", -11.0, 1.0, Rank.HIT], "lure": ["snap", -6.0, 1.2, Rank.MINOR], "hook": ["snap", -4.0, 1.0, Rank.SKILL],
	"grip": ["snap", -3.0, 0.8, Rank.SKILL], "burrow": ["hit_stone", -9.0, 0.9, Rank.MINOR], "emerge": ["hit_stone", -7.0, 1.0, Rank.MINOR],
	"unroll": ["hit_stone", -8.0, 1.15, Rank.MINOR], "curl": ["hit_wood", -8.0, 0.7, Rank.MINOR], "camo": ["shadow", -13.0, 1.4, Rank.MINOR],
	"ram": ["quake", -5.0, 1.3, Rank.SKILL], "gallop": ["war_drum", -4.0, 1.3, Rank.SKILL], "drum": ["war_drum", -5.0, 1.0, Rank.SKILL],
	"inhale": ["wind", -1.0, 0.9, Rank.BOSS], "breath": ["fire", 1.0, 0.8, Rank.BOSS], "rekindle": ["fire", -7.0, 1.3, Rank.MINOR],
	"grow": ["growth", -12.0, 1.3, Rank.MINOR], "seed": ["growth", -11.0, 1.2, Rank.MINOR], "regrow": ["growth", -6.0, 1.0, Rank.SKILL],
	"ripen": ["growth", -5.0, 0.85, Rank.SKILL], "fruit": ["hit_wood", -10.0, 1.2, Rank.MINOR], "spores": ["poison", -8.0, 1.1, Rank.MINOR],
	"split": ["hit_venom", -7.0, 0.8, Rank.MINOR], "charm": ["charm", -4.0, 1.0, Rank.SKILL], "bubble": ["hit_water", -8.0, 0.8, Rank.MINOR],
	"merge": ["die_water", -5.0, 1.2, Rank.SKILL], "shell": ["shatter", 0.0, 0.8, Rank.BOSS], "pounce": ["roar_beast", 1.0, 1.0, Rank.BOSS],
	"pant": ["wind", -8.0, 1.4, Rank.MINOR], "kneel": ["hit_blunt", 0.0, 0.7, Rank.SKILL], "stand": ["rebirth", 0.0, 0.8, Rank.BOSS],
	"ward": ["shatter", -7.0, 1.4, Rank.SKILL], "mark": ["wail", -7.0, 1.3, Rank.MINOR], "curse": ["dark", -4.0, 1.1, Rank.SKILL],
	"venomburst": ["blast", -8.0, 1.3, Rank.SKILL], "shards": ["blast", 0.0, 0.9, Rank.BOSS], "petal": ["hit_wood", -8.0, 1.3, Rank.MINOR],
	"soar": ["wind", -2.0, 1.2, Rank.SKILL], "drop": ["quake", -4.0, 1.2, Rank.SKILL], "swoop": ["quake", -1.0, 1.05, Rank.BOSS],
	"swallow": ["hit_bite", 2.0, 0.6, Rank.BOSS], "spit": ["hit_venom", -2.0, 0.7, Rank.SKILL], "crumble": ["die_stone", 0.0, 0.8, Rank.BOSS],
	"unclamp": ["snap", -3.0, 1.4, Rank.SKILL], "discharge": ["thunder", 1.0, 0.85, Rank.BOSS], "coil": ["hit_water", 0.0, 0.7, Rank.SKILL],
	"uncoil": ["die_water", -7.0, 1.2, Rank.MINOR], "surface": ["wave_crash", -3.0, 1.1, Rank.SKILL], "lamp": ["shatter", 0.0, 1.1, Rank.BOSS],
	"chomp": ["hit_bite", 2.0, 0.7, Rank.BOSS], "part": ["hit_venom", 0.0, 0.7, Rank.SKILL], "root": ["hit_wood", 0.0, 0.6, Rank.SKILL],
	"uproot": ["quake", -3.0, 1.2, Rank.BOSS], "season": ["charm", -5.0, 0.9, Rank.SKILL], "hunt": ["pierce", -1.0, 0.9, Rank.SKILL],
	"whip": ["flurry", 0.0, 0.7, Rank.BOSS],
	"tails": ["fire", -2.0, 1.2, Rank.SKILL], "heat": ["hit_stone", 0.0, 1.3, Rank.SKILL], "quench": ["hit_water", 0.0, 0.7, Rank.SKILL],
	"omen": ["blast", 1.0, 0.7, Rank.BOSS], "calm": ["wind", -8.0, 1.2, Rank.MINOR], "fly": ["wind", 0.0, 0.8, Rank.SKILL],
	"pass": ["fire", 0.0, 0.9, Rank.BOSS], "choke": ["hit_fire", 0.0, 0.7, Rank.SKILL], "soulfire": ["fire", 0.0, 1.25, Rank.BOSS],
	"souldive": ["roar_dragon", -2.0, 1.35, Rank.BOSS], "soulhit": ["hit_fire", -3.0, 1.3, Rank.SKILL],
	"ascend": ["rebirth", 2.0, 0.6, Rank.BOSS],
	"deflate": ["die_water", -4.0, 0.8, Rank.SKILL], "frenzy": ["roar_bird", -13.0, 1.4, Rank.MINOR],
	# Boss items.
	"trophy": ["relic", -12.0, 1.4, Rank.MINOR], "peak": ["relic", -5.0, 1.15, Rank.SKILL], "boar": ["quake", -4.0, 1.25, Rank.SKILL], "skyfire": ["blast", -4.0, 0.9, Rank.SKILL],
	"arrow": ["pierce", -6.0, 1.1, Rank.SKILL],
	# Our team.
	"wipe": ["wipe", -2.0, 1.0, Rank.BOSS], "breakthrough": ["realm_up", -2.0, 1.0, Rank.BOSS],
	"learned": ["realm_up", -2.0, 1.0, Rank.BOSS], "inherit": ["rebirth", -1.0, 0.85, Rank.BOSS],
}
## Events whose attached info must be checked to choose a sound; see _on_event.
const CHOSEN: Array[String] = ["hit", "shoot", "skill", "death", "boss_intro", "taunt", "smash", "impact", "blast", "level", "mate", "turn"]
## Deliberately silent: another sound already plays at the same time, or it is not about fighting.
const SILENT: Array[String] = ["stage_start", "clear", "coin", "box_open", "stele", "choice", "chosen", "charge", "ashes", "bite", "fury"]

## {sound name: its takes}. Attack sounds have a few slightly different takes (name_1, name_2...).
static var _files: Dictionary = {}

var sim: Sim
var state: State
## The players: [AudioStreamPlayer, rank of the sound it is playing].
var _voices: Array[Array] = []
var _last: Dictionary = {}
var _last_hit := -1000
## The take just played for each sound, so a different one is chosen next time.
var _last_take: Dictionary = {}


func _ready() -> void:
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		var bus := AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, BUS)
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -3.0
		AudioServer.add_bus_effect(bus, limiter)
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = BUS
		add_child(player)
		_voices.append([player, Rank.HIT])


## Start listening to a battle. The previous one, if any, is no longer listened to.
func listen(new_sim: Sim, new_state: State) -> void:
	hush()
	sim = new_sim
	state = new_state
	sim.event.connect(_on_event)


func hush() -> void:
	if sim != null:
		sim.event.disconnect(_on_event)
		sim = null
	state = null
	for voice in _voices:
		voice[0].stop()


## Play a sound. Returns false if muted, that sound just played, or there is no free voice.
func play(file: String, db := 0.0, pitch := 1.0, rank := Rank.SKILL) -> bool:
	if state == null or state.settings.collapsed or float(state.settings.sfx) <= 0.0:
		return false
	var now := Time.get_ticks_msec()
	if now - int(_last.get(file, -10000)) < int(LONG_GAPS.get(file, GAPS[rank])) or (rank == Rank.HIT and now - _last_hit < HIT_GAP):
		return false
	var voice := _free_voice(rank)
	if voice.is_empty():
		return false
	_last[file] = now
	if rank == Rank.HIT:
		_last_hit = now
	var player: AudioStreamPlayer = voice[0]
	voice[1] = rank
	player.stream = _take(file)
	# Squared like the background music, so 50% actually sounds half as loud.
	player.volume_linear = db_to_linear(db) * float(state.settings.sfx) ** 2
	player.pitch_scale = pitch * randf_range(1.0 - VARY, 1.0 + VARY)
	player.play()
	return true


## An idle player, otherwise the one playing the least important and nearly finished sound. Empty if every sound is
## more important.
func _free_voice(rank: Rank) -> Array:
	var best := []
	for voice in _voices:
		if not voice[0].playing:
			return voice
		if voice[1] <= rank and (best.is_empty() or voice[1] < best[1] or (voice[1] == best[1] and voice[0].get_playback_position() > best[0].get_playback_position())):
			best = voice
	return best


## Pick a random take, never the one just played.
func _take(file: String) -> AudioStream:
	var all := takes(file)
	var pick := randi() % all.size()
	if all.size() > 1 and pick == int(_last_take.get(file, -1)):
		pick = (pick + 1 + randi() % (all.size() - 1)) % all.size()
	_last_take[file] = pick
	return all[pick]


## All takes of a sound; empty if there is no file.
static func takes(file: String) -> Array:
	if not _files.has(file):
		var all := []
		if ResourceLoader.exists(FOLDER % file):
			all.append(load(FOLDER % file))
		while ResourceLoader.exists(FOLDER % ("%s_%d" % [file, all.size() + 1])):
			all.append(load(FOLDER % ("%s_%d" % [file, all.size() + 1])))
		_files[file] = all
	return _files[file]


static func body(kind: String) -> Dictionary:
	for name: String in BODIES:
		if kind in BODIES[name].kinds:
			return BODIES[name]
	return {}


## The sound of this unit's attack hitting its target.
static func hit_of(unit: Sim.Unit) -> String:
	if WEAPONS.has(unit.kind):
		return WEAPONS[unit.kind]
	var style := str(unit.info.get("bolt", unit.info.get("shot", {"ran": "venom", "matu": "hex"}.get(unit.kind, ""))))
	return STYLES[style][0] if STYLES.has(style) else str(body(unit.kind).get("bite", "hit_bite"))


## A team or boss skill: [file name, volume, pitch].
static func skill_of(id: String, kind: String, hero: bool) -> Array:
	if not hero:
		return BOSS_SKILLS.get(id, [])
	if SPECIAL.has(id):
		return SPECIAL[id]
	var info := Legacy.info(id)
	if info.is_empty():
		info = Skills.node(id)
	return ICONS.get(info.get("icon", ""), [])


## The bigger the boss, the deeper the sound.
static func _depth(unit: Sim.Unit) -> float:
	return 0.82 if unit.is_giant() else 1.0


func _cry(unit: Sim.Unit, db: float, pitch := 1.0) -> void:
	play(str(body(unit.kind).get("cry", "roar_beast")), db, pitch * _depth(unit), Rank.BOSS)


func _on_event(kind: String, info: Dictionary) -> void:
	if EVENTS.has(kind):
		var line: Array = EVENTS[kind]
		play(line[0], line[1], line[2], line[3])
		return
	var unit: Sim.Unit = info.get("unit")
	match kind:
		"hit":
			# Poison, burn and thorn reflect tick constantly, so they make no sound.
			if info.tag == "":
				play(hit_of(info.source), HIT_DB, _depth(info.source), Rank.HIT)
				if info.crit:
					play("crit", HIT_DB - 1.0, 1.0, Rank.MINOR)
		"shoot":
			var launch: String = STYLES[info.style][1] if STYLES.has(info.style) else ""
			if launch != "":
				play(launch, SHOOT_DB, _depth(unit), Rank.HIT)
		"turn":
			var line: Array = BOSS_ACTS[info.id]
			play(line[0], line[1], line[2], Rank.BOSS)
		"skill":
			var line := skill_of(info.id, unit.kind, unit.is_hero())
			if line.is_empty():
				return
			var ultimate := unit.is_hero() and not Legacy.info(info.id).is_empty()
			play(line[0], line[1], line[2], Rank.BOSS if unit.is_boss() or ultimate else Rank.SKILL)
			if ultimate:
				play("ult", -2.0, 1.0, Rank.BOSS)
			elif unit.is_boss():
				_cry(unit, -7.0, 1.1)
		"mate":
			var line: Array = MATE_SKILLS[info.id]
			play(line[0], line[1], line[2], Rank.MINOR if info.id == "moclinh" else Rank.SKILL)
		"boss_intro":
			_cry(unit, 1.0)
		"taunt":
			_cry(unit, -6.0, 1.2)
		"smash":
			play("quake" if info.big else "hit_stone", -3.0 if info.big else -7.0, 1.0, Rank.SKILL if info.big else Rank.MINOR)
		"impact":
			play("quake" if info.big else "punch", 1.0 if info.big else -3.0, 1.0, Rank.BOSS if info.big else Rank.SKILL)
			if info.big:
				play("shatter", -4.0, 0.8, Rank.BOSS)
		"blast":
			play("blast", 0.0 if info.big else -5.0, 0.85 if info.big else 1.1, Rank.SKILL)
		"death":
			if unit.is_hero():
				play("hero_fall", -3.0, 1.0, Rank.BOSS)
			elif unit.is_boss():
				play("boss_fall", 1.0, _depth(unit), Rank.BOSS)
				_cry(unit, -1.0, 0.75)
			else:
				play(str(body(unit.kind).get("die", "die_ghost")), DEATH_DB, 1.0, Rank.MINOR)
		"level":
			var grand := state != null and (state.at_cap(unit.hero) or Data.is_milestone(int(state.heroes[unit.hero].level)))
			play("realm_up" if grand else "level_up", -3.0 if grand else -9.0, 1.0, Rank.BOSS if grand else Rank.MINOR)
