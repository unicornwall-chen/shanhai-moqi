class_name Story
extends RefCounted
## 八章資料：棋盤、機關、對手、對話、題款目標、場景色調
## 棋盤用字元畫：C 畫心 G 印門 S 山神祠 F 渡口；w木 f火 e土 m金 a水 n素；. 空
## flag：x 窯口（過路費兩倍） b 城牆（守地命 +20） s 戲台（每輪換屬性）

const WHO := {"shenyan": "沈硯", "atuo": "阿拓", "qinghe": "柳青禾", "helian": "赫連燼", "yuepan": "岳磐", "lumingjin": "陸鳴金", "lanyin": "瀾音", "zhiyuan": "紙鳶", "guimo": "沈歸墨", "wumian": "無面"}
const JOB := {"qinghe": "桃溪採藥人", "helian": "赤窯窯主", "yuepan": "長城築城匠", "lumingjin": "鐘樓票號掌櫃", "lanyin": "寒江渡船琴師", "zhiyuan": "百戲班傀儡師", "guimo": "沈硯的師父", "wumian": "沒畫完的人"}

const CH := [
	{"id": 1, "name": "桃溪卷", "foe": "qinghe", "deck": "qinghe", "level": 0, "target": 1600, "rounds": 22, "theme": "spring", "reward": "qinghe2",
	 "rule": {}, "rule_name": "雙環岔路", "rule_text": "中間有一條捷徑，可以繞大圈，也可以抄近路。",
	 "map": ["mmnaSawnf", "e...e...e", "G...n...G", "e...f...m", "ffwwCwaam"], "flag": [],
	 "goals": [["win", 0], ["rounds", 18], ["taken", 1]],
	 "open": [["atuo", "這裡是桃溪卷。墨色快褪光了，先把東西兩座印門蓋過一輪。"], ["qinghe", "桃溪的屋子都空了，可我每天還是會來掃一掃。你也是來「收地」的嗎？"], ["shenyan", "我在找師父。順便，把路過的地方都留下來。"], ["qinghe", "嘴上說說不算。跟我走一圈，讓我看看你的墨。"]],
	 "win": [["qinghe", "原來你是來留住這裡的。這副契書你帶著，藤鹿認得路。"], ["shenyan", "你剛才說「也是」。還有別人來過？"], ["qinghe", "一個灰袍子的老人。他沒收地，只在溪邊坐了一夜，往赤窯去了。"], ["atuo", "是師父。他走得不急，像在等誰追上。"]],
	 "lose": [["qinghe", "別急，再走一圈。山不會跑。"]]},
	{"id": 2, "name": "赤窯卷", "foe": "helian", "deck": "helian", "level": 1, "target": 1900, "rounds": 26, "theme": "kiln", "reward": "helian",
	 "rule": {"lap": 260}, "rule_name": "窯口加倍", "rule_text": "路線是 8 字形，兩邊都要走。有窯口的土地，過路費變成兩倍。",
	 "map": ["mfef.fwfe", "w..f.f..a", "G..nCn..G", "a..f.e..w", "Sefm.ffmn"], "flag": [".x.....x.", "", "", "", "..x..x..."],
	 "goals": [["win", 0], ["rounds", 20], ["maxtoll", 100]],
	 "open": [["helian", "站遠點！窯火一滅，這門手藝就沒人記得了。"], ["shenyan", "村口的人連自己姓什麼都說不出來。"], ["helian", "所以我才不能停。燒一窯，他們就想起一點。你要過去，先扛得住這溫度。"], ["atuo", "看到窯口了嗎？踩上去要付兩倍，反過來，占下來就是你收兩倍。"]],
	 "win": [["helian", "哈！痛快。這火你也點得起來，拿去。"], ["helian", "那老人在這裡燒了一塊硯台，沒刻名字。他說「留給會來的人」。"], ["shenyan", "……是我手上這一塊。"], ["atuo", "難怪我一醒來，身上都是煙味。"]],
	 "lose": [["helian", "火候還差三分。回去添柴，再來！"]]},
	{"id": 3, "name": "長城卷", "foe": "yuepan", "deck": "yuepan", "level": 1, "target": 2100, "rounds": 28, "theme": "wall", "reward": "yuepan",
	 "rule": {"lap": 260, "wall": 20, "oneway": true}, "rule_name": "城牆馬道", "rule_text": "中央馬道只能由西往東走。馬道上的土地有城牆，守地時命 +20。",
	 "map": ["SmweGfeaw", "a.......f", "neeeGeeen", "w.......m", "fewaCmwef"], "flag": ["", "", ".bbb.bbb.", "", ""],
	 "goals": [["win", 0], ["rounds", 20], ["chain", 4]],
	 "open": [["yuepan", "止步。牆還沒砌完，外頭的東西會進來。"], ["shenyan", "外頭什麼都沒有。是一片空白。"], ["yuepan", "就是空白。它一來，人就忘了自己為什麼站在這裡。所以我砌。"], ["atuo", "馬道只能往東。進去之前，先想好出來的時候身上剩多少墨。"]],
	 "win": [["yuepan", "三十年，頭一回有人從馬道走到底。"], ["yuepan", "牆擋得住敵人，擋不住遺忘。這道理，那灰袍老人早跟我說過，我沒聽。"], ["shenyan", "他還說了什麼？"], ["yuepan", "他問我：如果有一個人，從來沒被畫完，他算不算存在過？"]],
	 "lose": [["yuepan", "牆在，我就在。你養好力氣再來。"]]},
	{"id": 4, "name": "鐘樓卷", "foe": "lumingjin", "deck": "lumingjin", "level": 1, "target": 2400, "rounds": 28, "theme": "bell", "reward": "lumingjin2",
	 "rule": {"lap": 300, "bell": 4}, "rule_name": "敲鐘漲價", "rule_text": "要蓋滿四座鐘樓的印。每 4 輪敲一次鐘，全場過路費多 25%，會一直累加。",
	 "map": [".GmawfmG.", ".e..m..w.", ".maeCemf.", ".w..m..e.", ".GfmwamG."], "flag": [],
	 "goals": [["win", 0], ["rounds", 20], ["nosell", 0]],
	 "open": [["lumingjin", "被人忘記的土地，我照價收。小兄弟，你口袋裡的墨，夠走完一圈嗎？"], ["shenyan", "你買這些地做什麼？"], ["lumingjin", "做生意的，問我做什麼？"], ["atuo", "他每收一塊，就把地名抄進帳本。你看，抄得比誰都工整。"], ["lumingjin", "……咳。鐘要響了，每響一次就漲價，別怪我沒提醒。"]],
	 "win": [["lumingjin", "算盤打錯一顆珠，就輸你一塊地。這帳，我認。"], ["lumingjin", "帳本給你看也無妨。收來的地一塊都沒賣，全記在這裡。只要有人記得，它就不算沒了。"], ["shenyan", "最後一頁寫著師父的名字。"], ["lumingjin", "他拿自己的名字跟我當了一艘船。往寒江去了。"]],
	 "lose": [["lumingjin", "過路費都記在帳上了，慢慢還。"]]},
	{"id": 5, "name": "寒江卷", "foe": "lanyin", "deck": "lanyin", "level": 1, "target": 2400, "rounds": 28, "theme": "river", "reward": "lanyin2",
	 "rule": {"lap": 240, "ferry": true}, "rule_name": "渡口搭船", "rule_text": "四座小島由船連著。停在渡口時，可以免費搭船到任何一座渡口。",
	 "map": ["Gan...wam", "aeF...Fae", "....C....", "wmF...Fan", "aaf...eaG"], "flag": [],
	 "cut": [[[1, 0], [1, 1]], [[7, 0], [7, 1]], [[1, 3], [1, 4]], [[7, 3], [7, 4]]],
	 "link": [[[4, 2], [2, 1]], [[4, 2], [6, 1]], [[4, 2], [2, 3]], [[4, 2], [6, 3]], [[0, 1], [0, 3]], [[8, 1], [8, 3]], [[2, 0], [6, 0]], [[2, 4], [6, 4]]],
	 "goals": [["win", 0], ["rounds", 20], ["laps", 2]],
	 "open": [["lanyin", "聽見水聲了嗎？你師父過江那天，也是這個調子。"], ["shenyan", "他留了東西給我嗎？"], ["lanyin", "一首曲子，只有上半闋。我等了很久，想等一個人回來把它聽完。"], ["atuo", "渡口可以搭船。停上去，想去哪座島都行。"]],
	 "win": [["lanyin", "曲子終於有人聽完了。原來下半闋，是要一邊走一邊彈的。"], ["shenyan", "譜的背面有字：「我去陪他。硯兒，別急著來。」"], ["lanyin", "他說的「他」，百戲班的人或許知道。那裡的戲，從來不演結局。"]],
	 "lose": [["lanyin", "水往低處走，你也先歇一歇。"]]},
	{"id": 6, "name": "百戲卷", "foe": "zhiyuan", "deck": "zhiyuan", "level": 2, "target": 2400, "rounds": 32, "theme": "stage", "reward": "zhiyuan",
	 "rule": {"stage": true}, "rule_name": "戲台換景", "rule_text": "戲台的土地每輪換一種屬性，順序是木、火、土、金、水。",
	 "map": ["nwanSnfme", "a..n.n..w", "G..f.a..G", "m..n.n..e", "fewnCnamw"], "flag": ["s..s.s...", "...s.s...", "", "...s.s...", "...s.s..."],
	 "goals": [["win", 0], ["rounds", 24], ["taken", 2]],
	 "open": [["zhiyuan", "客官來得巧！今晚這齣叫《缺臉的人》，沒有結局，看不看？"], ["shenyan", "為什麼沒有結局？"], ["zhiyuan", "因為寫戲的人，寫到一半就不敢寫了嘛。"], ["atuo", "台上的景每輪會換，屬性跟著變。別把好牌押在同一塊台上。"]],
	 "win": [["zhiyuan", "好，好，賞你一句真話。"], ["zhiyuan", "畫聖畫完了山、畫完了海、畫完了每一個人，最後想畫自己。他起了稿，卻一直沒畫臉。"], ["shenyan", "所以他就留在那裡，等了三百年。"], ["zhiyuan", "等到連自己在等什麼，都忘了。你師父是第一個坐下來陪他的人。"]],
	 "lose": [["zhiyuan", "哎呀，謝幕太早。換身行頭，再唱一回？"]]},
	{"id": 7, "name": "歸墨卷", "foe": "guimo", "deck": "guimo", "level": 2, "target": 2800, "rounds": 32, "theme": "ink", "reward": "guimo",
	 "rule": {"stage": true, "bell": 6, "wall": 20, "ferry": true}, "rule_name": "舊路重走", "rule_text": "倒過來的桃溪。窯口、城牆、戲台、渡口和鐘聲都在，每 6 輪敲一次鐘。",
	 "map": ["maawCwwfF", "m...e...e", "G...n...G", "e...f...e", "FnwaSanmm"], "flag": ["x........", "....b....", "....s....", "....b....", ".s....s.x"],
	 "goals": [["win", 0], ["rounds", 24], ["level", 1]],
	 "open": [["shenyan", "師父。"], ["guimo", "硯兒。你把前面六幅都走完了？瘦了。"], ["shenyan", "跟我回去。"], ["guimo", "我走了，他就又是一個人。你若真想帶我走，就讓我看看，你畫不畫得完一幅畫。"]],
	 "win": [["guimo", "好。這一筆，比我穩。"], ["guimo", "我教你補畫、教你裱畫，唯獨沒教你怎麼落最後一筆。因為我自己也不敢。"], ["shenyan", "他就在前面嗎？"], ["guimo", "就在前面。別把他當敵人。他只是想要一張臉。"]],
	 "lose": [["guimo", "手別抖。畫壞了，就再裱一張。"]]},
	{"id": 8, "name": "留白卷", "foe": "wumian", "deck": "wumian", "level": 2, "edge": 0.0, "target": 1750, "rounds": 36, "theme": "blank", "reward": "wumian",
	 "rule": {"lap": 240, "fade": 1}, "rule_name": "逐輪褪色", "rule_text": "每輪有 1 塊地褪色：無主的變成素地，有主的降 1 級。神獸和土地屬性相同就不會褪。",
	 "map": ["wfemGmefw", "a.......a", "nwfeCaemn", "a.......a", "memwGwefm"], "flag": [],
	 "goals": [["win", 0], ["rounds", 28], ["match", 2]],
	 "open": [["wumian", "……你們都有名字。"], ["wumian", "山有名字，河有名字，連紙人都有名字。我沒有。"], ["shenyan", "所以你想讓所有人都沒有。"], ["wumian", "這樣，就一樣了。"], ["atuo", "地會自己褪掉！讓神獸站在跟牠同屬性的地上，墨色才留得住。"]],
	 "win": [["wumian", "你贏了。要把我封回去嗎？"], ["shenyan", "……先等一下。"]],
	 "lose": [["wumian", "看，空白也沒有那麼可怕。……留下來陪我，好嗎？"]]},
]
## 連線地圖：給三到四人玩，格子比較多、岔路比較多。規則寫法和上面的章節相同
const ON := [
	{"id": 11, "name": "四象卷", "theme": "spring", "target": 1800, "rounds": 18, "rule": {"lap": 300}, "rule_name": "四門雙翼", "rule_text": "中間的小圈回畫心最快，左右兩翼土地多，但路比較遠。",
	 "map": ["mwaGnSnGfem", "e..f...a..w", "n..mwCfe..n", "a..e...w..f", "wfmGnSnGaew"], "flag": []},
	{"id": 12, "name": "雙龍卷", "theme": "kiln", "target": 1800, "rounds": 18, "rule": {"lap": 320, "wall": 20}, "rule_name": "龍脊與龍珠", "rule_text": "兩條龍各繞一圈。中央龍脊有城牆，守地命 +20；四顆龍珠的過路費兩倍。",
	 "map": ["wafmS.Swfem", "e...n.n...a", "GmneaCafnwG", "f...w.w...e", "anmef.mafnw"], "flag": ["..x.....x..", "", ".bb.....bb.", "", "..x.....x.."]},
	{"id": 13, "name": "群島卷", "theme": "river", "target": 1500, "rounds": 18, "rule": {"lap": 320, "ferry": true}, "rule_name": "六島行船", "rule_text": "六座小島由船連著。停在渡口可以免費搭船，直接到任何一座渡口。",
	 "map": ["wGf.aSm.fGe", "mFn.nen.aFw", "...........", "aFe.wnf.nFm", "nGw.fCa.eGa"], "flag": [],
	 "link": [[[2, 1], [4, 1]], [[6, 1], [8, 1]], [[2, 3], [4, 3]], [[6, 3], [8, 3]], [[0, 1], [0, 3]], [[10, 1], [10, 3]], [[5, 1], [5, 3]]]},
	{"id": 14, "name": "八陣卷", "theme": "stage", "target": 1700, "rounds": 18, "rule": {"lap": 320, "stage": true, "bell": 6}, "rule_name": "內外八陣", "rule_text": "內圈每輪換屬性，外圈四角是印門。每 6 輪敲一次鐘，過路費多 25%。",
	 "map": ["GwfnSnmeG", "a.maefw.w", "n.e.C.a.n", "f.wnafm.f", "GemnSnwaG"], "flag": ["", "..s.s.s..", "..s...s..", "..s.s.s..", ""],
	 "cut": [[[2, 0], [2, 1]], [[3, 0], [3, 1]], [[5, 0], [5, 1]], [[6, 0], [6, 1]], [[2, 3], [2, 4]], [[3, 3], [3, 4]], [[5, 3], [5, 4]], [[6, 3], [6, 4]]],
	 "link": [[[0, 2], [2, 2]], [[6, 2], [8, 2]]]}]
