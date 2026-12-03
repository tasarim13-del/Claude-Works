/*
================================================================================
  PRO Takvim v0.1  -  Kalici masa takvimi 3D model ureticisi (3ds Max 2024+)
================================================================================
  Kurar:
  - Stant: kirmizi kaide, beyaz taban, arka panel, egimli yan duvarlar, on dudak
  - 2 rakam kupu  (Kup 1: 0 1 2 3 4 5  /  Kup 2: 0 1 2 6 7 8  -> 6 ters = 9)
  - 3 ay blogu, her biri 4 yuzlu (12 ay). Blok cevrildikce ay duz okunur.
  - Logo icin arka panelde ayri bir duzlem (Logo_Alani). Logoyu RGB PNG
    kaplama olarak siz atarsiniz.

  Olculer santimetre cinsinden girilir, sahne birimine otomatik cevrilir.
  Yazilar ince kabartma (Text + Extrude) olarak, ait oldugu parcaya bagli
  (parent) kurulur; parcayi hareket ettirince yazi da gelir.
  Malzemeler: V-Ray varsa VRayMtl, yoksa Physical Material.
================================================================================
*/

global PT_Roll

fn PT_k = ( units.decodeValue "1cm" )

fn PT_layer nm =
(
	local l = LayerManager.getLayerFromName nm
	if l == undefined do l = LayerManager.newLayerFromName nm
	l
)

fn PT_mtl nm col gloss =
(
	local m
	try
	(
		m = VRayMtl name:nm
		m.diffuse = col
		m.reflection = color 255 255 255
		m.reflection_glossiness = gloss
	)
	catch
	(
		m = PhysicalMaterial name:nm
		m.base_color = col
		m.roughness = 1.0 - gloss
	)
	m
)

-- n: yuz normali, up: yazinin "yukari" yonu, p: yuz merkezi (dunya)
fn PT_faceTM n up p =
(
	local z = normalize n
	local y = normalize up
	local x = normalize (cross y z)
	matrix3 x y z p
)

-- Yuzeye ince kabartma yazi koyar; genisligi maxW'yi asarsa kucultur.
fn PT_text str fnt sz maxW n up p parentObj mtl lay =
(
	local k = PT_k()
	local t = text text:str font:fnt size:(sz * k) kerning:0
	t.name = uniqueName ("Yazi_" + str + "_")
	local w = t.max.x - t.min.x
	if w > (maxW * k) do t.size = t.size * (maxW * k) / w
	addModifier t (Extrude amount:(0.03 * k) capStart:true capEnd:true)
	t.pivot = t.center
	t.transform = PT_faceTM n up (p + (normalize n) * (0.005 * k))
	t.material = mtl
	try ( t.wirecolor = color 200 20 30 ) catch ()
	if parentObj != undefined do t.parent = parentObj
	lay.addNode t
	t
)

fn PT_cube nm digits pos edge fnt mtlW mtlR layP layT =
(
	local k = PT_k()
	local e = edge * k
	local c = ChamferBox length:e width:e height:e fillet:(edge * 0.06 * k) fillet_segments:3 smooth:true
	c.name = nm
	c.pivot = c.center
	c.pos = pos + [0, 0, e / 2]
	c.material = mtlW
	c.wirecolor = white
	layP.addNode c
	local h = e / 2
	local P = c.pos
	-- yuz sirasi: on(-Y), sag(+X), arka(+Y), sol(-X), ust(+Z), alt(-Z)
	local faces = #( #([0,-1,0],[0,0,1]), #([1,0,0],[0,0,1]), #([0,1,0],[0,0,1]), #([-1,0,0],[0,0,1]), #([0,0,1],[0,1,0]), #([0,0,-1],[0,1,0]) )
	for i = 1 to 6 do
	(
		local n = faces[i][1]
		PT_text digits[i] fnt (edge * 0.62) (edge * 0.8) n faces[i][2] (P + n * h) c mtlR layT
	)
	c
)

fn PT_bar nm months pos len sec fnt mtlW mtlR layP layT =
(
	local k = PT_k()
	local L = len * k
	local a = sec * k
	local b = ChamferBox length:a width:L height:a fillet:(sec * 0.06 * k) fillet_segments:3 smooth:true
	b.name = nm
	b.pivot = b.center
	b.pos = pos + [0, 0, a / 2]
	b.material = mtlW
	b.wirecolor = white
	layP.addNode b
	local h = a / 2
	local P = b.pos
	-- 4 uzun yuz: on(-Y), ust(+Z), arka(+Y), alt(-Z). Blok X ekseninde dondukce ay duz okunur.
	local faces = #( #([0,-1,0],[0,0,1]), #([0,0,1],[0,1,0]), #([0,1,0],[0,0,-1]), #([0,0,-1],[0,-1,0]) )
	for i = 1 to 4 do
	(
		local n = faces[i][1]
		PT_text months[i] fnt (sec * 0.5) (len * 0.78) n faces[i][2] (P + n * h) b mtlR layT
	)
	b
)

