extends RefCounted
## 12x12 pictures of materials and pills. a = main colour, l = light, d = dark, w = white; colours come from each item.
## g, G = dark leaf and light leaf, n = brown, y = yellow.

const ICONS: Dictionary = {
	"grass": ["............", "...l....a...", "...la..aa.l.", ".l.la..a.la.", ".la.la.a.a..", "..aa.aaaaa..", "...aaaaa....", ".aaaadaaaaa.", "a..addda...a", "....ddd.....", ".....d......", "............"],
	"flower": ["....aa......", "..a.lla.a...", ".alalwlala..", ".allwyywll..", "..alyyyyla..", ".allwyywlla.", ".alalwlalda.", "..a.lla.a...", "....aGa.....", ".GG..G..GG..", "..GGGGGGG...", ".....g......"],
	"mushroom": ["............", "...llaaa....", "..lwwaaaaa..", ".lwwaaaaaad.", ".laaaaaaaad.", ".dddddddddd.", "....wwwn....", "....wwwn.la.", ".la.wwwnlaad", "laadwwwn.wn.", ".wn.wwwn.wn.", "..ggggggggg."],
	"fruit": ["......gG....", ".....gGGG...", "....n.gg....", "....n.......", "...aaaaa....", "..lwlaaaa...", ".lwlaaaaaa..", ".llaaaaaad..", ".aaaaaaaad..", ".aaaaaaadd..", "..aaaaadd...", "...dddd....."],
	"lotus": ["............", ".....ll.....", "....lwwl....", "....lwwl....", ".la.lwwl.al.", ".lalawwalal.", "aalalwwlalaa", ".aalaaaalaa.", "..daaaaaad..", "...ddyydd...", ".GGGGGGGGGG.", "...gggggg..."],
	"root": ["..G..G..G...", "..GG.G.GG...", "...GGGGG....", ".....g......", "....laa.....", "...lwaaa....", "...laaaad...", ".laaaaadaa..", ".a..aaad.a..", "....aad..a..", "...aa.ad....", "...d...d...."],
	"core": [".....ll.....", "....lwaa....", "...lwlaaa...", "a..lwlaad..a", "aa.lllaad.ad", ".aalaaaadad.", "..aaaaaaad..", ".adaaaaadad.", "ad..aaad..ad", "a...aadd...d", ".....dd.....", "............"],
	"seed": ["............", "....n..n....", ".....yy.....", "....nnnn....", "...nllaan...", "..nlaaaaan..", "..nlaGGaan..", ".nlaGaaGaan.", ".nlaaGGaaan.", ".nnaaaaaann.", "..nnnnnnnn..", "............"],
	"scroll": ["............", ".nn......nn.", ".nywwwwwwyn.", ".nywddddwyn.", ".nywwaawwyn.", ".nywalaawyn.", ".nywaaadwyn.", ".nywwddwwyn.", ".nywddddwyn.", ".nywwwwwwyn.", ".nn......nn.", "............"],
	"page": ["............", "..wwwwwwa...", "..wddddwaa..", "..wwwwwwwa..", "..wdadddw...", "..waaawww...", "..wdadddww..", "..wwwwwwwa..", "..wdddwwa...", "..wwwwwa....", "...wa.wa....", "............"],
	"pill": ["............", "............", "....aaaa....", "...alwaaa...", "..alwwaaaa..", "..alwaaaaa..", "..aaaayaad..", "..aaaayaad..", "...aaaaad...", "....dddd....", "............", "............"],
	"essence": ["............", ".....a......", "....aa......", "....ala..a..", "...allaaa...", "..aalwllaa..", "..alwwwlla..", ".aalwwwwlaa.", ".aallwwllad.", "..aalllaad..", "...daaaad...", "....dddd...."],
	"furnace": ["....nnnn....", ".....yy.....", "...yyyyyy...", "..aallaaaa..", "yy.aaaaaa.yy", "y.alaaaaad.y", "yyalaaaaadyy", "..aaddddaad.", "..aadyyydad.", "...aadddad..", "..yy....yy..", ".yy......yy."],
	"sprout": ["............", "............", "............", "............", "............", ".GG.....GG..", ".GGG...GGG..", "..GGg.gGG...", "....ggg.....", ".....g......", ".....g......", ".....g......"],
	"young": ["............", "............", ".....G......", "....GGG.....", "....gGg.....", ".GG..g..GG..", ".GGGggGGGG..", "...ggGg.....", ".GG..g..GG..", "..GGgggGG...", ".....g......", ".....g......"],
	"dust": ["............", ".....w......", "...w........", ".......w....", ".....ll.....", "....laal....", "...lwaaaa...", "..laaaaaaa..", ".laawaaaaad.", ".aaaaaalaad.", "..dddddddd..", "............"],
	"marrow": [".....a......", ".....aa.....", "....laa.....", "....llaa....", "...llaaaa...", "..llwaaaaa..", "..lwwaaaad..", "..lwaaaaad..", "..laaaaadd..", "...aaaddd...", "....dddd....", "............"],
	"coin": ["............", ".....aa.....", "....alla....", "...alwlaa...", "..alwwlaaa..", "..alwlaaad..", "..aalaaaad..", "...aaaaad...", "....aaad....", ".....ad.....", "............", "............"],
}
