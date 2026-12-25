# 產生 data/cards.json：遊戲與企劃書共用同一份卡片資料
import json
C=[]
def cr(id,name,glyph,elem,cost,st,hp,desc,**k): C.append(dict(id=id,name=name,glyph=glyph,type="creature",elem=elem,cost=cost,st=st,hp=hp,desc=desc,**k))
def it(id,name,glyph,cost,desc,**k): C.append(dict(id=id,name=name,glyph=glyph,type="item",elem=k.pop("elem","none"),cost=cost,desc=desc,**k))
def sp(id,name,glyph,cost,desc,**k): C.append(dict(id=id,name=name,glyph=glyph,type="spell",elem="none",cost=cost,desc=desc,**k))
# 木
cr("M1","藤鹿","鹿","wood",30,20,30,"站在木地時，過路費 +20%。",toll=1.2)
cr("M2","青耕鳥","耕","wood",40,30,30,"先手。",first=True)
cr("M3","竹甲虎","虎","wood",60,40,40,"攻地時攻 +10。",atk_st=10)
cr("M4","人面樹","樹","wood",60,20,60,"不能移動。戰後存活即回滿命。",regen=True,immobile=True)
cr("M5","句芒","芒","wood",100,50,60,"所在土地升級費用減半。",cheap_up=True)
# 火
cr("H1","火鼠","鼠","fire",30,30,20,"先手。",first=True)
cr("H2","畢方","畢","fire",50,40,30,"攻地時攻 +10。",atk_st=10)
cr("H3","赤狐","狐","fire",60,40,40,"破防：無視對手的地脈加成。",pierce=True)
cr("H4","禍斗","斗","fire",70,50,40,"戰勝後，相鄰敵獸各受 10 傷害。",splash=10)
cr("H5","燭龍","燭","fire",110,70,50,"破防：無視對手的地脈加成。",pierce=True)
# 土
cr("T1","石狸","狸","earth",30,10,40,"守地時命 +10。",def_hp=10)
cr("T2","當康","康","earth",40,20,40,"召喚成功時獲得 20 墨力。",gain=20)
cr("T3","玄龜","龜","earth",60,20,60,"不能裝備兵刃。守地時反彈 20 傷害。",reflect=20,no_weapon=True)
cr("T4","犀渠","犀","earth",70,40,50,"守地時攻 +10。",def_st=10)
cr("T5","后土石像","后","earth",100,40,80,"不能移動。守地時命 +20。",def_hp=20,immobile=True)
# 金
cr("J1","銅雀","雀","metal",30,20,30,"所在土地過路費 +20%。",toll=1.2)
cr("J2","劍齒狸","劍","metal",50,40,30,"裝備兵刃時攻再 +10。",weapon_st=10)
cr("J3","狴犴","犴","metal",50,30,50,"守地時先手。",def_first=True)
cr("J4","白澤","澤","metal",80,40,50,"召喚成功時抽 1 張牌。",draw=1)
cr("J5","窮奇","窮","metal",100,60,50,"先手。",first=True)
# 水
cr("S1","文鰩魚","鰩","water",20,20,30,"移動召喚獸時不需費用。",free_move=True)
cr("S2","河童子","童","water",40,30,40,"戰勝時奪取對手 40 墨力。",steal=40)
cr("S3","寒江蛟","蛟","water",60,40,50,"攻擊命中後，對手攻 -20。",weaken=20)
cr("S4","冰魄鶴","鶴","water",60,40,40,"先手。",first=True)
cr("S5","應龍","應","water",110,60,60,"戰後存活即回滿命。",regen=True)
# 無
cr("N1","紙人","紙","none",20,20,20,"費用低，可站任何土地。")
cr("N2","皮影將","影","none",50,30,40,"裝備法器時命 +10。",item_hp=10)
cr("N3","墨麒麟","麒","none",90,50,50,"任何土地都視為地脈相同。",any_land=True)
# 法器
it("I1","狼毫筆","毫",20,"兵刃。攻 +20。",kind="weapon",st=20)
it("I2","青鋒劍","鋒",40,"兵刃。攻 +30。",kind="weapon",st=30)
it("I3","破陣槌","槌",50,"兵刃。攻 +20，並獲得破防。",kind="weapon",st=20,pierce=True)
it("I4","疾風扇","扇",30,"兵刃。攻 +10，並獲得先手。",kind="weapon",st=10,first=True)
it("I5","竹胄","胄",20,"護具。命 +20。",kind="armor",hp=20)
it("I6","龜甲盾","盾",40,"護具。命 +40。",kind="armor",hp=40)
it("I7","明鏡","鏡",50,"護具。命 +10，反彈 30 傷害。",kind="armor",hp=10,reflect=30)
it("I8","五行印","印",40,"符印。攻擊必定視為相剋。",kind="seal",force_ke=True)
# 符咒
sp("P1","神行符","行",30,"這回合擲兩顆骰子。",fx="double_dice")
sp("P2","定風符","定",40,"自選這回合的點數 1～6。",fx="choose_dice")
sp("P3","潤墨符","潤",20,"抽 2 張牌。",fx="draw2")
sp("P4","納財符","財",0,"獲得 60 墨力加目前輪數 ×5。",fx="gain")
sp("P5","天火符","焚",60,"指定一隻敵方召喚獸，造成 30 傷害。",fx="bolt",target="enemy")
sp("P6","改脈符","脈",60,"指定自己一塊土地，改成駐守召喚獸的屬性。",fx="align",target="own")
sp("P7","褪色符","褪",80,"指定一塊敵方土地，等級降 1。",fx="fade",target="enemy_lv")
sp("P8","回春符","春",20,"全部己方召喚獸回滿命，獲得 30 墨力。",fx="heal")
sp("P9","縮地符","縮",50,"直接傳送到最近還沒蓋印的印門。",fx="gate")
D={
 "qinghe":{"name":"春山契書","elems":["wood","fire"],"tip":"木生火，先鋪地、後強攻","cards":{"M1":3,"M2":3,"M3":3,"M4":2,"M5":2,"H1":3,"H2":3,"H3":2,"H5":1,"N1":2,"I1":2,"I2":2,"I4":1,"I5":2,"P1":2,"P3":2,"P4":2,"P5":2,"P6":1}},
 "lumingjin":{"name":"金城契書","elems":["earth","metal"],"tip":"土生金，守地收過路費","cards":{"T1":3,"T2":3,"T3":2,"T4":2,"T5":1,"J1":3,"J2":2,"J3":3,"J4":2,"J5":1,"N2":2,"I2":2,"I3":1,"I6":2,"I7":1,"P1":2,"P3":2,"P4":3,"P7":2,"P8":1}},
 "lanyin":{"name":"寒江契書","elems":["water","metal"],"tip":"金生水，先手搶攻、會削弱","cards":{"S1":3,"S2":3,"S3":3,"S4":2,"S5":1,"J1":3,"J2":2,"J3":3,"J4":1,"N1":2,"I1":2,"I2":1,"I5":2,"I8":1,"P1":2,"P2":1,"P3":2,"P4":3,"P5":2,"P9":1}}}