-- Profil (derinlik y, yukseklik z) noktalarindan X yonunde kalinligi t olan duvar
fn PT_sideWall nm pts x0 t mtl lay =
(
	local k = PT_k()
	local s = splineShape()
	addNewSpline s
	for p in pts do addKnot s 1 #corner #line [p.x * k, p.y * k, 0]
	close s 1
	updateShape s
	addModifier s (Extrude amount:(t * k) capStart:true capEnd:true)
	convertToPoly s
	-- yerel X -> dunya Y (derinlik), yerel Y -> dunya Z, yerel Z -> dunya X
	s.transform = matrix3 [0,1,0] [0,0,1] [1,0,0] [x0 * k, 0, 0]
	s.name = nm
	s.material = mtl
	s.wirecolor = white
	lay.addNode s
	s
)

fn PT_box nm w d h pos mtl lay fil =
(
	local k = PT_k()
	local b = ChamferBox length:(d * k) width:(w * k) height:(h * k) fillet:(fil * k) fillet_segments:2 smooth:true
	b.name = nm
	b.pos = pos * k
	b.material = mtl
	try ( b.wirecolor = (if mtl.name == "PT_Kirmizi" then color 200 20 30 else white) ) catch ()
	lay.addNode b
	b
)

fn PT_build o =
(
	local k = PT_k()
	local mtlW = PT_mtl "PT_Beyaz" (color 242 242 242) 0.55
	local mtlR = PT_mtl "PT_Kirmizi" o.red 0.6
	local layS = PT_layer "Takvim_Stand"
	local layK = PT_layer "Takvim_Kupler"
	local layA = PT_layer "Takvim_Ay_Bloklari"
	local layT = PT_layer "Takvim_Yazilar"
	local made = #()

	-- ---------------- STANT
	local t = o.wall
	local inner = o.barLen + 1.0
	local W = inner + 2 * t
	local D = o.depth
	local pl = o.plinthH
	local fl = 0.8

	local plinth = PT_box "Stand_Kaide_Kirmizi" W D pl [0, 0, 0] mtlR layS 0.1
	append made plinth
	append made (PT_box "Stand_Taban" inner (D - t) fl [0, -t / 2, pl] mtlW layS 0.05)
	append made (PT_box "Stand_Arka_Panel" inner t o.height [0, D / 2 - t / 2, pl] mtlW layS 0.08)
	append made (PT_box "Stand_On_Dudak" inner t (fl + o.lipH) [0, -D / 2 + t / 2, pl] mtlW layS 0.08)
	local prof = #([D / 2, pl], [-D / 2, pl], [-D / 2, pl + o.frontH], [D / 2 - 1.5, pl + o.height], [D / 2, pl + o.height])
	append made (PT_sideWall "Stand_Yan_Sol" prof (-W / 2) t mtlW layS)
	append made (PT_sideWall "Stand_Yan_Sag" prof (W / 2 - t) t mtlW layS)

	-- Logo alani (arka panelin on yuzunde, kaplama icin)
	local lw = inner * 0.72
	local lh = o.height * 0.32
	local lg = Plane length:(lh * k) width:(lw * k) lengthsegs:1 widthsegs:1
	lg.name = "Logo_Alani"
	lg.transform = PT_faceTM [0,-1,0] [0,0,1] ([0, D / 2 - t - 0.01, pl + o.height * 0.72] * k)
	lg.material = PT_mtl "PT_Logo_Kaplama" (color 255 255 255) 0.4
	lg.wirecolor = yellow
	layS.addNode lg
	append made lg

	-- ---------------- AY BLOKLARI
	local m1 = #("OCAK", "ŞUBAT", "MART", "NİSAN")
	local m2 = #("MAYIS", "HAZİRAN", "TEMMUZ", "AĞUSTOS")
	local m3 = #("EYLÜL", "EKİM", "KASIM", "ARALIK")
	local yBar = D / 2 - t - o.barSec / 2 - 0.3
	local zBar = pl + fl
	local b3 = PT_bar "Ay_Blogu_3_Eylul-Aralik" m3 [0, yBar * k, zBar * k] o.barLen o.barSec o.fontMonth mtlW mtlR layA layT
	-- KASIM one baksin (X ekseninde 180 derece)
	in coordsys local rotate b3 (angleaxis 180 [1,0,0])
	local b1 = PT_bar "Ay_Blogu_1_Ocak-Nisan" m1 [W / 2 * k + 6 * k, -D * k, 0] o.barLen o.barSec o.fontMonth mtlW mtlR layA layT
	local b2 = PT_bar "Ay_Blogu_2_Mayis-Agustos" m2 [W / 2 * k + 6 * k, -D * k - o.barSec * 1.8 * k, 0] o.barLen o.barSec o.fontMonth mtlW mtlR layA layT
	join made #(b1, b2, b3)

	-- ---------------- RAKAM KUPLERI
	local ce = o.cubeEdge
	local c1 = PT_cube "Kup_1_012345" #("0", "1", "2", "3", "4", "5") [(-W / 2 - ce * 1.9) * k, -1.5 * k, 0] ce o.fontDigit mtlW mtlR layK layT
	local c2 = PT_cube "Kup_2_012678" #("7", "8", "0", "1", "6", "2") [(-W / 2 - ce * 0.75) * k, -1.0 * k, 0] ce o.fontDigit mtlW mtlR layK layT
	rotate c1 (angleaxis 8 [0,0,1])
	rotate c2 (angleaxis -10 [0,0,1])
	join made #(c1, c2)

	made
)

