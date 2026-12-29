extends RefCounted
## The game's original pixel art, written directly as characters. Each character is one pixel,
## "." is transparent; a dark outline around the sprite is added automatically.

const ItemArt := preload("res://scripts/item_art.gd")
const Data := preload("res://scripts/data.gd")
const Skills := preload("res://scripts/skills.gd")
const SkillArt := preload("res://scripts/skill_art.gd")
const GoodsArt := preload("res://scripts/goods_art.gd")
const VolcanoArt := preload("res://scripts/volcano_art.gd")
const BossArt := preload("res://scripts/boss_art.gd")
const FistArt := preload("res://scripts/fist_art.gd")
const CompanionArt := preload("res://scripts/companion_art.gd")
const OUTLINE := Color("1a1f2b")

const ART: Dictionary = {
	# --- Cultivators ---
	"thuan": {
		"pal": {"k": "3b3347", "s": "f0c9a0", "e": "2a2230", "a": "4a5f8a", "A": "6f8dc2", "y": "e8b84a", "g": "2f7a63", "G": "58b38c", "S": "9fb3c4", "W": "eef6fa", "b": "3a3040"},
		"body": [
			".S......kk..........",
			".SW....kkkk.........",
			".SWW..kkkkkk........",
			"..SWW.kkssss........",
			"..SWW.ksessess......",
			"...SWWssssss.ggg....",
			"...SWW.ssss.gGGGg...",
			"....yyyaAAAgGGGGGg..",
			"....yssAAyAgGyyyGg..",
			"....saaAAyAgyGGGyg..",
			".....aaAAyAgyGyGyg..",
			".....ayyyyygyGGGyg..",
			".....aaAAAAgGyyyGg..",
			".....aaAAAAgGGGGGg..",
			".....aaa.AAAgGGGg...",
			".....aa...AA.ggg....",
		],
		"legs": [["......bb..bb........", "......bbb.bbb......."], [".......bbbb.........", ".......bbbbb........"]],
	},
	"kiem": {
		"pal": {"k": "2b2f4a", "K": "474e78", "s": "f7d9b8", "e": "252040", "r": "d8606a", "w": "eaf4f7", "W": "a9cbd8", "c": "3f86b0", "b": "2c5d84", "n": "3a3a52"},
		"body": [
			"......kkkk......",
			".....kkKKkk.....",
			"..rr.kkkkks.....",
			".kkrrkkksss.....",
			".kKk.kksess.....",
			"kKk...kssss.....",
			"kk....sssr......",
			"k....wwcww..ss..",
			"....wwWcwwwwss..",
			"....wwWcwwww....",
			"....wwbbbb......",
			"....wWWcWw......",
			"...wwWWcWww.....",
			"...wWWWcWWw.....",
			"..wwWWWcWWww....",
		],
		"legs": [[".....nn..nn.....", ".....nnn.nnn...."], ["......nnnn......", "......nnnnn....."]],
	},
	"phap": {
		"pal": {"k": "5a3346", "s": "fbdcc0", "e": "2f2036", "r": "f09aa0", "P": "f6c1cf", "p": "d9869f", "g": "4f9c7a", "G": "8fd6ae", "y": "e8b84a", "t": "8a5f3c", "o": "3fae9c", "O": "b6fff0", "w": "f4fbff", "W": "c2dbe8"},
		"frames": [
			[
				"....kk..kk.......",
				"...kkkkkkkk...oo.",
				"....kkkkkk...oOOo",
				"....kkssss...oOOo",
				"....ksesse....oo.",
				"....krssrs....t..",
				".....ssss.....t..",
				"....pPyPp.....t..",
				"...pPPyPPppps.t..",
				"...pPpyPpp.sst...",
				"....yyyyyy....t..",
				"....gGGgGG....t..",
				"...gGGGgGGg...t..",
				"..gGGGGgGGGg.....",
				"..wwwwwgwwwwww...",
				".wwWwwwwwWwwwww..",
				"..WWWWWWWWWWWW...",
			],
			[
				"....kk..kk.......",
				"...kkkkkkkk...oo.",
				"....kkkkkk...oOOo",
				"....kkssss...oOOo",
				"....ksesse....oo.",
				"....krssrs....t..",
				".....ssss.....t..",
				"....pPyPp.....t..",
				"...pPPyPPppps.t..",
				"...pPpyPpp.sst...",
				"....yyyyyy....t..",
				"....gGGgGG....t..",
				"...gGGGgGGg...t..",
				"...gGGGgGGGg.....",
				"...wwwwwwwwwww...",
				"..wwwwWwwwwWwww..",
				"...WWWWWWWWWWWW..",
			],
		],
	},
	"anh": {
		"pal": {"k": "2f3558", "K": "565f94", "s": "f0cfae", "e": "ff4a5e", "m": "20243c", "r": "b8303f", "R": "f0606a", "a": "2a2f50", "A": "4a5287", "y": "e0a93e", "D": "eaf4fa", "d": "9fb3c4", "h": "7a4a34", "n": "262b45"},
		"body": [
			".......kkkk.........",
			".....kkKKKKk........",
			"....kKKKKKKKk.......",
			"....kKKkssssk.......",
			"....kKksesses.......",
			"....kKkmmmmmm.......",
			".rr..kkmmmmm........",
			"rRRrrrrrRRrr........",
			".rRRRrrrrrr.........",
			"..rr.aaAAAaa........",
			".rR.aaAAAAAaass.....",
			".r..sa.aAAAa.shDDDd.",
			"....s..yyyyy...dd...",
			"..dhh..aAAAa........",
			".dDD...aAaAAa.......",
			"dDd...aaa.aAa.......",
		],
		"legs": [["......nn...nn.......", "......nnn..nnn......"], [".......nn.nn........", ".......nnnnnn......."]],
	},
	"trieu": {
		"pal": {"t": "2f9a86", "T": "7fe6c8", "h": "6b4030", "H": "8f5a40", "s": "f8d8b8", "e": "2a2030", "r": "f0988a", "f": "bfe8a0", "F": "5fa860", "w": "fff2d8", "W": "e0c8a0", "o": "c8662c", "O": "f09a48", "y": "5f3a7a", "n": "5a3a30"},
		"body": [
			".tT....tT..........",
			"..tT..tT...........",
			"...tThhhhh.........",
			"....hHHHhhh........",
			"...hHHhhsss........",
			"...hHhsesse........",
			"...hHhrsssr........",
			"...hHh.sfFfFfFf....",
			"..hhwwwwwws........",
			"..h.oOOyOOos.......",
			"....oOOyOOo........",
			"...WoOOyOOoW.......",
			"....yyyyyyy........",
			"....oOOOoOOo.......",
			"...oOOOOoOOOo......",
			"...wWwWwWwWwW......",
		],
		"legs": [["....nn...nn........", "....nnn..nnn......."], [".....nn.nn.........", ".....nnnnnn........"]],
	},
	# --- Qing Luan's spirit beasts, same shapes as the wild beasts but in spirit energy colors ---
	"linhlang": {"base": "soi", "pal": {"f": "2f9a94", "F": "8ff0dc", "e": "fff3a8", "n": "1f5a60", "w": "ffffff", "t": "ffb0a0"}},
	"linhtru": {"base": "heo", "pal": {"h": "2a6a78", "H": "3f9aa0", "b": "6fd0c0", "B": "4fb0a8", "e": "fff3a8", "p": "f0b8a0", "P": "ffd8c0", "w": "ffffff"}},
	"linhbuc": {"base": "doi", "pal": {"v": "2f7a8a", "V": "7fe0e0", "B": "4fb0b8", "e": "fff3a8", "w": "ffffff"}},
	# --- Wild beasts, daytime chapters ---
	"slime": {
		"pal": {"j": "2f8a7a", "J": "5fd0b0", "h": "d8fff0", "e": "1d2b33", "k": "1f5a52"},
		"frames": [[
			"......jjjj......",
			"....jjJJJJjj....",
			"...jJhhJJJJJj...",
			"..jJhhJJJJJJJj..",
			"..jJJJJJJJJJJj..",
			".jJJeJJJeJJJJJj.",
			".jJJeJJJeJJJJJj.",
			".jJJJJkkJJJJJJj.",
			"jJJJJJJJJJJJJJJj",
			"jJJJJJJJJJJJJJJj",
			".jjjjjjjjjjjjjj.",
		]],
	},
	"soi": {
		"pal": {"f": "5d6275", "F": "8f97ad", "e": "ffd75e", "n": "20222e", "w": "f4f6fa", "t": "a8495a"},
		"body": [
			"....f..f..................",
			"....ff.ff.................",
			"...fFFfFFff...............",
			"..fFFFFFFFfff.............",
			".fFeFFFFFFFFFffffff....ff.",
			"nFFFFFFFFFFFFFFFFFFfffFFf.",
			"fFFFFFFFFFFFFFFFFFFFFFFf..",
			".wtwtfFFFFFFFFFFFFFFFf....",
			"..ttffFFFFFFFFFFFFFFf.....",
			"......fFFFFFFFFFFFFFf.....",
			"......fFFFffffffFFFFf.....",
		],
		"legs": [["......fFf.fFf..fFf.fFf....", "......ff..ff...ff..ff....."], [".......fFfFf....fFfFf.....", ".......ff.ff....ff.ff....."]],
	},
	"doi": {
		"pal": {"v": "4a3560", "V": "7d5aa0", "B": "5f4478", "e": "ff8f6b", "w": "f4f6fa"},
		"frames": [
			[
				"vv............vv..",
				"vVv..v..v....vVv..",
				".vVv.vvvv...vVv...",
				".vVVvvBBvv.vVVv...",
				"..vVVBBBBBvVVv....",
				"...vveBBeBvvv.....",
				".....BBBBB........",
				"......wBw.........",
				"......BBB.........",
				".......B..........",
			],
			[
				".....v..v.........",
				".....vvvv.........",
				"....vvBBvv........",
				"..vvVBBBBBVvv.....",
				".vVVVeBBeBVVVv....",
				"vVVv.BBBBB.vVVv...",
				"vVv...wBw...vVv...",
				"vv....BBB....vv...",
				".......B..........",
			],
		],
	},
	"ran": {
		"pal": {"g": "3f6b2f", "G": "86b84a", "y": "f0e2a0", "e": "e0453a", "r": "e0453a"},
		"frames": [[
			"...ggg..........",
			"..gGGGg.........",
			".gGeGGGg........",
			"rGGGGGGg........",
			".ggGGyGg........",
			"...gGyGg........",
			"...gGyGg........",
			"..gGyyGg..ggg...",
			"..gGyGg.ggGGGgg.",
			".gGGyGggGGgGGGGg",
			".gGyyGGGGGGgggGg",
			".gGGyyyyGGGGGGGg",
			"..gggggggggggggg",
		]],
	},
	"heo": {
		"pal": {"h": "3a2a2a", "H": "5c4238", "b": "8a6248", "B": "6b4836", "e": "ffe27a", "p": "c98a7a", "P": "e8b0a0", "w": "f7f0dc"},
		"body": [
			"........hhhhhh......",
			".....hhhHbbbbHhh....",
			"....bbhbbbbbbbbbb...",
			"..bbbbbbbbbbbbbbbb..",
			".bbebbbbbbBbbbbbbbb.",
			"pPbbbbbbbbbBbbbbbbbb",
			"PPbbbbbbbbbBbbbbbbBb",
			"pPwbbbbbbBBbbbbbbBb.",
			".wwbbBBBBbbbbbbBBb..",
			"..w..bbbbbbbbbbbb...",
		],
		"legs": [["....bb.bb...bb.bb...", "....B..B....B..B...."], [".....bbb.....bbb....", ".....B.B.....B.B...."]],
	},
	# --- Daytime chapter great boss: giant white tiger ---
	"sonquan": {
		"pal": {"w": "eef2f6", "W": "b4c0d0", "k": "2a2c40", "g": "ffc83c", "e": "ffb020", "E": "fff6b0", "p": "e88a90", "r": "8a1f2c", "t": "ffffff", "c": "d8703a", "C": "ffb35a"},
		"body": [
			"..kk........kk....................",
			".kwwk......kwwk..............kwwk.",
			".kwpwkkkkkkwpwk.............kwwkk.",
			"..kwwwkggkwwwk..............kwk...",
			"..wwwggggggwwwk.............kww...",
			".kkwwwwggwwwwkkkk..kk..kk...kkw...",
			".wwwkwwwwwwkwwwkwkkwwkkwwkkkkww...",
			"kkwEekwwwwkeEwkkwwkwwwkwwwkwwwk...",
			".wwwwwwwwwwwwwwwwwkwwwkwwwkwwwwk..",
			"kkwwwwppppwwwwkkwwwkwwwkwwwkwwwk..",
			".wwwwwwppwwwwwwwwwwkwwwkwwwkwwwwk.",
			"..wwkrrrrrrkwwwCwwwwwwwwwwwwwwkkw.",
			"..WwrtrrrrtrwwcCCwwwwwwwwwwwwwwww.",
			"...WwrrrrrrwwcCCwwkwwwkwwwwwkkwww.",
			"....WwtrrtwWcCCwwwkwwwkwwWwwwwwkw.",
			".....WWwwWWcCgCwwwwWWWWWWWWwwwwww.",
			"......cCCCCCgggwwwWWWWWWWWWWwwkkw.",
			".......ccccc.gwwwW.........Wwwwww.",
		],
		"legs": [
			["..........wwkw.wwkk......wwkk.wwww", "..........wkkw.wwww......wwww.wkkw", ".........wwwww.wwwww....wwwww.wwww", ".........ktkt..ktkt.....ktkt.ktkt."],
			["...........wwkwwkk........wwkwwww.", "..........wkkwwwww.......wwwwkkww.", ".........wwwwwwwww......wwwwwwwww.", ".........ktktktkt.......ktktktkt.."],
		],
	},
	# --- Evil beings, night chapters ---
	"kiemto": {
		# Founding master of the sword path: white hair in a high bun with a gold pin, long beard, white robe with indigo trim.
		"pal": {"k": "8f9cb8", "K": "d4dcec", "s": "f0dcc8", "e": "232a44", "h": "f6f9ff", "y": "e8b84a", "w": "f4f6fb", "W": "a9b8d4", "c": "5a6ac0", "b": "33407e", "n": "3a3f5a"},
		"body": [
			"......yKKy......",
			".......kk.......",
			".....kkKKkk.....",
			"....kKKKKkk.....",
			"....kkKksss.....",
			"....kKkesse.....",
			"....kk.ssss.....",
			"....k..hhhs.....",
			"....k.wwhhh.ss..",
			"....wwWhhhwwss..",
			"....wwWchhwww...",
			"....wwbbhbb.....",
			"....wWWcWw......",
			"...wwWWcWww.....",
			"...wWWWcWWw.....",
			"..wwWWWcWWww....",
		],
		"legs": [[".....nn..nn.....", ".....nnn.nnn...."], ["......nnnn......", "......nnnnn....."]],
	},
	# The other four founding masters: same shapes as their students, with white hair and ancient attire.
	"thachto": {"base": "thuan", "pal": {"k": "c8ccd6", "s": "d8b08a", "e": "2a2230", "a": "5a4a3a", "A": "8a7458", "y": "ffd75e", "g": "6a5a4a", "G": "a8947a", "S": "b0a088", "W": "fff2d0", "b": "3f342c"}},
	"duocto": {"base": "phap", "pal": {"k": "d8dce8", "s": "f4dcc4", "e": "2f3a36", "r": "e0b0a0", "P": "e8f4e0", "p": "a8c8a0", "g": "3a6a4a", "G": "7ab07a", "y": "e8b84a", "t": "6a4a30", "o": "c86a3a", "O": "ffd08a", "w": "f0fff4", "W": "b8dcc8"}},
	"anhto": {"base": "anh", "pal": {"k": "1c1a26", "K": "3a3448", "s": "e8e4ec", "e": "c060ff", "m": "f4f0f8", "r": "5a2a8a", "R": "9a5ad8", "a": "16141e", "A": "322c42", "y": "b090e0", "D": "f0e0ff", "d": "a890c8", "h": "3a2a4a", "n": "14121a"}},
	"thuto": {"base": "trieu", "pal": {"t": "c8a050", "T": "ffe6a0", "h": "b8b0b0", "H": "e8e4e4", "s": "e8c4a0", "e": "2a2030", "r": "d88a70", "f": "ffe0a0", "F": "c88a40", "w": "e8dcc8", "W": "b8a488", "o": "4a6a4a", "O": "7a9a6a", "y": "8a3a2a", "n": "4a3828"}},
	# Colossal beast formed by the whole pack of spirit beasts merging.
	"cuthu": {"base": "sonquan", "pal": {"w": "6fe0cc", "W": "3fa8a0", "k": "14444c", "g": "fff3a8", "e": "ffe070", "E": "ffffff", "p": "ffc0a0", "r": "1a6a70", "t": "ffffff", "c": "2f9a94", "C": "b8fff0"}},
	# --- Night chapter great boss: cloaked demon king ---
	"quyvuong": {
		"pal": {"h": "e8d8b0", "H": "a8946a", "s": "7a3ab0", "S": "a45ad8", "d": "3c1a5c", "e": "ff3c2a", "E": "ffe27a", "t": "ffffff", "a": "23202e", "A": "4a4660", "g": "e8a83c", "G": "ffe08a", "c": "6a1020", "C": "b0202f", "v": "2fd0a0", "V": "c0ffe8", "k": "14101c"},
		"body": [
			"....h.................h.......",
			"...hh.................hh......",
			"...hHh...............hHh......",
			"...hHHh..kkkkkkkkk..hHHh......",
			"....hHHhkkgGgGgGgkkhHHh.......",
			".....hHHsssssssssssHHh........",
			".......ssSSSSSSSSSss..........",
			".......sEeeSSSSSeeEs..........",
			".......sSEeSSSSSeESs..........",
			"...v...ssSSSdddSSSss..........",
			"..vVv...stSkkkkkStsccc........",
			".vVVVv..sskttkttksscCCcc......",
			".vVVVv.gGssskkksssGgCCCCc.....",
			"..vVv.gGGgAAsssAAgGGgCCCCc....",
			"...S..AgggAAAgAAAgggACCCCCc...",
			"..SSs.AAAAAAgGgAAAAAAcCCCCc...",
			"..sSSssAA.AAAgAAA.AAsscCCCCc..",
			"...sSSss..aAAgAAa..ssScCCCCc..",
			"....sss...aAAgAAa...sSScCCCCc.",
			"..........gGGVGGg...SSscCCCCc.",
			".........aaAAgAAaa..ssccCCCCc.",
			".........aAAAgAAAa...ccCCCCCcc",
			"........aaAAA.AAAaa..cCCCCCCCc",
		],
		"legs": [
			["........aAAa...aAAa.ccCCCCCCCc", ".......aAAAa...aAAAacccCcCCcCc", "......gGgGga..gGgGga...c.cc.c."],
			["........aAAa...aAAa..cCCCCCCcc", "........aAAAa.aAAAa.ccCCcCCcC.", ".......gGgGga.gGgGga..c.cc.c.."],
		],
	},
	"thi": {
		"pal": {"h": "4a3f3a", "c": "7fa08a", "e": "ffb04a", "y": "f0dc8a", "r": "4a2632", "R": "7d3b46", "b": "2e2a36"},
		"body": [
			".....hhhhhh.....",
			"....hhhhhhhh....",
			"...hhhhhhhhhh...",
			"....cyyccccc....",
			"....eyyecccc....",
			"....cyyccccc....",
			".....yycccc.....",
			"....rrRRRRrr....",
			"cccccRRyRRRr....",
			"cccccRRyRRRr....",
			"....rrRyRRRr....",
			"....rRRyRRRr....",
			"....rRRyRRRr....",
			"....rrrrrrrr....",
		],
		"legs": [[".....bb..bb.....", "....bbb.bbb....."], ["......bbbb......", ".....bbbbb......"]],
	},
	"matu": {
		"pal": {"d": "2c1f3a", "D": "57407a", "k": "15101f", "e": "ff6a5a", "r": "c8323c", "s": "c9b8a8", "v": "7a2fae", "V": "e29aff"},
		"frames": [[
			"......dddd......",
			"....ddDDDDd.....",
			"...dDDDDDDDd....",
			"...dkkkkDDDd....",
			"...dkekekDDd....",
			"...dkkkkkDDd....",
			"....dkkkDDd.....",
			"....dDDDDDDd....",
			".vv.dDrDDDDd....",
			"vVVvsDrDDDDDd...",
			"vVVvddrDDDDDd...",
			".vv..drDDDDDd...",
			".....drDDDDDDd..",
			"....ddrDDDDDDd..",
			"....dDDDDDDDDDd.",
			"....dddddddddd..",
		]],
	},
	"oan": {
		"pal": {"w": "7fb0c8", "W": "d4f0f7", "k": "24324a"},
		"frames": [
			[
				"....wwwwww......",
				"...wWWWWWWw.....",
				"..wWWWWWWWWw....",
				"..wWkkWWkkWw....",
				"..wWkkWWkkWWw...",
				"..wWWWWWWWWWw...",
				"..wWWWkkWWWWWw..",
				"...wWWkkWWWWWWw.",
				"....wWWWWWWWWWw.",
				"....wWWWWWWWWWWw",
				".....wWWwWWwWWww",
				"......ww.ww..ww.",
			],
			[
				"....wwwwww......",
				"...wWWWWWWw.....",
				"..wWWWWWWWWw....",
				"..wWkkWWkkWw....",
				"..wWkkWWkkWWw...",
				"..wWWWWWWWWWw...",
				"..wWWWkkWWWWWw..",
				"...wWWkkWWWWWWw.",
				"....wWWWWWWWWWw.",
				"....wWWWWWWWWWw.",
				"....wWWwWWwWWWww",
				".....ww.ww.wwww.",
			],
		],
	},
	# --- Sand beasts, desert chapters. ---
	"bocap": {
		"pal": {"a": "6b2f1e", "A": "c8703a", "h": "f2b266", "r": "a8242f", "R": "ff6a4a", "e": "fff3a8", "l": "4a2014"},
		"body": [
			"...............aaaa.......",
			".............aaAAhAa......",
			"...........aaAAaaAAAa.....",
			"..........aAAa...aAhAa....",
			".........rRAa.....aAAa....",
			"........rRRr......aAhAa...",
			"........rRr........aAAa...",
			"........rr.........aAhAa..",
			"aAAa......aaaaaaaa.aAAa...",
			"..aAAa..aaAhAAhAAhaaAAa...",
			"aAAAaa.aAeAhAAhAAhAAAa....",
			".aaa.aaAAAAhAAhAAhAAa.....",
			"aAAa.aAAAAAAAAAAAAAa......",
			"..aAAa.aaaaaaaaaaaa.......",
		],
		"legs": [["aAAAa...l.l..l.l..l.......", ".aaa...l..l..l..l..l......"], ["aAAAa..l.l.l..l.l.l.......", ".aaa...l.l.l..l.l.l......."]],
	},
	"giap": {
		"pal": {"s": "4a5468", "S": "8f9db5", "h": "dce8f4", "f": "7a4c30", "F": "b88458", "e": "1a1418", "p": "e8a090", "P": "e8a090", "n": "5a3424", "t": "7a4c30", "c": "2e2018"},
		"body": [
			"..........................",
			".........sssssssss........",
			".......ssSSSsSSsSSSss.....",
			"......sSShSsShsShSSSSs....",
			".....sSSSSSsSSsSSSSSSSs...",
			".nn..sSSSSSsSSsSSSSSSSs...",
			"nPnffsSSSSSsSSsSSSSSSSSs..",
			".nFFFfSSSSSsSSsSSSSSSSSs..",
			"FFeFFfSSSSSsSSsSSSSSSSSstt",
			"pFFFFFfsSSSsSSsSSSSSSsstt.",
			"..ffFFFFfsssssssssssfft...",
			".....fFFFFFFFFFFFFFFf.....",
		],
		"legs": [[".....ff.ff.....ff.ff......", ".....cc.cc.....cc.cc......"], ["......fff.......fff.......", "......c.c.......c.c......."]],
	},
	"xuongrong": {
		"pal": {"g": "2f6a3a", "G": "6fb85a", "w": "f4f8d8", "e": "1a2418", "k": "1a2418", "p": "d8507a", "P": "ff9ab8", "y": "ffe27a"},
		"frames": [
			[
				"......pPp.......",
				".....pPyPp......",
				"......gGg.......",
				".....gGGGg......",
				"....gGGwGGg.....",
				"....gGGGGGg..gg.",
				".gg.gGeGeGg.gGGg",
				"gGGggGeGeGg.gGwg",
				"gGwggGGGGGg.gGGg",
				"gGGggGGkkGggGGGg",
				"gGGGGGGGGGGGGGg.",
				".gGGGGGwGGGGgg..",
				"..gggGGGGGg.....",
				"....gGGwGGg.....",
				"....gGGGGGg.....",
				"....gGwGGGg.....",
				"....gGGGGGg.....",
				"...ggGGGGGgg....",
			],
			[
				"................",
				"......pPp.......",
				".....pPyPp......",
				"......gGg.......",
				".....gGGGGg.....",
				"....gGGwGGg.....",
				"....gGGGGGg.....",
				".gg.gGeGeGg..gg.",
				"gGGggGeGeGg.gGGg",
				"gGwggGGGGGg.gGwg",
				"gGGggGGkkGggGGGg",
				"gGGGGGGGGGGGGGGg",
				".gGGGGGwGGGGGgg.",
				"..gggGGGGGgg....",
				"....gGGwGGg.....",
				"....gGwGGGg.....",
				"...gGGGGGGGg....",
				"..gggGGGGGggg...",
			],
		],
	},
	"kenken": {
		"pal": {"b": "33262a", "B": "6b4c40", "w": "f0ead8", "p": "b85a68", "P": "e89aa0", "e": "1a1418", "y": "e8b84a", "t": "8a7a5a"},
		"frames": [
			[
				"..............b.b.b.b.....",
				".............bBbBbBbBb....",
				"............bBBBBBBBBb....",
				"...........bBBBBBBBBb.....",
				"...........bBBBBBBBb......",
				"...pp.....bBBBBBBBb.......",
				".pPPPp.ww.bBBBBBBb........",
				"yPePPpwwwbBBBBBBBBbbbb....",
				"yy.pPwwwwBBBBBBBBBBBBBbbbb",
				"y...pwwwbBBBBBBBBBBBbbbb..",
				".....ww.bbBBBBBBBbbb......",
				"..........bbtbbtbb........",
				"............t..t..........",
				"..........................",
			],
			[
				"..........................",
				"..........................",
				"..........................",
				"..........................",
				"..........................",
				"...pp....bbbbbbbbbb.......",
				".pPPPp.wwbBBBBBBBBBbbb....",
				"yPePPpwwwwBBBBBBBBBBBBbbbb",
				"yy.pPwwwwBBBBBBBBBBBBBbbb.",
				"y...pwwwbBBBBBBBBBBbbb....",
				".....ww.bBBBBBBBBb........",
				".........bBBBBBBBb.tt.....",
				"..........bBbBbBbBb.......",
				"...........b.b.b.b........",
			],
		],
	},
	"satrung": {
		"pal": {"o": "8a4a22", "O": "d8944a", "h": "f8d890", "t": "fff4e0", "k": "38121a", "s": "b0843e", "S": "e8c878"},
		"frames": [
			[
				"....oooooo......",
				"..ootOOOOOoo....",
				".otkktOOOOOOo...",
				"otkkkktOOhOOOo..",
				"okkkkkkOOhOOOo..",
				"otkkkktOOOOOOo..",
				".otkktOOOOOOOo..",
				"..ootOOOOOOOOo..",
				"....ooooOOOOOo..",
				".....oOOooooOo..",
				".....oOOhOOOOo..",
				".....oooOOOooo..",
				".....oOOhOOOOo..",
				".....oooOOOooo..",
				"....soOOOOOOos..",
				"..ssSSooooooSSs.",
				".sSSSSSSSSSSSSSs",
				"ssssssssssssssss",
			],
			[
				"................",
				".....oooooo.....",
				"...ootOOOOOoo...",
				"..otkktOOOOOOo..",
				".otkkkktOOhOOOo.",
				".okkkkkkOOhOOOo.",
				".otkkkktOOOOOOo.",
				"..otkktOOOOOOo..",
				"...ootOOOOOOOo..",
				".....oooOOOOOo..",
				".....oOOooooOo..",
				".....oOOhOOOOo..",
				".....oooOOOooo..",
				".....oOOhOOOOo..",
				"....sooOOOOoos..",
				"..ssSSooooooSSs.",
				".sSSSSSSSSSSSSSs",
				"ssssssssssssssss",
			],
		],
	},
	"satrung_lan": {
		"pal": {"o": "8a4a22", "O": "d8944a", "s": "b0843e", "S": "e8c878"},
		"frames": [[
			".......oo.......",
			"......oOOo......",
			"....ssSooSss....",
			"..ssSSSSSSSSss..",
			".sSSSSSSSSSSSSs.",
			"ssssssssssssssss",
		]],
	},
	"saho": {
		"pal": {"o": "a8642a", "O": "f0b060", "p": "f8c8b0", "w": "fff4e0", "e": "1a1418", "n": "1a1418", "k": "5a3418", "v": "2f9aa8", "V": "b6fff0"},
		"body": [
			".oo...oo..........V.",
			"oOpo.oOpo........vVv",
			"oOpo.oOpo.......vVVv",
			".oOOoOOo........vVv.",
			".oOOOOOo.......oOOo.",
			"oOeOOeOo......oOOOo.",
			"oOOOOOOoo.....oOOo..",
			".wnwOOOOOooooooOo...",
			"..wwwOOOOOOOOOOo....",
			"...oOOOOOOOOOOOo....",
			"...oOOwwwwwwOOo.....",
		],
		"legs": [["...oo.oo...oo.oo....", "...k..k....k..k....."], ["....ooo.....ooo.....", "....k.k.....k.k....."]],
	},
	"bohung": {
		"pal": {"g": "1f5a4a", "G": "4fc08a", "h": "d8ffe0", "k": "1c2028", "e": "ffe27a", "l": "1c2028"},
		"body": [
			"...gggggg...",
			".kgGGhGGGg..",
			"kkGGGhGGGGg.",
			"kegGGhGGGGg.",
			".kgGGhGGGg..",
			"...gggggg...",
		],
		"legs": [["..l..l..l...", ".l..l....l.."], ["...l.l.l....", "...l.l.l...."]],
	},
	"longvuong": {
		"pal": {"d": "8a5a1e", "D": "e0a83c", "L": "ffd878", "b": "f8e8b0", "c": "d8b870", "h": "c8b890", "H": "f4ecd0", "r": "8a1f2c", "R": "e04a3a", "e": "38e0c0", "E": "ffffff", "k": "3a0c14", "l": "e86a7a", "t": "ffffff", "n": "3a2a1a", "w": "f4ecd0", "s": "b0843e", "S": "e8c878"},
		"body": [
			"...................hh....hh.............",
			"..................hHh...hHh.............",
			".................hHh...hHh..............",
			"..............ddhHhddhHhrr..............",
			"...........dddddddDDDDDdrRrr............",
			".....ddddddDDDDeEDDDLDDDdrRRr...........",
			"..ddDDDDDDDDDDDeeDDDDDLDDdrRRr..........",
			".dDnDDDDDDDDDDDDDDDDDDbDDDdrRRr.........",
			"dDDDDDDDDDDDDDDDDDDDDbbbDLdrRRr.........",
			"dDtDtDtDtDtDDDDDDDDDbbbbDDDdrRRr........",
			".dtdtdtdtdtkkkkkkDDbbcbbDDLdrRRr........",
			"w.....kkllllkkkkDDDbbbbbDDDDdrRRr.......",
			".w..ddtdtdtdtDDDDDDbcbbDDDLDdrRRr.......",
			"..w.dDDDDDDDDDDDDd.dbbbbDDDDDdrRr.......",
			".....dddddddddddd...dbbcbDDLDDdrRr......",
			".....................dbbbbDDDDDdrr......",
			"......................dbcbbDDLDDdr......",
			"......................dbbbbDDDDDDd......",
			"......................dbbcbDDLDDDd..dd..",
			".............dDDDDDDDdbbbbDDDDDDDd.dDDd.",
			"..........dDDDDd....dbbcbbDDDLDDd.dDLDDd",
			".........dDDDd.....dbbbbbDDDDDDDd.dDrDDd",
			"........dDDDDd....dbbcbbDDDLDDDd..dDRrDd",
			".......tdDtDDtd..dbbbbbbDDDDDDDd..dDDrDd",
		],
		"legs": [
			["......sssssssssdbbbbbbDDDDDDDDdss.dDDDDd", "...ssSSSSssssSSSSSSSSSSSSSSSSSSSSsSSSSSS", ".ssSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSs"],
			[".....ssssssssssdbbbbbbDDDDDDDDdss.dDDDDd", "..ssSSSSSsssSSSSSSSSSSSSSSSSSSSSSsSSSSSS", ".ssSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSs"],
		],
	},
	# Ironscale Beast curled up, two frames for rolling.
	"giap_cuon": {
		"pal": {"s": "4a5468", "S": "8f9db5", "h": "dce8f4"},
		"frames": [
			[
				"....ssssss....",
				"..ssSShSSSss..",
				".sSShSSSsSSSs.",
				".sSSSSSsSSSSs.",
				"sSSSSSsSSSSSSs",
				"sSSSSsSSSSSsSs",
				"sSSSsSSSSSsSSs",
				"sSSsSSSSSsSSSs",
				".sSSSSSSsSSSs.",
				".sSSSSSsSSSSs.",
				"..ssSSSSSSss..",
				"....ssssss....",
			],
			[
				"....ssssss....",
				"..ssSSSSsSss..",
				".sSSSSSsSSSSs.",
				".sSSSSsSSSShs.",
				"sSSSSsSSSSSSSs",
				"sSsSsSSSSSSSSs",
				"sSSsSSSSSSSSsS",
				"sSSSSSSSSSSsSs",
				".sSShSSSSSsSs.",
				".sSSSSSSSsSSs.",
				"..ssSSSSsSss..",
				"....ssssss....",
			],
		],
	},
	# --- Sea creatures, ocean chapters. ---
	"canoc": {
		"pal": {"o": "a8641c", "O": "f0b840", "h": "fff0b0", "e": "1a1418", "b": "fff4d8", "s": "7a4416", "m": "d0503a", "f": "c85a2a", "F": "f89858"},
		"frames": [
			[
				"....s....s...s....",
				"..s.oooooooooo.s..",
				"...oOOOOOOOOOOo...",
				".soOhhOOOOOOOOOos.",
				"..oOhOOOOOOOOOOo.f",
				"soOOeeOOOOOOOOOoff",
				".oOOeeOOOOOOOOOofF",
				"moOOOOOOOObbbOOofF",
				"smObbbbbbbbbbbOoff",
				"..obbbbbbbbbbboo.f",
				".s.oobbbbbbbboo.s.",
				"....soooooooos....",
				"..s....s....s.....",
			],
			[
				"....s....s...s....",
				"..s.oooooooooo.s..",
				"...oOOOOOOOOOOo...",
				".soOhhOOOOOOOOOos.",
				"..oOhOOOOOOOOOOo..",
				"soOOeeOOOOOOOOOof.",
				".oOOeeOOOOOOOOOoff",
				"moOOOOOOOObbbOOoFf",
				"smObbbbbbbbbbbOof.",
				"..obbbbbbbbbbboo..",
				".s.oobbbbbbbboo.s.",
				"....soooooooos....",
				"..s....s....s.....",
			],
		],
	},
	"cua": {
		"pal": {"s": "3a5068", "S": "7fa0bc", "h": "dcecf8", "c": "a83a2a", "C": "f07a50", "k": "2a3444", "e": "fff3a8", "l": "8a3020", "p": "4a6480"},
		"body": [
			".cc.c............c.cc.",
			"cCCcCc..e....e..cCcCCc",
			"cCC.cc..k....k..cc.CCc",
			"cCCc....k....k....cCCc",
			".cCCc.ssssssssss.cCCc.",
			"..cCcsSShhSSSSSSscCc..",
			"...csSShSSSSSSSSSsc...",
			"...sSSSSSSpSSpSSSSs...",
			"...sSSSSSSSppSSSSSs...",
			"....sSSSSSSSSSSSSs....",
			".....ssssssssssss.....",
		],
		"legs": [
			["..l.l.l........l.l.l..", ".l.l.l..........l.l.l."],
			["...lll..........lll...", "..l.l.l........l.l.l.."],
		],
	},
	"nhangu": {
		"pal": {"g": "2f5a6a", "G": "6fa8b8", "e": "ff4a3a", "w": "ffffff", "r": "a8242f", "R": "e85a4a", "t": "3a6a7a", "T": "8fd0d8"},
		"frames": [
			[
				"....ggggg....",
				"..ggGGGGGg.t.",
				".gGeGGGGGGgtt",
				"wgGGGGGGGGGtT",
				"wwrrrRRRRGgtt",
				".wrRRRRRRg.t.",
				"...rrrrr.....",
			],
			[
				"....ggggg....",
				"..ggGGGGGg...",
				".gGeGGGGGGgt.",
				"wgGGGGGGGGGtt",
				"wwrrrRRRRGgtT",
				".wrRRRRRRg.tt",
				"...rrrrr.....",
			],
		],
	},
	"sua": {
		"pal": {"p": "4a6ac8", "P": "9fc8ff", "h": "f0faff", "e": "1a1838", "y": "ffe27a", "t": "6a8ae0", "T": "c8e0ff"},
		"frames": [
			[
				"................",
				".....pppppp.....",
				"...ppPPPPPPpp...",
				"..pPPhhPPPPPPp..",
				".pPPhPPPPPPPPPp.",
				".pPPPPPPPPPPPPp.",
				"pPPPePPPPePPPPPp",
				"pPPPePPPPePPPPPp",
				"pPyPPPPPPPPPPyPp",
				".pppPPppPPppPpp.",
				"..t.Tt..tT..t.t.",
				"..t..t..t..tT.t.",
				".tT..tT.t..t..t.",
				".t...t..tT.t.tT.",
				".t..tT...t.t.t..",
				"....t....t...t..",
			],
			[
				"................",
				".....pppppp.....",
				"....pPPPPPPp....",
				"...pPhhPPPPPp...",
				"..pPhPPPPPPPPp..",
				"..pPPPPPPPPPPp..",
				".pPPePPPPePPPPp.",
				".pPPePPPPePPPPp.",
				".pyPPPPPPPPPPyp.",
				"..ppPPppPPppPp..",
				"...tTt..tT.t.t..",
				"...t.t..t..tTt..",
				"...t.tT.t..t.t..",
				"..tT.t..tT.t.t..",
				"..t..t...t.t.tT.",
				"..t..tT..t...t..",
			],
		],
	},
	"muc": {
		"pal": {"m": "5a2f6a", "M": "a868c0", "h": "e8c0f8", "w": "ffffff", "e": "1a1028", "k": "3a1a48", "s": "e890b0"},
		"frames": [
			[
				"....mmmmmmmm....",
				"..mmMMMMMMMMmm..",
				".mMMhhMMMMMMMMm.",
				".mMhMMMMMMMMMMm.",
				"mMMMMMMMMMMMMMMm",
				"...MMMM...MMMMMm",
				"mewwMMMewwMMMMMm",
				"mewwMMMewwMMMMMm",
				"mMMMMkkMMMMMMMMm",
				".mMMMMMMMMMMMMm.",
				".mMmMMmMMmMMmMm.",
				"mMs.mMs.mMs.mMsm",
				"ms..ms..ms...mMs",
				"m...m...m.....ms",
			],
			[
				"....mmmmmmmm....",
				"..mmMMMMMMMMmm..",
				".mMMhhMMMMMMMMm.",
				".mMhMMMMMMMMMMm.",
				"mMMMMMMMMMMMMMMm",
				"...MMMM...MMMMMm",
				"mewwMMMewwMMMMMm",
				"mewwMMMewwMMMMMm",
				"mMMMMkkMMMMMMMMm",
				".mMMMMMMMMMMMMm.",
				".mMmMMmMMmMMmMm.",
				".mMs.mMs.mMs.mMs",
				"mMs.mMs..ms.mMs.",
				"ms..ms...m..ms..",
			],
		],
	},
	"cauhon": {
		"pal": {"d": "2a2438", "D": "5a4a78", "h": "8a78b0", "e": "ffe27a", "w": "f4f8ff", "k": "140e1c", "L": "f0a63c", "Y": "fff3a8", "s": "3a3050", "f": "3a3050", "F": "7a68a0"},
		"frames": [
			[
				"..LL..................",
				".LYYL.................",
				"..LL.s................",
				"....s.s...ddddddd.....",
				".....s.sddDDDDDDDdd...",
				"......sdDDhhDDDDDDDd..",
				"....ddDDeeDDDDDDDDDDdf",
				"..ddDDDDeeDDDDDDDDDDff",
				".dDDDDDDDDDDDDDDDDDdfF",
				"dwDwDwDwDDDDDDDDDDdffF",
				"dwkwkwkwkDDDDDDDDDd.ff",
				"dkkkkkkkkDDDDDDDDd..f.",
				"dwkwkwkwDDDDDDDDd.....",
				".dwDwDwDDDDDDddd......",
				"..ddddddddddd.........",
			],
			[
				"..LL..................",
				".LYYL.................",
				"..LL.s................",
				"....s.s...ddddddd.....",
				".....s.sddDDDDDDDdd...",
				"......sdDDhhDDDDDDDd..",
				"....ddDDeeDDDDDDDDDDd.",
				"..ddDDDDeeDDDDDDDDDDdf",
				".dDDDDDDDDDDDDDDDDDdff",
				"dwDwDwDwDDDDDDDDDDdfFf",
				"dwkwkwkwkDDDDDDDDDdff.",
				"dkkkkkkkkDDDDDDDDd....",
				"dwkwkwkwDDDDDDDDd.....",
				".dwDwDwDDDDDDddd......",
				"..ddddddddddd.........",
			],
		],
	},
	"haima": {
		"pal": {"t": "2a8a80", "T": "7fe8d0", "h": "e0fff4", "e": "1a1418", "b": "fff0c0", "c": "e06a8a", "f": "f0a0c0", "F": "ffd8e8"},
		"frames": [
			[
				".....tt.....",
				"....tTTtc...",
				"...tThTTtcc.",
				"tttTeTTTTtc.",
				"tTTTTTTTTt..",
				".ttttTTTTtf.",
				".....tTbTtff",
				"....tTbbTtfF",
				"....tTbbTtff",
				"....tTbbTtf.",
				".....tTbTt..",
				".....tTTTt..",
				"......tTTt..",
				"......tTTt..",
				"..tt...tTt..",
				".tTTt..tTt..",
				".tT.t.tTTt..",
				".tTt.ttTt...",
				"..tTTTTt....",
				"...tttt.....",
			],
			[
				".....tt.....",
				"....tTTtc...",
				"...tThTTtcc.",
				"tttTeTTTTtc.",
				"tTTTTTTTTt..",
				".ttttTTTTt..",
				".....tTbTtf.",
				"....tTbbTtff",
				"....tTbbTtFf",
				"....tTbbTtf.",
				".....tTbTt..",
				".....tTTTt..",
				"......tTTt..",
				"......tTTt..",
				"..tt...tTt..",
				".tTTt..tTt..",
				".tT.t.tTTt..",
				".tTt.ttTt...",
				"..tTTTTt....",
				"...tttt.....",
			],
		],
	},
	# Ocean great boss: a black tortoise carrying a snake (Black Tortoise), coral growing on its shell.
	"huyenquy": {
		"pal": {"k": "10262e", "K": "235a62", "L": "3f8a8a", "p": "5fd0c0", "g": "8a6a2a", "G": "e8c060", "h": "2e4a3c", "H": "6a9a72", "w": "f4f8e0", "b": "d8e8b0", "e": "ffd75e", "E": "ffffff", "n": "16241c", "s": "2a2450", "S": "7a68c0", "r": "ff4a3a", "c": "c84a6a", "C": "ff9ab0", "f": "24402e", "F": "4a7a56", "t": "f4f8e0"},
		"body": [
			"...........................ssssss...........",
			"..........................sSSSSSSs..........",
			"...................c.....sSrSSSSSSs.........",
			"..................cCc....tsSSs.sSSSs........",
			"...................c.............sSSSs......",
			".....................kkkkkkk........sSSSs...",
			".............c....kkkKKKKKKKkkk.......sSSs..",
			"............cCc.kkLLKKKKKKKKKKKkkc.....sSSs.",
			".............c.kKKKKKKKpppKKKKKKcCc.....sSSs",
			"..............kKLKKKKKpKKKpKKKKKKck.....sSSs",
			"..hhhh.......kKKKKKKpppKKKpppKKKKKKk....sSSs",
			".hHHHHh.....kKKKpppKKKKpppKKKKpppKKKk..sSSs.",
			"hHHHHHHhh..kKKKpKKKpKKKKKKKKKpKKKpKKKksSSs..",
			"wwwHHHHHHh.kKLKpKKKpKKKpppKKKpKKKpKKKksSs...",
			"hHeEHHHHHHhKKKKKpppKpppKKKpppKpppKKKKKk.....",
			"hHeeHHHHHHhKKppKKKKKKKpKKKpKKKKKKKppKKk.....",
			"hHHHHHHHHhkKKKKKKKKKKKKpppKKKKKKKKKKKKk.....",
			"htHtHtHHh.kKKKKKKKKKKKKKKKKKKKKKKKKKKKk.....",
			".hnnnnnhhgGGgGGGgGGGgGGGgGGGgGGGgGGGgGGg....",
			"..hhhHHHhggggggggggggggggggggggggggggggg....",
			".....hhhhhhhbbbbbbbbbbbbbbbbbbbbbbbbbh......",
			".............hbbbbbbbbbbbbbbbbbbbbbh........",
			"............................................",
			"............................................",
		],
		"legs": [
			[".......ffFFFf...hhhhhhhhhhhhhhhh.ffFFFf.....", "......fFFFFFFf...................fFFFFFFf...", ".....fFFFFFFf.....................fFFFFFFf..", ".....fffffff.......................fffffff.."],
			["........ffFFFf..hhhhhhhhhhhhhhhhffFFFf......", "........fFFFFFf.................fFFFFFFf....", ".......fFFFFFFf................fFFFFFFf.....", ".......fffffff.................fffffff......"],
		],
	},
	# --- Forest clans, old forest chapter: Wood, Fungus and Flower clans, Wood Elves and the Vu tribe. ---
	"mocdong": {
		"pal": {"b": "5a3a22", "B": "8a6238", "h": "b88a54", "e": "d8ff8a", "k": "2a1a10", "g": "3f8a3a", "G": "8fd85a", "t": "5a3a22"},
		"body": [
			".....g.....G....",
			"....gGg...GG....",
			".....gGg.GGg....",
			"......gGGg......",
			"....bbbbbbbb....",
			"...bBhhBBBBBb...",
			"..bBhBBBBBBBBb..",
			"..bBeeBBeeBBBb..",
			"..bBeeBBeeBBBb..",
			"..bBBBkkBBBBBb..",
			"tt.bBBBBBBBBb...",
			".tttbGgGgGgb....",
			"....bBBBBBBb....",
			"....bBBBBBBb....",
		],
		"legs": [[".....bb..bb.....", "....bbb.bbb....."], ["......bbbb......", ".....bbbbb......"]],
	},
	"mocve": {
		"pal": {"k": "2c2a30", "K": "5a5660", "l": "3c3a44", "h": "8a8690", "e": "ffb04a", "w": "e8e0c8", "m": "3f7a3a", "M": "7fc85a", "s": "4a3220", "S": "8a6238", "r": "8affc0"},
		"body": [
			".....mMm...mMm....",
			"....kkkkkkkkkkk...",
			"...kKhhKKKKKKKKk..",
			"...kKeeKKKeeKKKk..",
			"...kKeeKKKeeKKKk..",
			"...kKKKKKKKKKKKk..",
			"...kKKwkwkwKKKKk..",
			"sss.kKKKKKKKKKkmM.",
			"sSSskKKlKKKKKKKkm.",
			"sSrSkKKlKKKKlKKk..",
			"sSrSkKKKKKKKlKKk..",
			"sSSskKKlKKKKKKKk..",
			"sss.kKKlKKKKKKk...",
			"....kKKKKKKKKKk...",
			"....kkkkKKKkkkk...",
		],
		"legs": [["....kkk...kkk.....", "...kkkk..kkkk....."], [".....kkkkkk.......", "....kkkkkkk......."]],
	},
	"conam": {
		"pal": {"p": "5a2a6a", "P": "a85ac0", "w": "f0e0ff", "s": "a89878", "S": "f0e8d0", "e": "2a1830", "k": "7a4a5a"},
		"body": [
			"................",
			".....pppppp.....",
			"...ppPPPPPPpp...",
			"..pPPwwPPPPPPp..",
			".pPPPwwPPPwPPPp.",
			".pPPPPPPPPwwPPp.",
			"pPPwPPPPPPPPPPPp",
			"pppppppppppppppp",
			"...sSSSSSSSs....",
			"...sSeSSeSSs....",
			"...sSeSSeSSs....",
			"..ssSSkkSSSss...",
			"...sSSSSSSSs....",
			"....ssssssss....",
		],
		"legs": [["....ss...ss.....", "...sss..sss....."], [".....ssss.......", "....sssss......."]],
	},
	"hoatien": {
		"pal": {"p": "c84a7a", "P": "ff8ab0", "y": "ffe27a", "s": "f8d8c0", "e": "3a2030", "g": "3f8a4a", "G": "8fd870", "w": "a8d8f0", "W": "e8f8ff"},
		"frames": [
			[
				"................",
				"...pp.pp..ww....",
				"..pPPpPPp.wWw...",
				".pPPyyPPPpwWWw..",
				"..pPyyPPp.wWWw..",
				"..ssssssp.wWw...",
				"..sesesss.ww....",
				"..ssssss........",
				"...gGGGg........",
				".ssgGGGGgs......",
				"...gGGGGg.......",
				"..gGGgGGGg......",
				"...g.gg.g.......",
			],
			[
				"................",
				"...pp.pp........",
				"..pPPpPPp.......",
				".pPPyyPPPp......",
				"..pPyyPPp..ww...",
				"..ssssssp.wWWw..",
				"..sesesss.wWWWw.",
				"..ssssss..wWWw..",
				"...gGGGg...ww...",
				".ssgGGGGgs......",
				"...gGGGGg.......",
				"..gGGgGGGg......",
				"...g.gg.g.......",
			],
		],
	},
	"xathu": {
		"pal": {"h": "1f4a2a", "H": "3f7a3a", "s": "e8c8a0", "e": "2a2030", "c": "24402a", "C": "4a8a48", "y": "e8b84a", "b": "6a4a2a", "w": "e8e0c8", "n": "2a2a22"},
		"body": [
			"......hhhhh.....",
			".....hHHHHHh....",
			"....hHHHHHHHh...",
			"..bshHsssHHHh...",
			".b..hsesssHHh...",
			".b..hssssHHh....",
			"b....sssHHh.....",
			"b...cCCCCCc.....",
			"bwwwsCCCCCCc....",
			"b...cCCyCCCc....",
			"b...cCCCCCCc....",
			".b...cCCCCCc....",
			".b...cCCCCCCc...",
			"..b..cccccccc...",
		],
		"legs": [[".....nn..nn.....", "....nnn.nnn....."], ["......nnnn......", ".....nnnnn......"]],
	},
	"thaokhoi": {
		"pal": {"t": "e8c868", "y": "8a6a20", "Y": "d8b050", "m": "4a3020", "M": "8a5a34", "r": "c8323c", "w": "f0e8d0", "a": "6a4a2a", "k": "4a3020"},
		"frames": [
			[
				"....t......t....",
				"...ttt.mm.ttt...",
				"....tmmmmmmt....",
				"....mMMMMMMm....",
				"....mMrMMrMm....",
				"....mMMMMMMm....",
				"....mMwwwwMm....",
				".....mmmmmm.....",
				"aa..yYYYYYYy..aa",
				".aaayYYrYYYyaaa.",
				"....yYYYYYYy....",
				"....yYYrYYYy....",
				"...yYYYYYYYYy...",
				"...yyYyYyYyYy...",
				"......kk........",
				"......kk........",
			],
			[
				"...t........t...",
				"...ttt.mm.ttt...",
				"....tmmmmmmt....",
				"....mMMMMMMm....",
				"....mMrMMrMm....",
				"....mMMMMMMm....",
				"....mMwwwwMm....",
				".a...mmmmmm...a.",
				".aa.yYYYYYYy.aa.",
				"..aayYYrYYYyaa..",
				"....yYYYYYYy....",
				"....yYYrYYYy....",
				"...yYYYYYYYYy...",
				"..yyYyYyYyYyy...",
				".......kk.......",
				"......kk........",
			],
		],
	},
	"vuchuc": {
		"pal": {"a": "e8e0c8", "m": "3a2a20", "M": "7a5a3c", "e": "8affc0", "w": "e8e0c8", "o": "2f8a5a", "O": "b6fff0", "t": "6a4a2a", "r": "2a3a3a", "R": "4a6a62", "f": "c8a040", "s": "c8a888"},
		"frames": [[
			"..a.a....a.a....",
			"...aa....aa.....",
			"....a.mm.a......",
			"....mmmmmmm.....",
			".oo.mMeMMeMm....",
			"oOOomMMMMMMm....",
			".oo..mMwwwMm....",
			".t....mmmmm.....",
			".t..rrrrrrrr....",
			".t.rRRfRRfRRr...",
			".tssRRfRRfRRr...",
			".t.rRRfRRfRRRr..",
			".t.rRRRfRfRRRr..",
			".t.rRRRRRRRRRr..",
			".t.rrRRRRRRRRRr.",
			".t..rrrrrrrrrrr.",
		]],
	},
	# Spirit fruit of the World Tree, hanging while it ripens.
	"linhqua": {
		"pal": {"t": "6a4a2a", "g": "3f8a3a", "G": "8fd85a", "o": "c8842a", "O": "ffd75e", "h": "fff6c8"},
		"frames": [[
			"....t....",
			"...gtg...",
			"..gGtGg..",
			"...ooo...",
			"..oOOOo..",
			".oOhOOOo.",
			".oOhOOOo.",
			".oOOOOOo.",
			"..oOOOo..",
			"...ooo...",
		]],
	},
	# Old forest great boss: the ancient World Tree with a face, a broad canopy, branches for arms, roots for legs.
	"kienmoc": {
		"pal": {"g": "1f5a34", "G": "3f9a4a", "L": "8fd85a", "f": "ffd75e", "k": "2e1e16", "K": "6a4a30", "l": "4a3222", "h": "9a7a50", "e": "8affc0", "E": "ffffff", "n": "1a100c", "w": "e8e0c8", "v": "2f7a3a", "V": "6fc060", "m": "5fb84a"},
		"body": [
			".....................ggggggggggg..............",
			"...........ggggg.ggggGLGGGGGGGGGgggg..........",
			".......ggggGGGGGgGGGLLGGGGGGLGGGGGGGg.........",
			".....ggGGGLGGGGGGGGGGGGGGGGGGLGGGGGGGggg......",
			"....gGGGLLGGGGGGGGGGGGGGLGGGGGGGGGGGGGGGggg...",
			"...gGGGGGGGGGGGGLGGGGGGGGGGGGGGLGGGLGGGGGGGg..",
			"...gGGGGGGGGLGGGGGGGGGGGGGGGGGGGGGLGGGGGGGGGg.",
			"..gGGGLGGGGGGGGGGGGGGGGGfGGGGGGGGGGGGGGGGGGGGg",
			"...gGGGGGGGGGGGfGGGGGGGGGGGGGfGGGGGGGGGGfGGGGg",
			"...gGfGGGGGGGGGGGGGGGGGGGGGGGGGGGfGGGGGGGGGGGg",
			"....gGGGGGGfGGGGmmKKKKKKKKKKKKmmkGGGGGkGGGGGg.",
			"....vggGGGGGGGGGkhKlKKKKKKKKKKKKmGGGkkKGGGGg..",
			"....V..ggvgGGGGGkkkkKKKKkkkKKlKKkgkkKKkGgvg...",
			"....v....V.gggggkheeKKKKKeeKKlKKkkKKvkgg.V....",
			"....V....v....kkkKeEKKKKKeEKKKKKkKkkV....v....",
			"............kkKKkKKKKKKKKKKKKKKKkk..v.........",
			"..........kkKKKKkKKKKKKKKKKKKKlKk...V.........",
			"........kkKKKKkkkKKnnnnnnnKKKKlKk...v.........",
			"..kk..kkKKKKkk..kKnwnwnwnwnKKKKKk.............",
			".kKKk.KKKKkk....kKnnnnnnnnnKKKKKk.............",
			"k.kKKKKKkk......kKlnwnwnwnKKKKKKk.............",
			".k.kKkkk.......kKKlKKKKKKKKKKKKKKk............",
			"..k.k........kKKKKKKKKlKKKKKKKKKKKKk..........",
			"............kKKKKKKKKKKKKKKlKKKKKKKKk.........",
			"...........kKKmKKKKKlKKKKKKlKKKKKmKKKk........",
			"..........kKKKKmKKKKKKKKKKKKKKKKKKmmKKk.......",
			"........kKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKk.....",
		],
		"legs": [
			["...........kKKKKKKKKKKKKKKKKKKKKKKKKKk........", ".......kKKKKKKKlKKKKKKlKKKKKlKKKKKlKKKKKk.....", "...kKKKKKKkKKKKKKkKKKKKKKkKKKKKKkKKKKKKkKKKk..", "..kkkkkkk...kkkk...kkkkk...kkkk...kkkk...kkkk."],
			["...........kKKKKKKKKKKKKKKKKKKKKKKKKKk........", ".......kKKKKKKKlKKKKKKlKKKKKlKKKKKlKKKKKk.....", "...kKKKKKKKkKKKKkKKKKKKKKKkKKKKkKKKKKKKKkKKk..", "..kkkkkkkk...kk...kkkkkkk...kk...kkkkkk...kkk."],
		],
	},
	# --- Treasures and scenery ---
	"phikiem": {
		"pal": {"y": "e8b84a", "b": "3f86b0", "s": "b8e6f5", "S": "7fb8d0", "W": "ffffff"},
		"frames": [["..y...........", "..yssssssssss.", "bbyWWWWWWWWWWs", "..ySSSSSSSSSS.", "..y..........."]],
	},
	"may": {
		"pal": {"w": "f4fbff", "W": "cfe2ec"}, "outline": false,
		"frames": [["......wwww..........", "...wwwwwwwwww.......", ".wwwwwwwwwwwwwwww...", "wwwWWwwwwWWwwwwwwwww", "..WWWWWWWWWWWWWWWW.."]],
	},
	"coin": {"pal": {"c": "2f9fb0", "C": "6fe0e0", "W": "e8ffff"}, "frames": [["...c...", "..cCc..", ".cCWCc.", ".cCWCc.", ".cCCCc.", "..cCc..", "...c..."]]},
	"box": {
		"pal": {"g": "7a2430", "G": "b03a3f", "p": "e0a93e", "P": "ffe08a", "Y": "fff6c4", "y": "e0a93e", "b": "6b2a2c", "B": "46191f"},
		"frames": [
			[
				"....gggggggggg....",
				"..ggGGGGGGGGGGgg..",
				".gGGGGGppppGGGGGg.",
				".gGGGGpPPPPpGGGGg.",
				".gGGGGpPYYPpGGGGg.",
				".yyyyyypPPpyyyyyy.",
				".bbbbbbbyybbbbbbb.",
				".bBBbbbbyybbbbBBb.",
				".bbbbbbbbbbbbbbbb.",
				".bBBbbbbbbbbbbBBb.",
				".yyyyyyyyyyyyyyyy.",
				"..yy..........yy..",
			],
			[
				".gggggggggggggggg.",
				".gGGGGGpPPpGGGGGg.",
				".yyyyyyyppyyyyyyy.",
				".BYYYYYYYYYYYYYYB.",
				".BYYYYYYYYYYYYYYB.",
				".yyyyyyyyyyyyyyyy.",
				".bbbbbbbyybbbbbbb.",
				".bBBbbbbyybbbbBBb.",
				".bbbbbbbbbbbbbbbb.",
				".bBBbbbbbbbbbbBBb.",
				".yyyyyyyyyyyyyyyy.",
				"..yy..........yy..",
			],
		],
	},
}