const END_N := [["guimo", "印章蓋下去，長卷就合起來了。山海都還在，人們的名字也都還在。"], ["wumian", "……沒關係。至少這次，有人跟我道別。"], ["shenyan", "師父，最後一角還是空的。"], ["guimo", "那就讓它空著。等你哪天想好了，再回來畫。"], ["atuo", "把八章的題款都收齊，也許就知道該怎麼落筆了。"]]
const END_T := [["shenyan", "我走過八幅卷子，每個人都給了我一點顏色。這些，本來就該是你的。"], ["wumian", "你……要畫我？"], ["shenyan", "眼睛像柳青禾，看東西很溫柔。眉毛像赫連燼，倔。嘴角像紙鳶，愛說笑。"], ["guimo", "還差一樣。"], ["shenyan", "名字。寫在題款的地方，叫「沈白」。留白的白。跟我姓，當我們家的人。"], ["wumian", "沈……白。……原來有名字，是這種感覺。"], ["atuo", "對了，我也想起來了！我叫沈拓，是師父二十年前幫我取的。"], ["guimo", "走吧，回家。鋪子的門，還開著。"]]

static func ch(id: int) -> Dictionary: return CH[id - 1] if id <= 8 else ON[id - 11]
static func goal_text(g: Array) -> String:
	match g[0]:
		"win": return "贏下這一局"
		"rounds": return "在第 %d 輪以內獲勝" % g[1]
		"taken": return "獲勝，並奪下 %d 塊對手的地" % g[1]
		"maxtoll": return "獲勝，並單次收到 %d 以上過路費" % g[1]
		"chain": return "獲勝，並擁有同屬性連地 %d 塊" % g[1]
		"nosell": return "獲勝，且沒有變賣過土地"
		"laps": return "獲勝，並繞完 %d 圈" % g[1]
		"ke": return "獲勝，並用相剋擊倒 %d 隻神獸" % g[1]
		"level": return "以「普通」以上的難度獲勝"
		"match": return "獲勝，且有 %d 塊地與神獸屬性相同" % g[1]
	return ""
static func goal_ok(g: Array, m: Match, level: int) -> bool:
	if m.winner != 0: return false
	var s: Dictionary = m.players[0]["st"]
	match g[0]:
		"win": return true
		"rounds": return m.round_no <= g[1]
		"taken", "maxtoll", "chain", "ke": return s[g[0]] >= g[1]
		"laps": return m.players[0]["laps"] >= g[1]
		"nosell": return s["sold"] == 0
		"level": return level >= g[1]
		"match": return m.lands_of(0).filter(func(t): return Db.land_bonus(t["cid"], t["elem"], 1) >= 10).size() >= g[1]
	return false