struct PT_Opts ( barLen, barSec, cubeEdge, depth, height, frontH, lipH, wall, plinthH, fontDigit, fontMonth, red )

try ( destroyDialog PT_Roll ) catch ()

rollout PT_Roll "PRO Takvim v0.1" width:260
(
	group "Olculer (cm)"
	(
		spinner spBarLen "Ay blogu boyu" range:[8,60,20] fieldwidth:45 align:#right
		spinner spBarSec "Ay blogu kesiti" range:[1.5,10,3.6] fieldwidth:45 align:#right
		spinner spCube "Kup kenari" range:[2,20,6] fieldwidth:45 align:#right
		spinner spDepth "Stant derinligi" range:[5,30,9] fieldwidth:45 align:#right
		spinner spHeight "Arka panel yuksekligi" range:[5,50,15] fieldwidth:45 align:#right
		spinner spFront "Yan duvar on yuks." range:[1,30,5.5] fieldwidth:45 align:#right
		spinner spLip "On dudak yuks." range:[0,10,1.6] fieldwidth:45 align:#right
		spinner spWall "Duvar kalinligi" range:[0.3,3,0.8] fieldwidth:45 align:#right
		spinner spPlinth "Kirmizi kaide yuks." range:[0.2,5,1.2] fieldwidth:45 align:#right
	)
	group "Yazi ve Renk"
	(
		edittext etFontD "Rakam fontu" text:"Times New Roman"
		edittext etFontM "Ay fontu" text:"Arial Black"
		colorpicker cpRed "Kirmizi" color:(color 210 16 32) align:#left
	)
	checkbox chkClear "Onceki takvim katmanlarini sil" checked:true
	button btnBuild "TAKVIMI OLUSTUR" width:230 height:34
	label lblSt "Hazir." align:#left

	on btnBuild pressed do
	(
		local o = PT_Opts barLen:spBarLen.value barSec:spBarSec.value cubeEdge:spCube.value depth:spDepth.value \
			height:spHeight.value frontH:spFront.value lipH:spLip.value wall:spWall.value plinthH:spPlinth.value \
			fontDigit:etFontD.text fontMonth:etFontM.text red:cpRed.color
		if o.depth < o.barSec + 2 * o.wall + 0.6 then messageBox "Stant derinligi ay blogu kesitine gore cok kucuk." title:"PRO Takvim"
		else
		(
			undo "PRO Takvim" on
			(
				if chkClear.checked do
				(
					for ln in #("Takvim_Stand", "Takvim_Kupler", "Takvim_Ay_Bloklari", "Takvim_Yazilar") do
					(
						local l = LayerManager.getLayerFromName ln
						if l != undefined do
						(
							local nodes
							l.nodes &nodes
							for n in nodes where isValidNode n do delete n
						)
					)
				)
				local made = PT_build o
				select made
				lblSt.text = (made.count as string) + " ana parca olusturuldu."
			)
			max zoomext sel all
		)
	)
)

createDialog PT_Roll