static var _cache: Dictionary = {}


## Whether a sprite with this name exists.
static func has(id: String) -> bool:
	return ART.has(id) or VolcanoArt.ART.has(id) or BossArt.ART.has(id) or FistArt.ART.has(id) or CompanionArt.ART.has(id)


static func _art(id: String) -> Dictionary:
	for book: Dictionary in [ART, BossArt.ART, VolcanoArt.ART, CompanionArt.ART]:
		if book.has(id):
			return book[id]
	return FistArt.ART[id]


## A character's frames. white = the white version used to flash when hit.
static func frames(id: String, white := false) -> Array[Texture2D]:
	var key := id + ("#w" if white else "")
	if _cache.has(key):
		return _cache[key]
	# "quyen@2": the body cultivator's sprite with the tattoos of Blood Fury level 2. "pet_gau_0@rare": a Rare pet.
	var name := id.get_slice("@", 0)
	var art := _art(name)
	var palette: Dictionary = art.pal
	if name != id:
		var look := id.get_slice("@", 1)
		palette = palette.merged(art.rare if look == "rare" else FistArt.TATTOO[int(look)], true)
	if art.has("base"):
		# Same shape as another character, only recolored.
		art = _art(art.base)
	var outlined: bool = art.get("outline", true)
	var result: Array[Texture2D] = []
	if art.has("frames"):
		for rows: Array in art.frames:
			result.append(_build(rows, palette, white, outlined))
	else:
		for legs: Array in art.legs:
			result.append(_build(art.body + legs, palette, white, outlined))
	_cache[key] = result
	return result


