extends RefCounted
## Equipment pictures, each 14x14. One picture per item tier. The order here must match Data.ITEM_NAMES.

const SIDE := 14

const LOOKS: Dictionary = {
	"weapon": [
		{
			"pal": {"g": "3f8a4a", "G": "8fd05f", "n": "2a5c38", "y": "e8b84a", "b": "7a4f30"},
			"rows": [
				"...........gGG", "..........gGGg", ".........gGGg.", "........nnGg..", ".......gGGn...",
				"......gGGg....", ".....gGGg.....", "....nnGg......", ".y.gGGn.......", ".yyGGg........",
				"..yyg.........", ".byyyy........", "bb............", "b.............",
			],
		},
		{
			"pal": {"S": "a9bccb", "W": "f4fafd", "s": "6c8193", "g": "56616e", "b": "4a3a3a", "k": "8a6a4a"},
			"rows": [
				"............SS", "...........SWS", "..........SWs.", ".........SWs..", "........SWs...",
				".......SWs....", "......SWs.....", ".g...SWs......", ".gg.SWs.......", "..ggWs........",
				"...ggg........", "..b..gg.......", ".b............", "k.............",
			],
		},
		{
			"pal": {"o": "8a4a30", "O": "d18a58", "r": "e0453a", "y": "ffd75e"},
			"rows": [
				"..........oo..", ".........oOOo.", "........oOOOo.", ".......oOOOo..", "......oOrOo...",
				".....oOOOo....", "....oOrOo.....", ".y.oOOOo......", ".yyOOOo.......", "..yyoo........",
				".oOyyy........", "oOo...........", "rr............", "r.rr..........",
			],
		},
		{
			"pal": {"B": "2f6fa8", "W": "f4fbff", "b": "7cc4ea", "c": "9fd0e4", "C": "ffffff", "k": "2c3d5c", "g": "58d0a0"},
			"rows": [
				"...........BBB", "..........BWWB", ".........BWbB.", "........BWbB..", ".......BWWB...",
				"......BWbB....", ".....BWbB.....", "cc..BWWB......", "cCcBWbB.......", ".cCcbB........",
				"..cCCc........", ".kk.cCc.......", "gk...cc.......", "gg............",
			],
		},
		{
			"pal": {"S": "b8c8d8", "W": "ffffff", "s": "7f93a8", "y": "e8b84a", "k": "4a3040", "r": "d8404a"},
			"rows": [
				".......SSSS...", ".....SSWWWS...", "....SWWWWS....", "...SWWWWs.....", "...SWWWs......",
				"..SWWWs.......", "..SWWWs.......", "..SWWWs.......", "...SWWWs......", "...sSWWy......",
				"....ssyyy.....", ".....yykr.....", ".......kkr....", "........kk....",
			],
		},
		{
			"pal": {"g": "1f7a72", "G": "5fd6c0", "W": "eafff8", "w": "d8b070", "y": "ffd75e", "r": "e0506a"},
			"rows": [
				".....ggggg....", "...ggGGWGGgg..", "..gGGWGGGWGGg.", ".gGWGGwGwGGWGg", "gGGGwGGwGGwGGg",
				"gWGGGwGwGwGGWg", "gGGwGGwwwGGGGg", ".gGGwGwwGwGGg.", "..gg.wwwww.gg.", "......www.....",
				"......yyy.....", ".......r......", ".......rr.....", "......r.r.....",
			],
		},
		{
			"pal": {"Y": "ffcf4a", "o": "fff0b0", "S": "8fc0e4", "s": "f0faff", "r": "d8404a", "b": "4a6ad0", "k": "3a3048"},
			"rows": [
				"YY..........SS", "YoY........SsS", ".YoY......SsS.", "..YoY....SsS..", "...YoY..SsS...",
				"....YoYSsS....", ".....YSsS.....", ".....SsYoY....", "r...SsS.YoY..b", "rr.SsS...YoYbb",
				".rrsS.....Ybb.", "..rr......bb..", ".k.rr....bb.k.", "k..........b.k",
			],
		},
		{
			"pal": {"W": "b08aff", "L": "fff8c8", "p": "4a2f8a", "P": "8a62e0", "y": "ffe04a"},
			"rows": [
				"...........WWW", "..........WLLW", ".........WLLLW", "........WLLLW.", ".........WLW..",
				".......pp.W...", "..y...pPp.....", ".yy..pPp...y..", "yyy.pPp...yy..", "..yyPp...yyy..",
				"..ypp......y..", ".pPp......y...", "pPp...........", "pp............",
			],
		},
		{
			"pal": {"r": "e0402a", "R": "ff8a2f", "Y": "fff0a0", "g": "8a2030", "k": "3a1a24"},
			"rows": [
				"...........r.R", ".........r.RRY", ".......r.RRYY.", "........RRYYR.", ".....r.RRYYR.r",
				"......RRYYR...", "...r.RRYYR.r..", "....RRYYR.....", ".g.RRYYR......", ".ggRYYR.......",
				"..gggR........", "..kggg........", ".k...g........", "k.............",
			],
		},
		{
			"pal": {"V": "5a4ad8", "v": "a99cff", "W": "ffffff", "y": "ffd75e", "c": "6ff0f0", "k": "2a2560", "C": "ff8ad0"},
			"rows": [
				"...........VVV", "..........VvvV", "....W....VvWvV", "........VvvvV.", ".......VWvvV..",
				"......VvvvV..W", ".....VvvWV....", ".y..VvvvV.....", ".yyVWvvV......", "..yycyV.......",
				"..yccy........", ".kkyyyy.......", "Ckk...y.......", "CC............",
			],
		},
	],
	"armor": [
		{
			"pal": {"b": "7a5a40", "B": "c9a578", "d": "9a7650", "r": "a8493a", "p": "6f8a5a"},
			"rows": [
				"....bb..bb....", "..bbBBbbBBbb..", ".bBBBBBBBBBBb.", "bBBBBdBBdBBBBb", "bBBbBBddBBbBBb",
				"bBb.BBBBBB.bBb", "bbb.BBBBBB.bbb", "....rrrrrr....", "....BBrBBB....", "....BBBBpp....",
				"....BBBBpp....", "...bBBBBBBb...", "...bbbbbbbb...",
			],
		},
		{
			"pal": {"w": "a9cbd8", "W": "f4fbff", "c": "3f86b0", "b": "2c5d84", "C": "9fd4ec"},
			"rows": [
				"....ww..ww....", "..wwWcwwcWww..", ".wWWWWccWWWWw.", "wWWWWWcWWWWWWw", "wWWwWWcWWWwWWw",
				"wWWwWWcWWWwWWw", "wCCwbbbbbbwCCw", ".ww.WWcWWW.ww.", "....WWcWWW....", "...wWCcCWWw...",
				"...wCCCWCCw...", "..wWWWcWWWWw..", "..wCCWcWCCWw..", "..wwwwwwwwww..",
			],
		},
		{
			"pal": {"g": "5a6470", "G": "aab6bd", "k": "3a3038", "y": "e8b84a"},
			"rows": [
				"..gg......gg..", ".gGGg....gGGg.", "gGGGGggggGGGGg", "gGGgGGgGGgGGGg", ".gg.GgGGgG.gg.",
				"....gGGgGG....", "....GGgGGg....", "....GgGGgG....", "....kkkykk....", "....GgGGgG....",
				"....gGGgGG....", "...GGgGGgGG...", "...gg.gg.gg...",
			],
		},
		{
			"pal": {"p": "b0609a", "P": "f0a8d0", "W": "fff0f8", "y": "ffd75e"},
			"rows": [
				"....pp..pp....", "...pPWppWPp...", "..pPPPWWPPPp..", ".pPPpPWPPpPPp.", "pPPp.PWPP.pPPp",
				"pPp..yyyy..pPp", "pp...PyPP...pp", "p....PyPP....p", "....pPPyPp....", "....pPPyPp....",
				"...pPPPPyPp...", "...pPWPPPWp...", "..pPWPPPPWPp..", "..pppppppppp..",
			],
		},
		{
			"pal": {"o": "7a4a20", "O": "d08a3a", "Y": "ffe08a", "k": "3a2a2a", "r": "d8404a"},
			"rows": [
				"..oo......oo..", ".oOOoo..ooOOo.", "oOOYOooooOYOOo", "oOOOOOOOOOOOOo", ".ooOYYOOYYOoo.",
				"...OYOOOOYO...", "...OOOYYOOO...", "...OOOYYOOO...", "...oOOOOOOo...", "...kkkrrkkk...",
				"...oOoOOoOo...", "..oOOoOOoOOo..", "..oOOooooOOo..", "..ooo....ooo..",
			],
		},
		{
			"pal": {"w": "a9bccb", "W": "ffffff", "r": "e0353a", "y": "ffd75e", "k": "34395a"},
			"rows": [
				"....wwrrww....", "...wWWrrWWw...", "..wWWWyyWWWw..", ".wWWwWkkWwWWw.", ".wWwWWkkWWwWw.",
				".wWWWwkkwWWWw.", "wWWwWWkkWWwWWw", "wWwWWkkkkWWwWw", "wWWWwkkkkwWWWw", "wWwWWkkkkWWwWw",
				"kWWwWkkkkWwWWk", "kkWWkkkkkkWWkk", ".kkkk.kk.kkkk.", "..kk......kk..",
			],
		},
		{
			"pal": {"g": "1f6b4a", "G": "4fc48a", "W": "d8ffe8", "y": "ffd75e"},
			"rows": [
				"..gg......gg..", ".gWGg.gg.gGWg.", "gGGGGgyygGGGGg", "gGGGgGyyGgGGGg", ".ggg.GWWG.ggg.",
				"....gGWWGg....", "....GyGGyG....", "....GGyyGG....", "....ygGGgy....", "....yyyyyy....",
				"...gGGggGGg...", "...GWGggGWG...", "..gGGGggGGGg..", "..gggg..gggg..",
			],
		},
		{
			"pal": {"v": "2f2458", "V": "6a4fc0", "y": "ffe860", "k": "1a1430"},
			"rows": [
				"....vv..vv....", "..vvVVyyVVvv..", ".vVVVVyyVVVVv.", "vVVVVVyVVVVVVv", "vVyvVVyVVVvyVv",
				"vyyvVyyyVVvyyv", "vVyvVVyyVVvyVv", "vvv.kkkkkk.vvv", "....VVyVVV....", "...vVyyVVVv...",
				"...vVVyyVVv...", "..vVVVyVVVVv..", "..vyVyVVyVyv..", "..vvvvvvvvvv..",
			],
		},
		{
			"pal": {"g": "ffb83a", "r": "8a1a24", "R": "e8452f", "Y": "ffe880"},
			"rows": [
				"g............g", "gg.rr....rr.gg", ".grRRr..rRRrg.", ".rRYRRrrRRYRr.", "rRRRrRYYRrRRRr",
				".rrrRrYYrRrrr.", "....rRRRRr....", "....RrRRrR....", "....rRrrRr....", "....gggggg....",
				"....RrYYrR....", "...rRRrrRRr...", "..rRrRRRRrRr..", "..rr.rrrr.rr..",
			],
		},
		{
			"pal": {"n": "1c2358", "N": "3f4fb0", "W": "ffffff", "y": "ffd75e", "c": "6ff0f0"},
			"rows": [
				"....yy..yy....", "..nnNyyyyNnn..", ".nNNNNyyNNNNn.", "nNWNNNyNNNNWNn", "nNNnNNyNWNnNNn",
				"nNNnWNyNNNnNNn", "yyynNNyNNNnyyy", "....yyccyy....", "....NNyNWN....", "...nNNyNNNn...",
				"...nWNyNNNn...", "..nNNNyNNWNn..", "..nNNWyNNNNn..", "..yyyyyyyyyy..",
			],
		},
	],
	"charm": [
		{
			"pal": {"r": "d8606a", "g": "2f8a63", "G": "7fdca8", "W": "f0fff8"},
			"rows": [
				"......rr......", ".....r..r.....", ".....r..r.....", "......rr......", "......gg......",
				".....gGGg.....", "....gGGGGg....", "...gGWGGGGg...", "...gWWGGGGg...", "...gWGGGGGg...",
				"...gGGGGGGg...", "....gGGGGg....", ".....gggg.....",
			],
		},
		{
			"pal": {"r": "d8353a", "y": "d8a83a", "Y": "ffe89a"},
			"rows": [
				"...rrrrrrrr...", "...yyyyyyyy...", "...yYYrrYYy...", "...yYrYYrYy...", "...yYYrrYYy...",
				"...yYYrYYYy...", "...yrrrrrry...", "...yYYrYYYy...", "...yYrrrYYy...", "...yYrYrYYy...",
				"...yYYrrrYy...", "...yYYYYYYy...", "...yyy.yyyy...", "....y...yy....",
			],
		},
		{
			"pal": {"k": "4a7a3a", "o": "9a5a20", "O": "e8a23f", "W": "fff0b8", "r": "e0453a"},
			"rows": [
				".......kk.....", "......kk......", ".....oooo.....", "....oOWOOo....", "....oOOOOo....",
				".....oOOo.....", "....rrrrrr....", "...oOOOOOOor..", "..oOWWOOOOOor.", "..oOWOOOOOOo.r",
				"..oOOOOOOOOorr", "..oOOOOOOOOo..", "...oOOOOOOo...", "....oooooo....",
			],
		},
		{
			"pal": {"b": "5a3020", "B": "b0704a", "y": "ffd75e", "r": "e0453a"},
			"rows": [
				"....bb.bb.....", "...bBBbBBb....", "..bb.bbb.bb...", ".bBBb...bBBb..", ".bBBb...bBBb..",
				"..bb.....bb...", ".bBBb...bBBb..", ".bBBb...bBBb..", "..bbbb.bbbb...", "....bByyBb....",
				".....byyb.....", "......rr......", ".....r.rr.....", ".....r..r.....",
			],
		},
		{
			"pal": {"y": "ffd75e", "o": "8a5a20", "O": "d8963a", "Y": "fff0a8", "k": "5a3a28", "r": "e0453a"},
			"rows": [
				"......yy......", ".....y..y.....", "......yy......", ".....oOOo.....", "....oOYOOo....",
				"...oOYYOOOo...", "...oOYOOOOo...", "...oOYOOOOo...", "...okkkkkko...", "..oOYOOOOOOo..",
				"..oOOOOOOOOo..", ".oooooooooooo.", "......rr......", "......rr......",
			],
		},
		{
			"pal": {"y": "a8742a", "Y": "f0c050", "k": "4a3020", "c": "3a6a88", "C": "9fdcf0", "W": "ffffff"},
			"rows": [
				"....yyyyyy....", "..yyYkkkkYyy..", ".yYkYYYYYYkYy.", ".yYYccccccYYy.", "yYYccWWCCccYYy",
				"yYkcWWCCCCckYy", "yYkcWCCCCCckYy", "yYkcCCCCCCckYy", "yYkcCCCCWCckYy", "yYYccCCCCccYYy",
				".yYYccccccYYy.", ".yYkYYYYYYkYy.", "..yyYkkkkYyy..", "....yyyyyy....",
			],
		},
		{
			"pal": {"r": "8a1230", "R": "f0385a", "W": "ffd8e0", "g": "a8742a", "G": "ffd75e"},
			"rows": [
				"......rr......", ".....rRRr.....", "....rRWRRr....", "....rRRRRr....", ".....rRRr.....",
				"....ggrrgg....", "...gG....Gg...", "..gG......Gg..", "..gG......Gg..", "..gG......Gg..",
				"..ggG....Ggg..", "...ggGGGGgg...", "....gggggg....",
			],
		},
		{
			"pal": {"g": "2a6a5a", "G": "6fd0a8", "W": "e8fff4", "y": "a8742a", "Y": "ffd75e", "r": "a81a28", "R": "ff5a4a"},
			"rows": [
				".....ggg......", "....gGGGg.g...", "....gGgGGgGg..", "....gGGGGGGg..", ".....gGggGg...",
				"..yyyyyyyyyy..", "..yYYYYYYYYy..", "..gGGGGGGGGg..", "..gGWGGGGGGg..", "..gGWGGGGGGg..",
				"..gGGGGGGGGg..", "..gggggggggg..", "..rrRrRRrRrr..", "..rrrrrrrrrr..",
			],
		},
		{
			"pal": {"Y": "ffb83a", "W": "fffbe0", "p": "c0407a", "P": "ff9ac8", "g": "2a6a4a", "G": "5fc48a"},
			"rows": [
				"......Y.......", ".....YWY......", ".....YWY......", "......Y.......", "...p..p..p....",
				"..pPppPppPp...", ".ppPPpPpPPpp..", "pPpPPPPPPPpPp.", "pPPpPPPPPpPPp.", ".pPPpPPPpPPp..",
				"..ppPPpPPpp...", "...ggggggg....", "..gGGGGGGGg...", "....ggggg.....",
			],
		},
		{
			"pal": {"v": "3a2a88", "V": "7a5ae0", "c": "6ff0f0", "W": "ffffff", "y": "a8742a", "Y": "ffd75e"},
			"rows": [
				"....vvvvvv....", "..vvVVVVVVvv..", ".vVVWVVccVVVv.", ".vVVVccccVVVv.", "vVVcccWccVVVVv",
				"vVccWWccVVWVVv", "vVcccccVVVVVVv", "vVVVccVVVVcVVv", "vVWVVVVVcccVVv", ".vVVVVccccVVv.",
				".vvVVVVcVVVvv.", "..yyvvvvvvyy..", ".yYYyyyyyyYYy.", "..yyyyyyyyyy..",
			],
		},
	],
}