D.update({
 "helian":{"name":"赤窯契書","elems":["fire","earth"],"tip":"火生土，先手猛攻","cards":{"H1":4,"H2":3,"H3":3,"H4":3,"H5":2,"T1":2,"T2":3,"T4":2,"N1":1,"I1":2,"I2":2,"I3":1,"I4":1,"I5":1,"P1":2,"P3":2,"P4":3,"P5":2,"P6":1}},
 "yuepan":{"name":"長城契書","elems":["earth","metal"],"tip":"厚血反彈，死守高級地","cards":{"T1":4,"T2":3,"T3":3,"T4":3,"T5":2,"J1":2,"J3":3,"J4":1,"N1":1,"I2":1,"I5":2,"I6":2,"I7":2,"P1":1,"P3":2,"P4":3,"P6":2,"P8":2,"P9":1}},
 "zhiyuan":{"name":"百戲契書","elems":["none","wood"],"tip":"不怕相剋，符咒多變","cards":{"N1":4,"N2":4,"N3":3,"M1":2,"M2":2,"S1":2,"S2":2,"H1":2,"I2":2,"I4":1,"I6":2,"I8":2,"P1":2,"P2":1,"P3":2,"P4":3,"P5":2,"P7":2}},
 "guimo":{"name":"歸墨契書","elems":["wood","water"],"tip":"五行俱全，見招拆招","cards":{"M2":2,"M3":2,"M5":1,"H1":2,"H3":2,"H5":1,"T1":2,"T2":2,"T4":1,"J1":2,"J3":2,"J5":1,"S1":2,"S3":2,"S5":2,"N3":1,"I2":2,"I6":1,"I8":1,"P1":2,"P3":2,"P4":3,"P5":1,"P6":1}},
 "wumian":{"name":"留白契書","elems":["none","water"],"tip":"褪色、削弱，後勁最強","cards":{"N1":4,"N3":4,"S1":3,"S3":3,"S4":2,"S5":2,"J3":2,"J5":2,"N2":2,"I2":2,"I6":2,"P1":2,"P3":2,"P4":3,"P7":3,"P5":2}},
 "qinghe2":{"name":"春山・題款","elems":["wood","fire"],"tip":"換上句芒與燭龍","cards":{"M1":3,"M2":3,"M3":3,"M4":2,"M5":3,"H1":3,"H2":2,"H3":3,"H5":2,"I1":1,"I2":3,"I5":2,"P1":2,"P3":2,"P4":3,"P5":2,"P6":1}},
 "lumingjin2":{"name":"金城・題款","elems":["earth","metal"],"tip":"換上白澤與窮奇","cards":{"T1":3,"T2":3,"T3":2,"T4":2,"T5":1,"J1":3,"J2":1,"J3":3,"J4":3,"J5":3,"I2":2,"I6":2,"I7":1,"P1":2,"P3":2,"P4":3,"P7":2,"P8":2}},
 "lanyin2":{"name":"寒江・題款","elems":["water","metal"],"tip":"換上三張應龍","cards":{"S1":3,"S2":3,"S3":3,"S4":3,"S5":3,"J1":2,"J2":1,"J3":3,"J5":2,"N1":1,"I1":1,"I2":2,"I5":2,"P1":2,"P2":1,"P3":2,"P4":3,"P5":2,"P9":1}}})
for d in D.values():
    n=sum(d["cards"].values()); assert n==40,(d["name"],n); assert all(any(c["id"]==k for c in C) for k in d["cards"])
json.dump({"cards":C,"decks":D},open("data/cards.json","w"),ensure_ascii=False,indent=1)
print(len(C),{t:sum(c["type"]==t for c in C) for t in("creature","item","spell")})