## An item's icon by slot and tier. When the icon set runs out, reuse it in another color.
static func item_icon(slot: String, tier: int) -> Texture2D:
	var looks: Array = ItemArt.LOOKS[slot]
	var key := "item/%s/%d" % [slot, tier]
	if not _cache.has(key):
		var art: Dictionary = looks[tier % looks.size()]
		@warning_ignore("integer_division")
		var cycle := tier / looks.size()
		var palette := {}
		for symbol: String in art.pal:
			palette[symbol] = _retint(Color(art.pal[symbol]), cycle)
		_cache[key] = _build(art.rows, palette, false, true, ItemArt.SIDE)
	return _cache[key]


static func skill_icon(id: String) -> Texture2D:
	var key := "skill/" + id
	if not _cache.has(key):
		var node := Skills.node(id)
		var color := Color(node.color)
		var palette := {"a": color, "l": color.lightened(0.45), "d": color.darkened(0.4), "w": Color("fffdf4")}
		_cache[key] = _build(SkillArt.ICONS[node.icon], palette, false, true)
	return _cache[key]


## Ultimate icon, taken from the same icon set as skills.
static func ult_icon(icon: String, color: Color) -> Texture2D:
	var key := "ult/%s/%s" % [icon, color.to_html()]
	if not _cache.has(key):
		var palette := {"a": color, "l": color.lightened(0.45), "d": color.darkened(0.4), "w": Color("fffdf4")}
		_cache[key] = _build(SkillArt.ICONS[icon], palette, false, true)
	return _cache[key]


## Material and pill icons. tint: main color, as a hex code.
static func goods_icon(icon: String, tint: String) -> Texture2D:
	if CompanionArt.ART.has(icon):
		return frames(icon)[0]
	var key := "goods/%s/%s" % [icon, tint]
	if not _cache.has(key):
		var color := Color(tint)
		var palette := {
			"a": color, "l": color.lightened(0.45), "d": color.darkened(0.4), "w": Color("fffdf4"),
			"g": Color("3c7a44"), "G": Color("86c860"), "n": Color("7a5238"), "y": Color("e8b84a"),
		}
		_cache[key] = _build(GoodsArt.ICONS[icon], palette, false, true)
	return _cache[key]


static func _retint(color: Color, cycle: int) -> Color:
	if cycle == 0:
		return color
	# Rotate the original hue and add a distinct tint, so even greys differ.
	var turned := Color.from_hsv(fposmod(color.h + cycle * 0.55, 1.0), color.s, color.v)
	return turned.lerp(Color.from_hsv(fposmod(0.22 + cycle * 0.55, 1.0), 0.6, color.v), 0.3)


static func _build(rows: Array, palette: Dictionary, white: bool, outlined: bool, side := 0) -> Texture2D:
	var width := side
	for row: String in rows:
		width = maxi(width, row.length())
	var height := maxi(side, rows.size())
	var solid := Image.create_empty(width + 2, height + 2, false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] == ".":
				continue
			var color := Color(palette[row[x]])
			if color.a > 0.0:
				solid.set_pixel(x + 1, y + 1, Color.WHITE if white else color)
	if not outlined:
		return ImageTexture.create_from_image(solid)
	var image: Image = solid.duplicate()
	for y in height + 2:
		for x in width + 2:
			if solid.get_pixel(x, y).a > 0.0:
				continue
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var near := Vector2i(x, y) + step
				if near.x < 0 or near.y < 0 or near.x >= width + 2 or near.y >= height + 2:
					continue
				if solid.get_pixelv(near).a > 0.0:
					image.set_pixel(x, y, OUTLINE)
					break
	return ImageTexture.create_from_image(image)
