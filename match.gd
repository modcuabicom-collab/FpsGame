extends Node3D

# Model, price, damage, magazine, seconds per shot, spread, reload, pellets, length
const GUNS = [
 ["Poyraz P9",0,26,15,.24,.012,1.3,1,.23],
 ["Kobra .45",350,42,9,.33,.009,1.5,1,.26],
 ["Martı SMG",500,17,32,.072,.032,1.7,1,.39],
 ["Akrep PDW",850,21,25,.085,.022,1.6,1,.42],
 ["Toros 12",1100,16,7,.82,.078,2.5,8,.65],
 ["Rüzgâr AR",1500,27,30,.115,.015,2.0,1,.62],
 ["Kuzgun 47",1850,35,30,.145,.019,2.25,1,.67],
 ["Şahin DMR",2150,63,12,.37,.004,2.1,1,.72],
 ["Bora LMG",2550,25,80,.094,.029,3.6,1,.75],
 ["Ufuk S1",2900,105,5,1.25,.001,2.7,1,.82],
 ["Fırtına M4",1700,29,30,.095,.011,1.85,1,.66],
 ["Yıldırım MP9",700,19,35,.062,.028,1.5,1,.36]]
var NAMES=["SEN","Ada","Efe","Bora","Can","Alp","Ece","Ozan","Deniz","Aras","Kaan","Mert","Zeynep","Emir","Yusuf","Sude","Kerem","İrem","Berk","Elif"]
var player_name="SEN"
var fav_weapon=0
var accounts=ConfigFile.new()
var logged_user=""
var auth_user=""
var auth_pass=""
var auth_msg=""
var acc_kills=0
var acc_deaths=0
var acc_matches=0
var acc_wins=0
var acc_xp=0
var acc_playtime=0.0
var acc_headshots=0
var acc_hits=0
var acc_best_streak=0
var acc_maps=[0,0,0,0,0,0,0]
var acc_guns=[0,0,0,0,0,0,0,0,0,0,0,0]
const server_url="https://fpsgame-fnn2.onrender.com"
var api_req:HTTPRequest
var stats_req:HTTPRequest
var servers_req:HTTPRequest
var ws_peer=WebSocketPeer.new()
var notify_layer:CanvasLayer
var banner_timer=0.0
var pending_action=""
var live_servers=SERVERS.duplicate(true)
var online_room=-1
var remote_players={}
var remote_targets={}
var relay_timer=0.0
var my_ping_ms:int=0
var ping_timer:float=0.0
var player_pings:Dictionary={}
var room_req:HTTPRequest
var report_req:HTTPRequest
var roster_req:HTTPRequest
var updates_req:HTTPRequest
const GAME_VERSION="0.9.5"
var latest_version="0.9.5"
var update_url=""
var force_update=false
var update_dismissed=false
var manual_update_check=false
var br_mode:bool=false
var br_seed:int=1337
var br_zone_center:Vector2=Vector2.ZERO
var br_zone_radius:float=480.0
var br_zone_wall:MeshInstance3D
var br_zone_dmg_cd:float=0.0
var br_loots:Array=[]
var br_req:HTTPRequest
var br_room_id:int=-1
var br_poll_timer:float=0.0
var br_players_list:Array=[]
var br_countdown:int=12
var br_status_msg:String=""
var br_active_count:int=10
var online_enabled:bool=true
var online_close_reason:String=""
var online_open_at:String=""
var enabled_maps:Array=[0,1,2,3,4,5,6]
var menu_updates=[
	{
		"tag":"v0.9.5  •  YENİ",
		"title":"SİLAH & EKİPMAN",
		"col":GOLD,
		"foot":"CEPHANELİK SİSTEMİ",
		"items":[
			"Fırtına M4 ve Yıldırım MP9 eklendi",
			"Bıçak (3), Bomba (4), Sis (5), Flaş (6)",
			"Yelek, Kask ve 15 sn satın alma",
			"Gerçek 3D silah önizlemeleri"
		]
	},
	{
		"tag":"ONLINE  •  SES & SAVAŞ",
		"title":"GÜNCELLEME NOTLARI",
		"col":"22d3ee",
		"foot":"OMIXMOD SUNUCU",
		"items":[
			"1v1 Düello & Takım doluluk kontrolü",
			"T ile Sesli & U ile Yazılı Sohbet",
			"3D Ayak Sesi & Shift sessiz yürüme",
			"4 katmanlı patlama & sis efekti"
		]
	}
]
var room_roster={"blue":[],"red":[],"maxPerTeam":5}
var room_name=""
var room_map=0
var room_max=10
var room_kills=30
var room_mins=5
var invite_code=""
var join_code=""
var chat_open=false
var chat_log=[]
var chat_input:LineEdit
var voice_on=false
var voice_timer=0.0
var mic_player:AudioStreamPlayer
var mic_capture:AudioEffectCapture
var voice_players={}
var speaking_name=""
var speaking_timer=0.0
var trolls={"freeze":false,"disarm":false,"spin":false,"reverse":false,"drunk":false,"slow":false}
const CH_COLORS=["ffffff","4ade80","38bdf8","f5a623","ff5945"]
var ch_color=0
var ch_len=9
var ch_thick=3
var ch_gap=7
var ch_dot=true
var lang:String="tr"
var lang_menu_open:bool=false
var menu_music_enabled:bool=true
var bgm_player:AudioStreamPlayer

func reset_trolls():
	for k in trolls: trolls[k]=false
	if is_instance_valid(cam): cam.rotation.z=0.0
	if is_instance_valid(gun): gun.show()
var my_team=0
var my_ws_uid=""
var room_max_players=10
var room_start_ms=0.0
var server_offset_ms=0.0
var pending_room={}
var join_ip="127.0.0.1"
var online_status=""
const SERVERS=[
 {"name":"TR-İstanbul #1  •  Rıhtım 7/24","map":0,"players":"0 / 10","ping":14,"ip":"127.0.0.1","port":7777},
 {"name":"TR-Ankara #2  •  Eski Çarşı","map":1,"players":"0 / 10","ping":22,"ip":"127.0.0.1","port":7778},
 {"name":"TR-İzmir #3  •  Kıyı Hattı","map":3,"players":"0 / 10","ping":28,"ip":"127.0.0.1","port":7779},
 {"name":"EU-Frankfurt #1  •  Pro Arena","map":2,"players":"0 / 10","ping":46,"ip":"127.0.0.1","port":7780},
 {"name":"TR-Mersin #5  •  Özel Oda","map":6,"players":"0 / 10","ping":19,"ip":"127.0.0.1","port":7781}]
const BLUE="46c9ff"
const RED="ff6355"
const GOLD="ffbd45"
const DARK="091727ed"
var match_limit=30
var match_duration=300.0
var units=[]
var grid=AStarGrid2D.new()
var mode="menu"
var cam:Camera3D
var gun:Node3D
var scores=[0,0]
var funds=500
var armor=0
var helmet=false
var he_count=0
var smoke_count=0
var flash_count=0
var grenades=[]
var smokes=[]
var smoke_tex:ImageTexture
var blind_time=0.0
var buy_timer=15.0
var knife_sound:AudioStreamWAV
var boom_sound:AudioStreamWAV
var step_sound:AudioStreamWAV
var ring_sound:AudioStreamWAV
var ring_player:AudioStreamPlayer
var owned={}
var weapon=0
var spare=0
var reload_time=0.0
var kick=0.0
var hit=0.0
var hurt=0.0
var remaining=300.0
var warmup=0.0
var load_timer=0.0
var load_bar:ColorRect
var load_lbl:Label
var tip_lbl:Label
const TIPS=[
 "Bıçak (3) kuşanıldığında koşu hızın artar; hızlı pozisyon almak için kullan.",
 "Kask güçlendirmesi kafa vuruşu hasarını azaltır, Çelik Yelek gövde hasarının %45'ini emer.",
 "Sis bombası (5) ile görüş hatlarını kapatıp güvenli şekilde bölge değiştirebilirsin.",
 "Şahin DMR ve Ufuk S1 ile sağ tık yaparak uzun menzilli dürbün açabilirsin.",
 "Tab basılıyken F tuşuna basarak imleci açabilir ve kural ihlali yapan oyuncuları şikayet edebilirsin.",
 "Silah ve ekipman satın almak (B) için kendi base bölgende olmalısın."
]
var splash_progress=0.0
var splash_bar:ColorRect
var splash_status:Label
var difficulty=1
var sensitivity=.0025
var hud={}
var feed=""
var feed_time=0.0
var shots=[]
var elapsed=0.0
var meshes={}
var mats={}
var pbr_tex={}

func get_pbr(p):
	if not pbr_tex.has(p):
		pbr_tex[p]=load(p)
	return pbr_tex[p]

func block(parent,k,p,size,kind="metal"):
	var n=MeshInstance3D.new()
	if not meshes.has(size):
		var m=BoxMesh.new()
		m.size=size
		meshes[size]=m
	var mkey=k+"_"+kind
	if not mats.has(mkey):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(k)
		if k==GOLD:
			mat.emission_enabled=true
			mat.emission=Color(GOLD)*2
		elif kind=="visor":
			mat.metallic=0.92
			mat.roughness=0.12
			mat.emission_enabled=true
			mat.emission=Color(k)*0.35
		elif kind=="cloth":
			mat.metallic=0.05
			mat.roughness=0.88
			mat.normal_enabled=true
			mat.normal_texture=get_pbr("res://Port/tex/pave_normal.png")
			mat.normal_scale=0.55
			mat.roughness_texture=get_pbr("res://Port/tex/pave_rough.png")
			mat.uv1_triplanar=true
			mat.uv1_scale=Vector3(3.2,3.2,3.2)
		elif kind=="armor":
			mat.metallic=0.38
			mat.roughness=0.56
			mat.normal_enabled=true
			mat.normal_texture=get_pbr("res://Port/tex/metal_normal.png")
			mat.normal_scale=0.65
			mat.roughness_texture=get_pbr("res://Port/tex/metal_rough.png")
			mat.uv1_triplanar=true
			mat.uv1_scale=Vector3(2.4,2.4,2.4)
			mat.rim_enabled=true
			mat.rim=0.25
			mat.rim_tint=0.35
		else:
			mat.metallic=0.58
			mat.roughness=0.38
			mat.normal_enabled=true
			mat.normal_texture=get_pbr("res://Port/tex/metal_normal.png")
			mat.normal_scale=0.75
			mat.roughness_texture=get_pbr("res://Port/tex/metal_rough.png")
			mat.uv1_triplanar=true
			mat.uv1_scale=Vector3(3.0,3.0,3.0)
		mats[mkey]=mat
	n.mesh=meshes[size]
	n.material_override=mats[mkey]
	parent.add_child(n)
	n.position=p
	return n

func model(parent,w):
	var root=Node3D.new()
	parent.add_child(root)
	if w==-1:
		block(root,"151d28",Vector3(0,-.02,.04),Vector3(.032,.04,.16))
		block(root,"b8c6d4",Vector3(0,.01,-.14),Vector3(.014,.034,.22))
		block(root,GOLD,Vector3(0,.005,-.03),Vector3(.048,.055,.018))
		var kf=block(root,GOLD,Vector3.ZERO,Vector3(.01,.01,.01))
		kf.name="Flash"
		kf.hide()
		return root
	var l=GUNS[w][8]
	var c=["364454","c4b898","354c56","345073","945737","415658","a45a35","647754","8a7944","40636a","2d3d4a","2b475c"][w]
	block(root,c,Vector3(0,0,-l*.36),Vector3(.074,.093,l*.72))
	block(root,"192432",Vector3(0,.051,-l*.36),Vector3(.069,.025,l*.71))
	block(root,"202635",Vector3(0,0,-l*.85),Vector3(.042,.042,l*.32))
	block(root,"101923",Vector3(0,-.095,-.06),Vector3(.063,.15,.075)).rotation.x=-.2
	block(root,GOLD,Vector3(0,.08,-l*.65),Vector3(.012,.034,.014))
	if w>=2:
		block(root,"1a2330",Vector3(0,-.11,-l*.39),Vector3(.074 if w!=8 else .17,.18,.098)).rotation.x=.14
		for i in 6:
			block(root,"182431",Vector3(0,.002,-l*(.46+.04*i)),Vector3(.079,.065,.012))
		block(root,c,Vector3(0,-.026,.078),Vector3(.067,.093,.16))
	if w in [7,9]:
		block(root,"172333",Vector3(0,.108,-.18),Vector3(.089,.091,.24))
		block(root,"428eac",Vector3(0,.108,-.057),Vector3(.069,.064,.01))
	for side in [-1,1]:
		block(root,"111e28",Vector3(.03*side,.075,-.037),Vector3(.015,.034,.023))
		block(root,"e4c679",Vector3(.03*side,.082,-.024),Vector3(.009,.01,.004))
		block(root,"0e1520",Vector3(.038*side,.012,-l*.24),Vector3(.006,.032,l*.16))
		for j in 4:
			block(root,"495664",Vector3(.04*side,.014,-.024-j*.013),Vector3(.008,.048,.006))
	block(root,"151c27",Vector3(0,.058,-.045),Vector3(.086,.018,.067))
	if w>=2:
		for j in 8:
			block(root,"0c151c",Vector3(0,.065,-.1-j*.024),Vector3(.062,.011,.014))
		block(root,"192230",Vector3(0,0,-l),Vector3(.054,.053,.067))
		block(root,"ac7d49",Vector3(0,-.01,-l*.78),Vector3(.05,.05,.015))
	var flash=block(root,GOLD,Vector3(0,0,-l-.046),Vector3(.095,.09,.14))
	flash.name="Flash"
	flash.hide()
	return root

func soldier(i):
	var b=CharacterBody3D.new()
	add_child(b)
	b.collision_layer=2
	b.collision_mask=1
	var shape=CollisionShape3D.new()
	shape.shape=CapsuleShape3D.new()
	shape.shape.radius=.34
	shape.shape.height=1.88
	shape.position.y=.94
	b.add_child(shape)
	var team=int(i>=5)
	var c=BLUE if team==0 else RED
	var legs=[]
	var w=0 if i==0 else [2,5,6,4,5,3,6,7,2][(i-1)%9]
	var rifle
	if i:
		block(b,c,Vector3(0,1.15,0),Vector3(.53,.66,.34),"cloth")
		block(b,"223042",Vector3(0,1.14,0),Vector3(.46,.48,.43),"armor")
		block(b,"17212c",Vector3(0,1.63,0),Vector3(.36,.37,.34),"cloth")
		block(b,c,Vector3(0,1.82,0),Vector3(.41,.18,.4),"armor")
		block(b,"9dd9d8",Vector3(0,1.66,-.18),Vector3(.32,.09,.04),"visor")
		for s in [-1,1]:
			var pivot=Node3D.new()
			b.add_child(pivot)
			pivot.position=Vector3(.144*s,.86,0)
			legs.append(pivot)
			block(pivot,"354355",Vector3(0,-.38,0),Vector3(.225,.77,.26),"cloth")
			block(pivot,"14202d",Vector3(0,-.74,-.045),Vector3(.24,.21,.36),"metal")
			block(b,c,Vector3(.31*s,1.32,-.12),Vector3(.16,.2,.45),"cloth").rotation.x=-.38
			block(b,"263441",Vector3(.19*s,1.24,-.39),Vector3(.17,.15,.42),"cloth").rotation.y=s*.66
			block(b,"425365",Vector3(.12*s,1.05,-.235),Vector3(.18,.19,.09),"armor")
		rifle=model(b,w)
		rifle.position=Vector3(.06,1.35,-.41)
	else:
		cam=Camera3D.new()
		b.add_child(cam)
		cam.position.y=1.62
		cam.near=.035
	var sound=AudioStreamPlayer3D.new()
	b.add_child(sound)
	sound.position.y=1.44
	var step_a=AudioStreamPlayer3D.new()
	b.add_child(step_a)
	step_a.position.y=0.2
	step_a.max_distance=24.0
	b.set_meta("idx",i)
	units.append({"sound":sound,"step_a":step_a,"step_cd":0.0,"kill_lock":0.0,"b":b,"team":team,"hp":100,"cd":0.0,"dead":0.0,"kills":0,"deaths":0,"legs":legs,"weapon":w,"rifle":rifle,"path":[],"plan":0.0,"flash":0.0,"shield":0.0,"target":-1,"scan":0.0})

func spawn(i):
	var u=units[i]
	if i>0 and online_room>=0 and not (i in remote_players.values()):
		if not br_mode:
			u.b.hide()
			u.b.collision_layer=0
			u.hp=0
			u.dead=9999.0
			return
	if br_mode:
		var ang=(float(i)/20.0)*TAU+float(br_seed%100)*0.05
		var rad=260.0+float((i*73)%140)
		var sx=clampf(cos(ang)*rad,-420.0,420.0)
		var sz=clampf(sin(ang)*rad,-420.0,420.0)
		u.b.position=Vector3(sx,0.3,sz)
		u.b.rotation=Vector3(0,ang+PI,0)
	else:
		var marker=$Port.get_node(("Blue" if u.team==0 else "Red")+"/Spawn"+str(i%5+1))
		u.b.transform=marker.transform
	if i==0:
		u.b.get_child(0).shape.height=1.88
		u.b.get_child(0).position.y=.94
		cam.position.y=1.62
	u.b.velocity=Vector3.ZERO
	u.b.show()
	u.b.collision_layer=2
	u.hp=100
	u.mag=GUNS[u.weapon][3]
	u.shield=1.6
	u.cd=.35
	u.dead=0.0
	u.path=[]
	u.plan=0.0
	u.target=-1
	u.flash=-1
	if i==0:
		buy_timer=15.0
		cam.rotation=Vector3.ZERO
		for w in owned: refill(w)
		equip(weapon)

func cell(p):
	return Vector2i(roundi(p.x*2),roundi(p.z*2))

func routes():
	grid.region=Rect2i(-94,-48,189,97)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for node in $Port/Collision.get_children():
		var half=node.shape.size*.5
		var p=node.position
		if p.y+half.y<.08 or p.y-half.y>1.9: continue
		for x in range(ceili((p.x-half.x-.44)*2),floori((p.x+half.x+.44)*2)+1):
			for z in range(ceili((p.z-half.z-.44)*2),floori((p.z+half.z+.44)*2)+1):
				if grid.is_in_bounds(x,z): grid.set_point_solid(Vector2i(x,z))

func nearest(p):
	var a=cell(p)
	for r in 6:
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				var q=a+Vector2i(x,y)
				if grid.is_in_boundsv(q) and not grid.is_point_solid(q): return q
	return Vector2i(0,30)

func _ready():
	$Vista.position=Vector3(-16,13,39)
	$Vista.look_at(Vector3(4,2,3))
	load_settings()
	setup_bgm()
	routes()
	for i in 10: soldier(i)
	for i in 10: spawn(i)
	for i in GUNS.size():
		var sound=AudioStreamWAV.new()
		sound.format=AudioStreamWAV.FORMAT_16_BITS
		sound.mix_rate=22050
		var data=PackedByteArray()
		data.resize(11024)
		var noise=0.0
		for j in 5512:
			var t=j/22050.0
			noise=lerp(noise,randf_range(-1.,1.),.45)
			data.encode_s16(j*2,int((noise*.78+sin(t*(940-i*34)*exp(-t*3))*.35)*26500*exp(-t*(34-i*1.5))))
		sound.data=data
		shots.append(sound)
	knife_sound=AudioStreamWAV.new()
	knife_sound.format=AudioStreamWAV.FORMAT_16_BITS
	knife_sound.mix_rate=22050
	var kdata=PackedByteArray()
	kdata.resize(4410)
	for j in 2205:
		var t=j/22050.0
		kdata.encode_s16(j*2,int(randf_range(-1.,1.)*18000*exp(-t*28)))
	knife_sound.data=kdata
	boom_sound=AudioStreamWAV.new()
	boom_sound.format=AudioStreamWAV.FORMAT_16_BITS
	boom_sound.mix_rate=22050
	var bdata=PackedByteArray()
	bdata.resize(18000)
	var bn=0.0
	for j in 9000:
		var t=j/22050.0
		bn=lerp(bn,randf_range(-1.,1.),.22)
		bdata.encode_s16(j*2,int((bn*.8+sin(t*110*exp(-t*4))*.4)*29000*exp(-t*5.5)))
	boom_sound.data=bdata
	step_sound=AudioStreamWAV.new()
	step_sound.format=AudioStreamWAV.FORMAT_16_BITS
	step_sound.mix_rate=22050
	var sdata=PackedByteArray()
	sdata.resize(3528)
	var sn=0.0
	for j in 1764:
		var t=j/22050.0
		sn=lerp(sn,randf_range(-1.,1.),.18)
		sdata.encode_s16(j*2,int((sn*.55+sin(t*135*exp(-t*18))*.65)*19000*exp(-t*28)))
	step_sound.data=sdata
	ring_sound=AudioStreamWAV.new()
	ring_sound.format=AudioStreamWAV.FORMAT_16_BITS
	ring_sound.mix_rate=22050
	var rdata=PackedByteArray()
	rdata.resize(57330*2)
	for j in 57330:
		var t=j/22050.0
		var env=exp(-t*1.1)*minf(1.0,t*25.0)
		rdata.encode_s16(j*2,int((sin(t*TAU*3180.0)+sin(t*TAU*3187.0))*.45*14000*env))
	ring_sound.data=rdata
	ring_player=AudioStreamPlayer.new()
	ring_player.stream=ring_sound
	ring_player.volume_db=-3
	add_child(ring_player)
	setup_network()
	splash()

func refill(w):
	owned[w]=[GUNS[w][3],GUNS[w][3]*4]

func equip(w):
	weapon=w
	if w>0: spare=w
	reload_time=0
	if is_instance_valid(gun): gun.queue_free()
	gun=model(cam,w)
	if w==-1:
		gun.scale=Vector3.ONE*.24
		gun.position=Vector3(.18,-.18,-.36)*.24
		gun.rotation=Vector3(.25,-.35,0)
		for n in gun.get_children(): n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	gun.scale=Vector3.ONE*.22
	gun.position=Vector3(.22,-.21,-.42)*.22
	block(gun,"283446",Vector3(0,-.16,.08),Vector3(.09,.12,.34)).rotation.x=.44
	for i in 4:
		block(gun,"202e3c",Vector3(-.034,-.065-.019*i,-.067),Vector3(.039,.018,.089))
	if w>=2:
		block(gun,"26394a",Vector3(-.054,-.074,-.284),Vector3(.102,.097,.146))
		for j in 4:
			block(gun,"1b2937",Vector3(-.068,-.022,-.33+j*.031),Vector3(.053,.084,.027)).rotation.z=.17
	for n in gun.get_children(): n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if w>=2: block(gun,"32435a",Vector3(-.14,-.175,-.05),Vector3(.11,.12,.57)).rotation=Vector3(-.32,-.48,0)

func start():
	br_mode=false
	br_active_count=10
	if $Port.has_meta("is_br"):
		var s=selected
		selected=-1
		load_map_only(s)
	if not (selected in enabled_maps):
		if enabled_maps.size()>0: selected=int(enabled_maps[0])
		else: return
	if is_instance_valid(bgm_player) and bgm_player.playing: bgm_player.stop()
	scores=[0,0]
	funds=500
	armor=0
	helmet=false
	he_count=0
	smoke_count=0
	flash_count=0
	blind_time=0.0
	for g in grenades:
		if is_instance_valid(g.n): g.n.queue_free()
	grenades.clear()
	for s in smokes:
		if is_instance_valid(s.n): s.n.queue_free()
	smokes.clear()
	owned={}
	refill(0)
	spare=0
	weapon=0
	history.clear()
	elapsed=0
	best_streak=0
	streak=0
	remaining=match_duration
	warmup=10.0
	kick=0
	cam.fov=75
	hit=0
	hurt=-1
	feed_time=0
	if online_room<0:
		my_team=0
		room_max_players=10
		room_start_ms=0.0
		match_limit=30
		match_duration=300.0
		remaining=300.0
	units[0].team=my_team
	for i in range(1,10): units[i].team=int(i>=5)
	for i in 10:
		units[i].kills=0
		units[i].deaths=0
		spawn(i)
	loading_screen()

func loading_screen():
	clear("loading")
	load_timer=10.0
	$Vista.make_current()
	$Vista.fov=62
	gradient_rect(0,0,1280,220,[Color("050b12e8"),Color("050b1200")],[0.0,1.0],true)
	gradient_rect(0,480,1280,240,[Color("050b1200"),Color("050b12f2")],[0.0,1.0],true)
	panel(40,38,4,18,GOLD)
	label(L("HARİTA YÜKLENİYOR","LOADING MAP"),54,34,15,GOLD)
	label(L("BATTLE ROYALE 1 KM²","BATTLE ROYALE 1 KM²") if br_mode else MAPS[selected].to_upper(),40,58,54)
	label(L("1000m × 1000m Açık Alan • Son Hayatta Kalan Kazanır","1000m × 1000m Open Arena • Last Survivor Wins") if br_mode else (DESCS_EN[selected] if lang=="en" else DESCS[selected]),42,126,16,"cbd5e1")
	var tcol=GOLD if br_mode else (BLUE if my_team==0 else RED)
	panel(42,162,180,28,"081523d8")
	label(L("TEK HAYAT • 20 KİŞİ","LAST STANDING • 20") if br_mode else ("MAVİ TAKIM" if my_team==0 else "KIRMIZI TAKIM"),56,166,14,tcol)
	panel(40,566,1200,92,"071322e4")
	panel(40,566,4,92,GOLD)
	label("TAKTİK İPUCU",60,578,13,GOLD)
	tip_lbl=label(TIPS[0],60,604,17,"e2e8f0")
	tip_lbl.size.x=1150
	load_lbl=label("10 sn  •  HARİTA HAZIRLANIYOR...",880,676,15,"cbd5e1")
	load_lbl.size.x=360
	load_lbl.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	panel(0,710,1280,10,"0a131ee0")
	load_bar=panel(0,710,1,10,GOLD)

func ray(b,origin,end):
	var q=PhysicsRayQueryParameters3D.create(origin,end,3,[b.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q)

func fire(i,origin,dir,w):
	var u=units[i]
	if w==-1:
		u.cd=.42
		u.shield=0
		u.sound.stream=knife_sound
		u.sound.volume_db=-6
		u.sound.play()
		if i==0:
			kick=.11
			if online_room>=0 and ws_peer.get_ready_state()==WebSocketPeer.STATE_OPEN:
				ws_peer.send_text(JSON.stringify({"type":"relay","kind":"fire","ox":origin.x,"oy":origin.y,"oz":origin.z,"dx":dir.x,"dy":dir.y,"dz":dir.z,"w":-1}))
			var kr=ray(u.b,origin,origin+dir*2.7)
			if not kr.is_empty() and kr.collider.has_meta("idx"):
				var kj=kr.collider.get_meta("idx")
				var kv=units[kj]
				if kv.team!=u.team and kv.shield<=0 and kv.hp>0:
					var kh=kr.position.y-kv.b.position.y>1.51
					var kdmg=110 if kh else 65
					kv.hp-=kdmg
					hit=.16
					if online_room>=0 and ws_peer.get_ready_state()==WebSocketPeer.STATE_OPEN:
						for rk in remote_players:
							if int(remote_players[rk])==kj:
								ws_peer.send_text(JSON.stringify({"type":"relay","kind":"hit","target":rk,"dmg":kdmg,"hs":kh,"w":-1,"from_name":player_name}))
								break
					if kv.hp<=0:
						kv.hp=0; kv.dead=3.; kv.kill_lock=2.5; kv.b.hide(); kv.b.collision_layer=0
						kv.deaths+=1; u.kills+=1; scores[u.team]+=1
						history.push_front({"t":elapsed+4.,"killer":NAMES[0],"kt":u.team,"w":-1,"victim":NAMES[kj],"vt":kv.team,"hs":kh})
						if history.size()>3: history.pop_back()
						funds+=400; streak+=1; best_streak=maxi(best_streak,streak)
						if not logged_user.is_empty():
							acc_kills+=1; acc_xp+=25; acc_hits+=1
							if kh: acc_headshots+=1
							acc_best_streak=maxi(acc_best_streak,streak)
		return
	var spec=GUNS[w]
	u.cd=spec[4] if i==0 else maxf(spec[4],.19)*[1.5,1.,.8][difficulty if i>=5 else 1]
	u.flash=.055
	u.shield=0
	var audio=u.sound
	audio.stream=shots[w]
	audio.volume_db=-7 if i==0 else -11
	audio.play()
	if i==0:
		owned[w][0]-=1
		kick=.085
		if online_room>=0 and ws_peer.get_ready_state()==WebSocketPeer.STATE_OPEN:
			ws_peer.send_text(JSON.stringify({"type":"relay","kind":"fire","ox":origin.x,"oy":origin.y,"oz":origin.z,"dx":dir.x,"dy":dir.y,"dz":dir.z,"w":w}))
	else:
		u.mag-=1
		if not u.mag:
			u.mag=spec[3]
			u.cd=spec[6]
		if online_room>=0: return
	for pellet in spec[7]:
		var spread=spec[5]
		if i: spread+=[.072,.042,.022][difficulty if i>=5 else 1]
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): spread*=.52
		var aim=dir+Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))*spread
		var result=ray(u.b,origin,origin+aim*130)
		if result.is_empty() or not result.collider.has_meta("idx"): continue
		var j=result.collider.get_meta("idx")
		var v=units[j]
		if v.team==u.team or v.shield>0 or v.hp<=0: continue
		var hit_y=result.position.y-v.b.position.y
		var head=hit_y>1.51
		var limb=hit_y<0.88
		var hit_dist=origin.distance_to(result.position)
		var falloff=1.0 if w in [7,9] else (clampf(1.0-maxf(0.0,hit_dist-8.0)/22.0,0.35,1.0) if w==4 else clampf(1.0-maxf(0.0,hit_dist-18.0)/75.0,0.55,1.0))
		var zone_mult=1.85 if head else (0.72 if limb else 1.0)
		var dmg=maxi(1,roundi(spec[2]*zone_mult*falloff*(1. if not i else .74)))
		v.hp-=dmg
		if i==0:
			hit=.16
			if not logged_user.is_empty(): acc_hits+=1
			if online_room>=0 and ws_peer.get_ready_state()==WebSocketPeer.STATE_OPEN:
				for rk in remote_players:
					if int(remote_players[rk])==j:
						ws_peer.send_text(JSON.stringify({"type":"relay","kind":"hit","target":rk,"dmg":dmg,"hs":head,"w":w,"from_name":player_name}))
						break
		if j==0:
			if not head and not limb and armor>0:
				var abs_d=mini(armor,roundi(dmg*.45))
				armor-=abs_d
				dmg-=abs_d
				v.hp+=abs_d
			elif head and helmet:
				var red_d=roundi(spec[2]*(1.85-1.15)*falloff*(1. if not i else .74))
				v.hp+=red_d
			hurt=.22
			kick=maxf(kick,.055)
			var incoming=v.b.basis.inverse()*(u.b.position-v.b.position)
			damage_dir=atan2(incoming.x,-incoming.z)
			last_attacker=NAMES[i]+"   /   "+spec[0]
		if v.hp<=0:
			v.hp=0
			v.dead=99999.0 if br_mode else 3.
			v.kill_lock=2.5
			v.b.hide()
			v.b.collision_layer=0
			v.deaths+=1
			u.kills+=1
			if not br_mode: scores[u.team]+=1
			feed=NAMES[i]+"   /   "+spec[0]+"   /   "+NAMES[j]
			feed_time=3.
			history.push_front({"t":elapsed+4.,"killer":NAMES[i],"kt":u.team,"w":w,"victim":NAMES[j],"vt":v.team,"hs":head})
			if history.size()>3: history.pop_back()
			if j==0:
				streak=0
				if not logged_user.is_empty(): acc_deaths+=1
			if i==0:
				funds+=400
				streak+=1
				best_streak=maxi(best_streak,streak)
				if not logged_user.is_empty():
					acc_kills+=1
					acc_xp+=25
					if head: acc_headshots+=1
					if w>=0 and w<acc_guns.size(): acc_guns[w]+=1
					acc_best_streak=maxi(acc_best_streak,streak)
			if j==0: funds+=200
			if scores[u.team]>=match_limit: break

func bot(i,d):
	var u=units[i]
	var b=u.b
	var origin=b.position+Vector3.UP*1.45
	u.scan-=d
	if u.scan<=0:
		u.scan=randf_range(.12,.21)
		var best=55.0 if br_mode else 34.0
		u.target=-1
		for j in br_active_count:
			var v=units[j]
			if v.team==u.team or v.hp<=0: continue
			var p=v.b.position+Vector3.UP*1.22
			if origin.distance_to(p)>=best: continue
			var r=ray(b,origin,p)
			if r.get("collider")==v.b:
				best=origin.distance_to(p)
				u.target=j
	var move=Vector3.ZERO
	if u.target>=0 and units[u.target].hp>0:
		var point=units[u.target].b.position+Vector3.UP*1.27
		b.look_at(Vector3(point.x,b.position.y,point.z))
		if u.cd<=0: fire(i,origin,(point-origin).normalized(),u.weapon)
		if point.distance_to(origin)>17: move=-b.basis.z
	elif br_mode:
		u.plan-=d
		var to_center=Vector3(br_zone_center.x-b.position.x,0,br_zone_center.y-b.position.z)
		if to_center.length()>br_zone_radius*0.78:
			move=to_center.normalized()
			b.look_at(b.position+move)
		else:
			if u.plan<=0:
				u.plan=randf_range(1.5,3.5)
				var ang=randf()*TAU
				u.path=[Vector2i(int(cos(ang)*100),int(sin(ang)*100))]
			if u.path.size()>0:
				var dir_v=Vector3(float(u.path[0].x),0,float(u.path[0].y)).normalized()
				move=dir_v
				b.look_at(b.position+move)
	else:
		u.plan-=d
		if u.plan<=0 or u.path.is_empty():
			u.plan=randf_range(1.1,1.9)
			var goal=Vector3(0,0,[-15,16,6,-6,16][i%5])
			if abs(b.position.x)<7 or elapsed>15:
				var best=INF
				for v in units:
					if v.team!=u.team and v.hp>0 and b.position.distance_to(v.b.position)<best:
						best=b.position.distance_to(v.b.position)
						goal=v.b.position
			u.path=grid.get_id_path(nearest(b.position),nearest(goal))
		while u.path.size():
			var a=u.path[0]
			var delta=Vector3(a.x*.5,b.position.y,a.y*.5)-b.position
			if delta.length()>.24:
				move=delta.normalized()
				b.look_at(b.position+move)
				break
			u.path.pop_front()
	for other in units:
		if other.b==b or other.hp<=0: continue
		var gap=b.position-other.b.position
		gap.y=0
		if gap.length()<.91:
			move+=gap.normalized()*(.91-gap.length())*1.6
	b.velocity=move.limit_length()*4.3+Vector3.DOWN*3
	b.move_and_slide()
	u.step_cd-=d
	if move.length()>.25 and u.step_cd<=0.0:
		u.step_cd=.44
		u.step_a.stream=step_sound
		u.step_a.volume_db=-10
		u.step_a.pitch_scale=randf_range(.9,1.1)
		u.step_a.play()
	for j in 2: u.legs[j].rotation.x=(1-2*j)*sin(elapsed*12)*.58*move.length()
	u.rifle.get_node("Flash").visible=u.flash>0
	u.rifle.rotation.x=u.flash*2

func clear(next):
	for u in units:
		u.sound.stop()
		u.sound.stream=null
	mode=next
	for n in $UI.get_children():
		$UI.remove_child(n)
		n.queue_free()
	hud={}
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if next=="play" else Input.MOUSE_MODE_VISIBLE

func panel(x,y,w,h,color=DARK):
	var p=ColorRect.new()
	p.color=Color(color)
	p.position=Vector2(x,y)
	p.size=Vector2(w,h)
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	$UI.add_child(p)
	return p

func label(txt,x,y,size=20,color="ffffff"):
	var l=Label.new()
	l.text=txt
	l.position=Vector2(x,y)
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color(color))
	l.add_theme_color_override("font_outline_color",Color("08101a"))
	l.add_theme_constant_override("outline_size",3)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	$UI.add_child(l)
	return l

func button(txt,x,y,w,h,action,accent=false):
	var b=Button.new()
	b.position=Vector2(x,y)
	b.size=Vector2(w,h)
	b.text=txt
	b.add_theme_color_override("font_disabled_color",Color("acbdcc"))
	b.add_theme_font_size_override("font_size",18)
	for state in ["normal","hover","pressed","focus"]:
		var style=StyleBoxFlat.new()
		style.bg_color=Color(("e79a28" if accent else "1d3449") if state=="normal" else ("ffbc46" if accent else "295c79"))
		style.set_corner_radius_all(3)
		b.add_theme_stylebox_override(state,style)
		b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Color("08131f" if accent else "ffffff"))
	b.pressed.connect(action)
	$UI.add_child(b)
	return b

const MAPS=["Rıhtım","Eski Çarşı","Makas","Rafineri","Kızıl Geçit","Kar Hattı","Botanik"]
const DESCS=["Konteynerler ve kıyı depoları","Dar sokaklar ve pazar tezgâhları","Vagonlar arasında uzun görüş hatları","Yakıt tankları ve boru hatları","Taş kemerler ve avlular","Dağ istasyonu ve ahşap kulübeler","Çitler, palmiyeler ve orta havuz"]
const DESCS_EN=["Containers and coastal warehouses","Narrow streets and market stalls","Long sightlines between railcars","Fuel tanks and pipelines","Stone arches and courtyards","Mountain station and wooden cabins","Fences, palms and central pool"]

func L(tr_txt:String, en_txt:String)->String:
	return en_txt if lang=="en" else tr_txt
var selected=0
var quality=1
var volume=70
var zoom=75
var cfg=ConfigFile.new()
var history=[]
var board
var tab_rows=[]
var last_attacker=""
var streak=0
var best_streak=0
var damage_dir=0.
const Radar=preload("res://radar.gd")

func load_settings():
	cfg.load("user://rihtim.cfg")
	volume=clampi(cfg.get_value("settings","volume",70),0,100)
	zoom=clampi(cfg.get_value("settings","zoom",75),65,95)
	sensitivity=clampf(cfg.get_value("settings","mouse",.0025),.001,.006)
	difficulty=clampi(cfg.get_value("settings","level",1),0,2)
	quality=clampi(cfg.get_value("settings","quality",1),0,2)
	ch_color=clampi(cfg.get_value("crosshair","color",0),0,4)
	ch_len=clampi(cfg.get_value("crosshair","len",9),4,20)
	ch_thick=clampi(cfg.get_value("crosshair","thick",3),1,6)
	ch_gap=clampi(cfg.get_value("crosshair","gap",7),2,18)
	ch_dot=bool(cfg.get_value("crosshair","dot",true))
	lang=str(cfg.get_value("settings","lang","tr"))
	if lang!="en": lang="tr"
	menu_music_enabled=bool(cfg.get_value("settings","menu_music",true))
	accounts.load("user://accounts.cfg")
	logged_user=str(cfg.get_value("profile","logged_user","")).strip_edges().to_lower()
	if not logged_user.is_empty() and accounts.has_section(logged_user):
		load_account(logged_user)
	else:
		logged_user=""
		player_name=str(cfg.get_value("profile","name","SEN")).strip_edges().left(16)
		if player_name.is_empty(): player_name="SEN"
		NAMES[0]=player_name
		fav_weapon=clampi(cfg.get_value("profile","weapon",0),0,GUNS.size()-1)
	apply_settings()

func apply_settings():
	var env=$Port/World.environment
	env.ssr_enabled=quality>0
	env.ssao_enabled=quality==2
	$Port/Sun.shadow_enabled=quality!=0
	get_viewport().msaa_3d=Viewport.MSAA_2X if quality==2 else Viewport.MSAA_DISABLED
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.00001,volume*.01)))
	cfg.set_value("settings","volume",volume)
	cfg.set_value("settings","zoom",zoom)
	cfg.set_value("settings","lang",lang)
	cfg.set_value("settings","menu_music",menu_music_enabled)
	update_bgm()
	cfg.set_value("settings","level",difficulty)
	cfg.set_value("settings","quality",quality)
	cfg.set_value("settings","mouse",sensitivity)
	cfg.set_value("crosshair","color",ch_color)
	cfg.set_value("crosshair","len",ch_len)
	cfg.set_value("crosshair","thick",ch_thick)
	cfg.set_value("crosshair","gap",ch_gap)
	cfg.set_value("crosshair","dot",ch_dot)
	cfg.set_value("profile","name",player_name)
	cfg.set_value("profile","weapon",fav_weapon)
	cfg.set_value("profile","logged_user",logged_user)
	cfg.save("user://rihtim.cfg")
	save_account()

func load_account(key):
	player_name=str(accounts.get_value(key,"name",key))
	NAMES[0]=player_name
	fav_weapon=clampi(accounts.get_value(key,"weapon",0),0,GUNS.size()-1)
	acc_kills=int(accounts.get_value(key,"kills",0))
	acc_deaths=int(accounts.get_value(key,"deaths",0))
	acc_matches=int(accounts.get_value(key,"matches",0))
	acc_wins=int(accounts.get_value(key,"wins",0))
	acc_xp=int(accounts.get_value(key,"xp",0))
	acc_playtime=float(accounts.get_value(key,"playtime",0.0))
	acc_headshots=int(accounts.get_value(key,"headshots",0))
	acc_hits=int(accounts.get_value(key,"hits",0))
	acc_best_streak=int(accounts.get_value(key,"best_streak",0))
	var sm=accounts.get_value(key,"maps",[0,0,0,0,0,0,0])
	acc_maps=sm if typeof(sm)==TYPE_ARRAY and sm.size()==7 else [0,0,0,0,0,0,0]
	var sg=accounts.get_value(key,"guns",[0,0,0,0,0,0,0,0,0,0,0,0])
	acc_guns=sg if typeof(sg)==TYPE_ARRAY and sg.size()==12 else [0,0,0,0,0,0,0,0,0,0,0,0]

func save_account():
	if logged_user.is_empty(): return
	accounts.set_value(logged_user,"name",player_name)
	accounts.set_value(logged_user,"weapon",fav_weapon)
	accounts.set_value(logged_user,"kills",acc_kills)
	accounts.set_value(logged_user,"deaths",acc_deaths)
	accounts.set_value(logged_user,"matches",acc_matches)
	accounts.set_value(logged_user,"wins",acc_wins)
	accounts.set_value(logged_user,"xp",acc_xp)
	accounts.set_value(logged_user,"playtime",acc_playtime)
	accounts.set_value(logged_user,"headshots",acc_headshots)
	accounts.set_value(logged_user,"hits",acc_hits)
	accounts.set_value(logged_user,"best_streak",acc_best_streak)
	accounts.set_value(logged_user,"maps",acc_maps)
	accounts.set_value(logged_user,"guns",acc_guns)
	accounts.save("user://accounts.cfg")
	sync_stats_remote()

func setup_network():
	api_req=HTTPRequest.new()
	api_req.timeout=5.0
	add_child(api_req)
	api_req.request_completed.connect(_on_api_done)
	stats_req=HTTPRequest.new()
	stats_req.timeout=5.0
	add_child(stats_req)
	servers_req=HTTPRequest.new()
	servers_req.timeout=4.0
	add_child(servers_req)
	servers_req.request_completed.connect(_on_servers_done)
	room_req=HTTPRequest.new()
	room_req.timeout=5.0
	add_child(room_req)
	room_req.request_completed.connect(_on_room_done)
	report_req=HTTPRequest.new()
	report_req.timeout=5.0
	add_child(report_req)
	roster_req=HTTPRequest.new()
	roster_req.timeout=4.0
	add_child(roster_req)
	roster_req.request_completed.connect(_on_roster_done)
	updates_req=HTTPRequest.new()
	updates_req.timeout=4.0
	add_child(updates_req)
	updates_req.request_completed.connect(_on_updates_done)
	br_req=HTTPRequest.new()
	br_req.timeout=5.0
	add_child(br_req)
	br_req.request_completed.connect(_on_br_done)
	fetch_updates()
	notify_layer=CanvasLayer.new()
	notify_layer.layer=100
	add_child(notify_layer)
	setup_voice()
	if not logged_user.is_empty(): ws_connect()

func setup_bgm():
	bgm_player=AudioStreamPlayer.new()
	bgm_player.volume_db=-10.0
	add_child(bgm_player)
	var st=load("res://ark plan müzik/Gece-Nobeti.wav")
	if st:
		bgm_player.stream=st
		bgm_player.finished.connect(func():
			if menu_music_enabled and mode in ["menu","online","info"]:
				bgm_player.play()
		)
	update_bgm()

func update_bgm():
	if not is_instance_valid(bgm_player) or not bgm_player.stream: return
	if menu_music_enabled and mode in ["menu","online","info"]:
		if not bgm_player.playing: bgm_player.play()
	else:
		if bgm_player.playing: bgm_player.stop()

func setup_voice():
	var bus_idx=AudioServer.bus_count
	AudioServer.add_bus(bus_idx)
	AudioServer.set_bus_name(bus_idx,"MicBus")
	AudioServer.set_bus_mute(bus_idx,true)
	mic_capture=AudioEffectCapture.new()
	mic_capture.buffer_length=0.5
	AudioServer.add_bus_effect(bus_idx,mic_capture)
	mic_player=AudioStreamPlayer.new()
	mic_player.stream=AudioStreamMicrophone.new()
	mic_player.bus="MicBus"
	add_child(mic_player)

func fetch_updates():
	if not is_instance_valid(updates_req): return
	updates_req.cancel_request()
	updates_req.request(server_url+"/api/updates")

func _on_updates_done(result,code,_h,body):
	if result!=HTTPRequest.RESULT_SUCCESS or code!=200: return
	var data=JSON.parse_string(body.get_string_from_utf8())
	if not (data is Dictionary): return
	if data.get("updates") is Array and data.updates.size()>=2:
		menu_updates=data.updates
	if data.get("config") is Dictionary:
		var cfg=data.config
		online_enabled=bool(cfg.get("onlineEnabled",true))
		online_close_reason=str(cfg.get("closeReason",""))
		online_open_at=str(cfg.get("openAt",""))
		latest_version=str(cfg.get("latestVersion",GAME_VERSION))
		update_url=str(cfg.get("updateUrl",""))
		force_update=bool(cfg.get("forceUpdate",false))
		if cfg.get("enabledMaps") is Array:
			enabled_maps=[]
			for m in cfg.enabledMaps: enabled_maps.append(int(m))
			if not (selected in enabled_maps) and enabled_maps.size()>0: selected=int(enabled_maps[0])
			if not (room_map in enabled_maps) and enabled_maps.size()>0: room_map=int(enabled_maps[0])
	if mode=="menu": menu()
	elif mode=="online": online_menu(false)
	if manual_update_check:
		manual_update_check=false
		if latest_version==GAME_VERSION or latest_version.is_empty():
			show_banner(L("GÜNCELLEME KONTROLÜ","UPDATE CHECK"),L("Oyununuz güncel! (v%s)","Your game is up to date! (v%s)")%GAME_VERSION)

func toggle_voice():
	voice_on=not voice_on
	if is_instance_valid(mic_player):
		if voice_on:
			if mic_capture: mic_capture.clear_buffer()
			mic_player.play()
		else:
			mic_player.stop()

func play_voice(from_id,b64,rate):
	if b64.is_empty(): return
	var raw=Marshalls.base64_to_raw(b64)
	if raw.size()<4: return
	if not voice_players.has(from_id):
		var vp=AudioStreamPlayer.new()
		var gen=AudioStreamGenerator.new()
		gen.mix_rate=clampi(int(rate),8000,48000)
		gen.buffer_length=0.5
		vp.stream=gen
		vp.volume_db=4.0
		add_child(vp)
		vp.play()
		voice_players[from_id]=vp
	var p:AudioStreamPlayer=voice_players[from_id]
	if not p.playing: p.play()
	var pb=p.get_stream_playback() as AudioStreamGeneratorPlayback
	if not pb: return
	var n=raw.size()/2
	if not pb.can_push_buffer(n): return
	var frames=PackedVector2Array()
	frames.resize(n)
	for k in n:
		var s=float(raw.decode_s16(k*2))/32767.0
		frames[k]=Vector2(s,s)
	pb.push_buffer(frames)

func ws_connect(server_id=-1):
	var uid=logged_user if not logged_user.is_empty() else ("misafir_%d"%(randi()%9000+1000) if server_id>=0 else "")
	if uid.is_empty(): return
	my_ws_uid=uid
	ws_peer.close()
	var ws_url=server_url.replace("https://","wss://").replace("http://","ws://")
	var tparam=my_team if server_id>=0 else -1
	ws_peer.connect_to_url("%s/?user=%s&name=%s&server=%d&team=%d"%[ws_url,uid.uri_encode(),player_name.uri_encode(),server_id,tparam])

func fetch_roster(room_id):
	if not is_instance_valid(roster_req): return
	roster_req.cancel_request()
	roster_req.request("%s/api/rooms/%d/roster"%[server_url,room_id])

func _on_roster_done(result,code,_headers,body):
	if result!=HTTPRequest.RESULT_SUCCESS or code!=200: return
	var data=JSON.parse_string(body.get_string_from_utf8())
	if typeof(data)!=TYPE_DICTIONARY: return
	room_roster=data
	if mode=="team_select": choose_team_menu(pending_room,false)

func fetch_servers():
	if not is_instance_valid(servers_req): return
	servers_req.cancel_request()
	servers_req.request(server_url+"/api/servers")

func _on_servers_done(result,code,_headers,body):
	if result!=HTTPRequest.RESULT_SUCCESS or code!=200: return
	var data=JSON.parse_string(body.get_string_from_utf8())
	if typeof(data)!=TYPE_DICTIONARY or not data.has("servers"): return
	var arr=data.get("servers",[])
	if arr.size()>=1:
		live_servers=arr
		if mode=="online": online_menu(false)

func _on_room_done(result,code,_headers,body):
	if result!=HTTPRequest.RESULT_SUCCESS or code>=400:
		var err="Oda açılamadı / bulunamadı."
		var d=JSON.parse_string(body.get_string_from_utf8())
		if typeof(d)==TYPE_DICTIONARY and d.has("error"): err=str(d.error)
		online_status=err
		online_menu(false)
		return
	var data=JSON.parse_string(body.get_string_from_utf8())
	if typeof(data)!=TYPE_DICTIONARY or not data.has("room"): return
	var rm=data.room
	choose_team_menu(rm)

func sync_stats_remote():
	if logged_user.is_empty() or not is_instance_valid(stats_req): return
	stats_req.cancel_request()
	var body=JSON.stringify({"username":logged_user,"kills":acc_kills,"deaths":acc_deaths,"matches":acc_matches,"wins":acc_wins,"xp":acc_xp,"weapon":fav_weapon})
	stats_req.request(server_url+"/api/stats",["Content-Type: application/json"],HTTPClient.METHOD_POST,body)

func show_banner(title,msg,is_danger=false):
	if not is_instance_valid(notify_layer): return
	for c in notify_layer.get_children(): c.queue_free()
	var box=ColorRect.new()
	box.color=Color("2a0b0ef2" if is_danger else "0a1929f2")
	box.position=Vector2(830,68)
	box.size=Vector2(420,82)
	box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	notify_layer.add_child(box)
	var bar=ColorRect.new()
	bar.color=Color(RED if is_danger else GOLD)
	bar.size=Vector2(4,82)
	box.add_child(bar)
	var t=Label.new()
	t.text=title
	t.position=Vector2(16,10)
	t.add_theme_font_size_override("font_size",15)
	t.add_theme_color_override("font_color",Color(RED if is_danger else GOLD))
	box.add_child(t)
	var m=Label.new()
	m.text=msg
	m.position=Vector2(16,34)
	m.size=Vector2(390,42)
	m.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	m.add_theme_font_size_override("font_size",14)
	m.add_theme_color_override("font_color",Color("ffffff"))
	box.add_child(m)
	banner_timer=6.0

func force_ban(reason):
	ws_peer.close()
	logged_user=""
	player_name="SEN"
	NAMES[0]="SEN"
	auth_msg="HESABINIZ BANLANDI: "+str(reason)
	apply_settings()
	show_banner("HESAP BANLANDI",str(reason),true)
	if mode=="play": Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	profile()

func account_level():
	return 1+int(acc_xp/250)

func account_kd():
	return float(acc_kills)/maxf(1.0,float(acc_deaths))

func choose(i):
	if i!=selected:
		var scene=load("res://Maps/M%d.tscn"%i if i else "res://Port/Rihtim.tscn")
		if not scene: return
		selected=i
		$Port.free()
		var level=scene.instantiate()
		level.name="Port"
		add_child(level)
		grid=AStarGrid2D.new()
		routes()
		apply_settings()
	for j in 10: spawn(j)
	menu()

func mapview(x,y,large):
	var radar=Radar.new()
	$UI.add_child(radar)
	radar.position=Vector2(x,y)
	radar.setup(self,large)
	return radar

func gradient_rect(x,y,w,h,colors,offsets,vertical=false):
	var g=Gradient.new()
	g.colors=PackedColorArray(colors)
	g.offsets=PackedFloat32Array(offsets)
	var tex=GradientTexture2D.new()
	tex.gradient=g
	tex.width=64
	tex.height=64
	tex.fill_from=Vector2.ZERO
	tex.fill_to=Vector2(0,1) if vertical else Vector2(1,0)
	var r=TextureRect.new()
	r.texture=tex
	r.position=Vector2(x,y)
	r.size=Vector2(w,h)
	r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode=TextureRect.STRETCH_SCALE
	r.mouse_filter=Control.MOUSE_FILTER_IGNORE
	$UI.add_child(r)
	return r

func menu_icon(kind,x,y,sz,col,parent=$UI):
	var c=Control.new()
	c.position=Vector2(x,y)
	c.size=Vector2(sz,sz)
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var m=sz*.5
		var color=Color(col)
		match kind:
			"anchor":
				c.draw_arc(Vector2(m,sz*.21),sz*.11,0,TAU,20,color,2.2,true)
				c.draw_line(Vector2(m,sz*.32),Vector2(m,sz*.86),color,2.6,true)
				c.draw_line(Vector2(sz*.26,sz*.44),Vector2(sz*.74,sz*.44),color,2.4,true)
				c.draw_arc(Vector2(m,sz*.56),sz*.31,0.22,PI-0.22,24,color,2.8,true)
				c.draw_line(Vector2(sz*.16,sz*.64),Vector2(sz*.24,sz*.54),color,2.4,true)
				c.draw_line(Vector2(sz*.84,sz*.64),Vector2(sz*.76,sz*.54),color,2.4,true)
			"gear":
				c.draw_arc(Vector2(m,m),sz*.22,0,TAU,20,color,1.8,true)
				for k in 8:
					var a=k*TAU/8.0
					var d=Vector2(cos(a),sin(a))
					c.draw_line(Vector2(m,m)+d*(sz*.28),Vector2(m,m)+d*(sz*.42),color,2.4,true)
			"power":
				c.draw_arc(Vector2(m,m+1),sz*.33,-PI*.32,PI*1.32,24,color,1.8,true)
				c.draw_line(Vector2(m,sz*.14),Vector2(m,m),color,2.0,true)
			"dot":
				c.draw_circle(Vector2(m,m),sz*.48,Color(col.substr(0,6)+"44"))
				c.draw_circle(Vector2(m,m),sz*.28,color)
			"check":
				c.draw_polyline(PackedVector2Array([Vector2(sz*.18,sz*.52),Vector2(sz*.42,sz*.76),Vector2(sz*.84,sz*.26)]),color,2.6,true)
			"user":
				c.draw_arc(Vector2(m,sz*.32),sz*.18,0,TAU,20,color,1.8,true)
				c.draw_arc(Vector2(m,sz*.84),sz*.34,PI*1.12,PI*1.88,20,color,1.8,true)
			"globe":
				c.draw_arc(Vector2(m,m),sz*.38,0,TAU,24,color,1.7,true)
				c.draw_line(Vector2(m-sz*.38,m),Vector2(m+sz*.38,m),color,1.5,true)
				c.draw_line(Vector2(m,m-sz*.38),Vector2(m,m+sz*.38),color,1.5,true)
				c.draw_arc(Vector2(m,m),sz*.22,-PI*.5,PI*.5,16,color,1.4,true)
				c.draw_arc(Vector2(m,m),sz*.22,PI*.5,PI*1.5,16,color,1.4,true)
			"shield":
				var pts=PackedVector2Array([Vector2(m,sz*.1),Vector2(sz*.86,sz*.24),Vector2(sz*.8,sz*.64),Vector2(m,sz*.92),Vector2(sz*.2,sz*.64),Vector2(sz*.14,sz*.24)])
				c.draw_colored_polygon(pts,Color(col.substr(0,6)+"33"))
				pts.append(pts[0])
				c.draw_polyline(pts,color,2.0,true)
			"download":
				c.draw_line(Vector2(m,sz*.16),Vector2(m,sz*.64),color,2.0,true)
				c.draw_polyline(PackedVector2Array([Vector2(sz*.3,sz*.48),Vector2(m,sz*.68),Vector2(sz*.7,sz*.48)]),color,2.0,true)
				c.draw_polyline(PackedVector2Array([Vector2(sz*.2,sz*.72),Vector2(sz*.2,sz*.84),Vector2(sz*.8,sz*.84),Vector2(sz*.8,sz*.72)]),color,2.0,true)
			"users":
				c.draw_circle(Vector2(sz*.38,sz*.34),sz*.13,color)
				c.draw_arc(Vector2(sz*.38,sz*.82),sz*.26,PI*1.1,PI*1.9,14,color,1.8,true)
				c.draw_circle(Vector2(sz*.68,sz*.38),sz*.1,color)
				c.draw_arc(Vector2(sz*.68,sz*.82),sz*.2,PI*1.2,PI*1.9,12,color,1.6,true)
			"crosshair":
				c.draw_arc(Vector2(m,m),sz*.3,0,TAU,20,color,1.6,true)
				c.draw_line(Vector2(m,sz*.08),Vector2(m,sz*.32),color,1.6)
				c.draw_line(Vector2(m,sz*.68),Vector2(m,sz*.92),color,1.6)
				c.draw_line(Vector2(sz*.08,m),Vector2(sz*.32,m),color,1.6)
				c.draw_line(Vector2(sz*.68,m),Vector2(sz*.92,m),color,1.6)
			"clock":
				c.draw_arc(Vector2(m,m),sz*.38,0,TAU,20,color,1.6,true)
				c.draw_line(Vector2(m,m),Vector2(m,sz*.26),color,1.6)
				c.draw_line(Vector2(m,m),Vector2(sz*.72,m),color,1.6)
			"keyboard":
				c.draw_rect(Rect2(sz*.1,sz*.26,sz*.8,sz*.48),color,false,1.6)
				for kx in 4: c.draw_rect(Rect2(sz*(.2+kx*.16),sz*.38,sz*.1,sz*.09),color)
				c.draw_rect(Rect2(sz*.28,sz*.56,sz*.44,sz*.08),color)
	)
	parent.add_child(c)
	return c

func ghost_button(txt,x,y,w,h,action,icon_kind=""):
	var b=Button.new()
	b.position=Vector2(x,y)
	b.size=Vector2(w,h)
	b.text=txt
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT if icon_kind else HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_size_override("font_size",16)
	for state in ["normal","hover","pressed","focus"]:
		var style=StyleBoxFlat.new()
		style.bg_color=Color("00000000" if state in ["normal","focus"] else ("ffffff18" if state=="hover" else "ffffff28"))
		style.set_corner_radius_all(4)
		if icon_kind: style.content_margin_left=36
		b.add_theme_stylebox_override(state,style)
		b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Color("e2e8f0" if state=="normal" else "ffffff"))
	b.pressed.connect(action)
	$UI.add_child(b)
	if icon_kind: menu_icon(icon_kind,12,(h-18)*.5,18,"e2e8f0",b)
	return b

func load_tex(path):
	if ResourceLoader.exists(path):
		var res=load(path)
		if res is Texture2D: return res
	var abs_path=ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var img=Image.load_from_file(abs_path)
		if img and not img.is_empty(): return ImageTexture.create_from_image(img)
	return null

func load_map_thumb(i):
	return load_tex("res://ui/maps/map_%d.png"%i)

func map_card(i,x,y,w,h):
	var is_open=i in enabled_maps
	var active=i==selected and is_open
	var b=Button.new()
	b.position=Vector2(x,y)
	b.size=Vector2(w,h)
	b.clip_contents=true
	b.disabled=not is_open
	for state in ["normal","hover","pressed","focus","disabled"]:
		var style=StyleBoxFlat.new()
		style.bg_color=Color("101c28")
		style.set_corner_radius_all(3)
		b.add_theme_stylebox_override(state,style)
	if is_open: b.pressed.connect(choose.bind(i))
	$UI.add_child(b)
	var tex=load_map_thumb(i)
	if tex:
		var tr=TextureRect.new()
		tr.texture=tex
		tr.size=Vector2(w,h)
		tr.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.mouse_filter=Control.MOUSE_FILTER_IGNORE
		if not is_open: tr.modulate=Color(0.35,0.35,0.4,0.65)
		b.add_child(tr)
	var g=Gradient.new()
	g.colors=PackedColorArray([Color("050b1200"),Color("050b12e8")])
	g.offsets=PackedFloat32Array([0.35,1.0])
	var gt=GradientTexture2D.new()
	gt.gradient=g
	gt.width=16
	gt.height=32
	gt.fill_from=Vector2.ZERO
	gt.fill_to=Vector2(0,1)
	var ov=TextureRect.new()
	ov.texture=gt
	ov.size=Vector2(w,h)
	ov.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	ov.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.add_child(ov)
	var title=Label.new()
	title.text=MAPS[i]
	title.position=Vector2(10,h-27)
	title.add_theme_font_size_override("font_size",15)
	if not is_open:
		var closed_lbl=label(L("KAPALI","CLOSED"),0,0,11,"ff5945")
		closed_lbl.reparent(b,false)
		closed_lbl.position=Vector2(w-56,6)
	title.add_theme_color_override("font_color",Color("ffffff"))
	title.add_theme_color_override("font_outline_color",Color("050b12"))
	title.add_theme_constant_override("outline_size",3)
	title.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.add_child(title)
	var frame=Control.new()
	frame.size=Vector2(w,h)
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.draw.connect(func():
		frame.draw_rect(Rect2(Vector2.ZERO,Vector2(w,h)),Color("22d3ee" if active else "ffffff40"),false,2.5 if active else 1.0)
	)
	b.add_child(frame)
	if active:
		var cb=panel(0,0,22,22,"22d3ee")
		cb.reparent(b,false)
		cb.position=Vector2(w-24,2)
		menu_icon("check",w-22,4,18,"06101a",b)

func splash():
	clear("splash")
	splash_progress=0.0
	var sw=Vector2i(760,428)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
	DisplayServer.window_set_size(sw)
	var scr=DisplayServer.screen_get_usable_rect()
	DisplayServer.window_set_position(scr.position+(scr.size-sw)/2)
	var tex=load_tex("res://ui/splash.png")
	if tex:
		var bg=TextureRect.new()
		bg.texture=tex
		bg.size=Vector2(1280,720)
		bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
		$UI.add_child(bg)
	gradient_rect(0,440,1280,280,[Color("050b1200"),Color("050b12f0")],[0.0,1.0],true)
	ghost_button("✕",1222,12,46,46,get_tree().quit)
	var badge=Control.new()
	badge.position=Vector2(44,562)
	badge.size=Vector2(98,98)
	badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	badge.draw.connect(func():
		var c=Vector2(49,49)
		var pts=PackedVector2Array()
		var inner=PackedVector2Array()
		for k in 6:
			var a=k*TAU/6.0-PI/2.0
			pts.append(c+Vector2(cos(a),sin(a))*44)
			inner.append(c+Vector2(cos(a),sin(a))*36)
		badge.draw_colored_polygon(pts,Color("0c1826"))
		pts.append(pts[0])
		badge.draw_polyline(pts,Color("38bdf8"),3.5,true)
		badge.draw_colored_polygon(inner,Color("16354d"))
		badge.draw_circle(c+Vector2(0,-2),14,Color("e2e8f0"))
		badge.draw_circle(c+Vector2(0,-4),5,Color("0c1826"))
		badge.draw_arc(c+Vector2(0,4),7,0.2,PI-0.2,12,Color("0c1826"),2.5,true)
	)
	$UI.add_child(badge)
	label("ANTI-CHEAT KORUMASI",154,590,16,"38bdf8")
	label("OMIXGUARD  •  AKTİF",154,616,12,"94a3b8")
	var title=label("RIHTIM",0,562,74,"f5b82e")
	title.size.x=1280
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size",10)
	splash_status=label("ANTI-CHEAT KORUMASI BAŞLATILIYOR...   0%",780,636,19,"e2e8f0")
	splash_status.size.x=464
	splash_status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	panel(0,708,1280,12,"0a131ee0")
	splash_bar=panel(0,708,1,12,"38bdf8")

func finish_splash():
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,false)
	if cfg.get_value("settings","fullscreen",false):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		var wsize=Vector2i(1152,648)
		DisplayServer.window_set_size(wsize)
		var scr=DisplayServer.screen_get_usable_rect()
		DisplayServer.window_set_position(scr.position+(scr.size-wsize)/2)
	menu()

func menu():
	br_mode=false
	br_active_count=10
	br_room_id=-1
	if $Port.has_meta("is_br"):
		var s=selected
		selected=-1
		load_map_only(s)
	if online_room>=0:
		online_room=-1
		room_max_players=10
		room_start_ms=0.0
		my_team=0
		invite_code=""
		remote_players.clear()
		remote_targets.clear()
		if not logged_user.is_empty(): ws_connect(-1)
		else: ws_peer.close()
	reset_trolls()
	clear("menu")
	update_bgm()
	$Vista.make_current()
	$Vista.fov=61
	gradient_rect(0,0,580,720,[Color("060d17ea"),Color("060d17b8"),Color("060d1700")],[0.0,0.45,1.0],false)
	gradient_rect(0,0,1280,104,[Color("060d17e0"),Color("060d1700")],[0.0,1.0],true)
	gradient_rect(0,488,1280,232,[Color("060d1700"),Color("060d17eb"),Color("060d17f8")],[0.0,0.3,1.0],true)
	menu_icon("anchor",32,16,28,"f5a623")
	label("RIHTIM",68,12,30)
	panel(190,21,1,22,"ffffff40")
	label("v"+GAME_VERSION,206,22,13,"c2d1de")
	var has_upd=latest_version!=GAME_VERSION and not latest_version.is_empty()
	var on_upd_btn=func():
		update_dismissed=false
		manual_update_check=true
		fetch_updates()
	if has_upd:
		var ub=button(L("Güncelle !","Update !"),476,14,122,38,on_upd_btn,true)
		ub.add_theme_font_size_override("font_size",15)
	else:
		ghost_button(L("Güncelle","Update"),476,14,122,38,on_upd_btn,"download")
	panel(603,21,1,22,"ffffff40")
	var lb=ghost_button(("EN ⌄" if lang=="en" else "TR ⌄"),610,14,90,38,func():
		lang_menu_open=not lang_menu_open
		menu()
	,"flag")
	draw_flag(lang,620,25,22,15)
	panel(704,21,1,22,"ffffff40")
	ghost_button(L("Online Oyna","Play Online"),712,14,148,38,online_menu,"globe")
	panel(864,21,1,22,"ffffff40")
	ghost_button(player_name if player_name!="SEN" else L("Profil","Profile"),872,14,132,38,profile,"user")
	panel(1008,21,1,22,"ffffff40")
	ghost_button(L("Ayarlar","Settings"),1016,14,112,38,settings,"gear")
	panel(1134,21,1,22,"ffffff40")
	ghost_button(L("Çıkış","Quit"),1144,14,104,38,get_tree().quit,"power")
	label("///",36,105,16,"22d3ee")
	label(L("TAKIM ÖLÜM MAÇI","TEAM DEATHMATCH"),64,106,15,"22d3ee")
	label(MAPS[selected].to_upper(),34,128,56)
	label(DESCS_EN[selected] if lang=="en" else DESCS[selected],36,200,15,"cbd5e1")
	mapview(36,236,true)
	menu_icon("users",36,412,18,"94a3b8")
	label(L("5'e 5","5v5"),60,410,16,"e2e8f0")
	panel(114,413,1,16,"ffffff33")
	menu_icon("crosshair",126,412,18,"94a3b8")
	label(L("30 eleme","30 kills"),150,410,16,"e2e8f0")
	panel(236,413,1,16,"ffffff33")
	menu_icon("clock",248,412,18,"94a3b8")
	label("05:00",272,410,16,"e2e8f0")
	for i in 7:
		map_card(i,32+i*175,534,165,96)
	if not logged_user.is_empty():
		menu_icon("dot",32,669,14,"4ade80")
		label("ONLINE",52,667,13,"4ade80")
		panel(114,668,1,16,"ffffff33")
		label(player_name.to_upper(),126,667,13,"e2e8f0")
	else:
		menu_icon("dot",32,669,14,"ef4444")
		label(L("ÇEVRİMDIŞI","OFFLINE"),52,667,13,"e2e8f0")
		panel(136,668,1,16,"ffffff33")
		label(L("Üye girişi yapılmadı","Not signed in"),148,667,13,"94a3b8")
	panel(326,665,1,22,"ffffff26")
	menu_icon("users",340,667,18,"94a3b8")
	label(L("Rakipler","Bots"),364,665,15,"cbd5e1")
	var diff_btn=button([L("Kolay   ⌄","Easy   ⌄"),L("Normal   ⌄","Normal   ⌄"),L("Zor   ⌄","Hard   ⌄")][difficulty],426,658,112,36,cycle)
	diff_btn.add_theme_font_size_override("font_size",15)
	panel(544,665,1,22,"ffffff26")
	ghost_button(L("Kontroller","Controls"),552,656,128,40,controls,"keyboard")
	var br_btn=button(L("BATTLE ROYALE OYNA","PLAY BATTLE ROYALE"),690,652,256,50,br_matchmaking_menu)
	br_btn.add_theme_font_size_override("font_size",15)
	button(L("MAÇA BAŞLA   »","START MATCH   »"),958,652,290,50,start,true)
	for ui in 2:
		var u=menu_updates[ui] if ui<menu_updates.size() else {}
		var u_col=str(u.get("col",GOLD if ui==0 else "22d3ee"))
		var u_tag=str(u.get("tag",""))
		var u_title=str(u.get("title",""))
		var u_foot=str(u.get("foot",""))
		var u_items=u.get("items",[])
		var ux=736+ui*260
		var uy=108
		var uw=252
		var uh=314
		var card=panel(ux,uy,uw,uh,"06101cd8")
		var fr=Control.new()
		fr.size=Vector2(uw,uh)
		fr.mouse_filter=Control.MOUSE_FILTER_IGNORE
		fr.draw.connect(func(): fr.draw_rect(Rect2(Vector2.ZERO,Vector2(uw,uh)),Color("ffffff24"),false,1.0))
		card.add_child(fr)
		panel(ux,uy,uw,3,u_col)
		var tg=label("///  "+u_tag,ux+16,uy+16,11,u_col)
		tg.custom_minimum_size=Vector2(uw-32,0)
		tg.size=Vector2(uw-32,18)
		tg.clip_text=true
		var tl=label(u_title,ux+16,uy+36,17,"ffffff")
		tl.custom_minimum_size=Vector2(uw-32,0)
		tl.size=Vector2(uw-32,26)
		tl.clip_text=true
		panel(ux+16,uy+68,uw-32,1,"ffffff22")
		for k in mini(4,u_items.size()):
			panel(ux+16,uy+88+k*46,5,5,u_col)
			var il=label(str(u_items[k]),ux+28,uy+80+k*46,12,"cbd5e1")
			il.custom_minimum_size=Vector2(uw-44,0)
			il.size=Vector2(uw-44,42)
			il.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			il.clip_text=true
		panel(ux+16,uy+uh-34,uw-32,1,"ffffff18")
		var fl=label(u_foot,ux+16,uy+uh-25,11,"64748b")
		fl.custom_minimum_size=Vector2(uw-32,0)
		fl.size=Vector2(uw-32,18)
		fl.clip_text=true
	if lang_menu_open:
		panel(592,56,168,94,"081523f6")
		panel(592,56,168,2,GOLD)
		button("",600,64,152,38,func():
			lang="tr"
			lang_menu_open=false
			apply_settings()
			menu()
		,lang=="tr")
		draw_flag("tr",612,75,24,16)
		label("Türkçe",646,72,16,"0b131d" if lang=="tr" else "ffffff")
		button("",600,106,152,38,func():
			lang="en"
			lang_menu_open=false
			apply_settings()
			menu()
		,lang=="en")
		draw_flag("en",612,117,24,16)
		label("English",646,114,16,"0b131d" if lang=="en" else "ffffff")
	if latest_version!=GAME_VERSION and not latest_version.is_empty() and (force_update or not update_dismissed):
		panel(0,0,1280,720,"040912cc")
		panel(360,210,560,270,"081523f8")
		panel(360,210,560,3,GOLD)
		label("///  "+L("YENİ GÜNCELLEME","NEW UPDATE"),392,236,13,GOLD)
		label(L("OYUN GÜNCELLEMESİ MEVCUT","GAME UPDATE AVAILABLE"),392,258,26,"ffffff")
		label(L("Mevcut Sürüm: v%s   →   Yeni Sürüm: v%s","Current: v%s   →   Latest: v%s")%[GAME_VERSION,latest_version],392,306,15,"22d3ee")
		label(L("En güncel özellikler ve online uyumluluk için oyunu güncelle.","Update the game for the latest features and online compatibility."),392,340,14,"cbd5e1")
		if not update_url.is_empty():
			button(L("Şimdi Güncelle / İndir","Update / Download Now"),392,402,260,44,func(): OS.shell_open(update_url),true)
		if not force_update:
			button(L("Sonra","Later"),672 if not update_url.is_empty() else 392,402,160,44,func():
				update_dismissed=true
				menu()
			)

func draw_flag(kind:String,x:float,y:float,w:float,h:float,parent=$UI):
	var c=Control.new()
	c.position=Vector2(x,y)
	c.size=Vector2(w,h)
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		if kind=="tr":
			c.draw_rect(Rect2(Vector2.ZERO,Vector2(w,h)),Color("e30a17"))
			c.draw_circle(Vector2(w*0.38,h*0.5),h*0.28,Color.WHITE)
			c.draw_circle(Vector2(w*0.44,h*0.5),h*0.22,Color("e30a17"))
			c.draw_circle(Vector2(w*0.64,h*0.5),h*0.12,Color.WHITE)
		else:
			c.draw_rect(Rect2(Vector2.ZERO,Vector2(w,h)),Color("012169"))
			c.draw_line(Vector2(0,0),Vector2(w,h),Color.WHITE,2.6)
			c.draw_line(Vector2(w,0),Vector2(0,h),Color.WHITE,2.6)
			c.draw_line(Vector2(0,0),Vector2(w,h),Color("c8102e"),1.2)
			c.draw_line(Vector2(w,0),Vector2(0,h),Color("c8102e"),1.2)
			c.draw_rect(Rect2(Vector2(w*0.4,0),Vector2(w*0.2,h)),Color.WHITE)
			c.draw_rect(Rect2(Vector2(0,h*0.35),Vector2(w,h*0.3)),Color.WHITE)
			c.draw_rect(Rect2(Vector2(w*0.44,0),Vector2(w*0.12,h)),Color("c8102e"))
			c.draw_rect(Rect2(Vector2(0,h*0.41),Vector2(w,h*0.18)),Color("c8102e"))
	)
	parent.add_child(c)

func styled_input(x,y,w,h,val,placeholder,secret=false):
	var le=LineEdit.new()
	le.position=Vector2(x,y)
	le.size=Vector2(w,h)
	le.text=val
	le.secret=secret
	le.max_length=24 if secret else 16
	le.placeholder_text=placeholder
	le.add_theme_font_size_override("font_size",18)
	le.add_theme_color_override("font_color",Color("ffffff"))
	for state in ["normal","focus"]:
		var st=StyleBoxFlat.new()
		st.bg_color=Color("162638")
		st.border_color=Color("f5a623" if state=="focus" else "ffffff33")
		st.set_border_width_all(1)
		st.set_corner_radius_all(4)
		st.content_margin_left=14
		le.add_theme_stylebox_override(state,st)
	$UI.add_child(le)
	return le

func do_register():
	var u=auth_user.strip_edges()
	if u.length()<3:
		auth_msg="Kullanıcı adı en az 3 karakter olmalı."
		profile()
		return
	if auth_pass.length()<4:
		auth_msg="Şifre en az 4 karakter olmalı."
		profile()
		return
	pending_action="register"
	auth_msg="Hesap oluşturuluyor..."
	profile()
	api_req.cancel_request()
	api_req.request(server_url+"/api/register",["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify({"username":u,"password":auth_pass}))

func do_login():
	var u=auth_user.strip_edges()
	if u.is_empty() or auth_pass.is_empty():
		auth_msg="Kullanıcı adı ve şifre gir."
		profile()
		return
	pending_action="login"
	auth_msg="Giriş yapılıyor..."
	profile()
	api_req.cancel_request()
	api_req.request(server_url+"/api/login",["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify({"username":u,"password":auth_pass}))

func _on_api_done(result,code,_headers,body):
	var u=auth_user.strip_edges()
	var key=u.to_lower()
	if result!=HTTPRequest.RESULT_SUCCESS or code==0:
		# Sunucu çevrimdışıysa yerel hesap sistemine düş
		if pending_action=="register":
			if accounts.has_section(key):
				auth_msg="Bu kullanıcı adı yerelde zaten kayıtlı."
				profile()
				return
			logged_user=key
			player_name=u
			NAMES[0]=player_name
			acc_kills=0; acc_deaths=0; acc_matches=0; acc_wins=0; acc_xp=0
			accounts.set_value(key,"pass_hash",auth_pass.sha256_text())
			save_account()
			apply_settings()
			auth_msg=""
			auth_pass=""
			profile()
		elif pending_action=="login":
			if not accounts.has_section(key) or str(accounts.get_value(key,"pass_hash",""))!=auth_pass.sha256_text():
				auth_msg="Sunucuya ulaşılamadı; yerel hesapta da bulunamadı."
				profile()
				return
			logged_user=key
			load_account(key)
			apply_settings()
			auth_msg=""
			auth_pass=""
			profile()
		return
	var data=JSON.parse_string(body.get_string_from_utf8())
	if typeof(data)!=TYPE_DICTIONARY:
		auth_msg="Sunucu yanıtı okunamadı (%d)."%code
		profile()
		return
	if code>=400:
		auth_msg=str(data.get("error","İşlem başarısız."))
		if data.get("banned",false): show_banner("HESAP BANLANDI",auth_msg,true)
		profile()
		return
	var usr=data.get("user",{})
	logged_user=key
	player_name=str(usr.get("name",u))
	NAMES[0]=player_name
	fav_weapon=clampi(int(usr.get("weapon",0)),0,GUNS.size()-1)
	acc_kills=int(usr.get("kills",0))
	acc_deaths=int(usr.get("deaths",0))
	acc_matches=int(usr.get("matches",0))
	acc_wins=int(usr.get("wins",0))
	acc_xp=int(usr.get("xp",0))
	accounts.set_value(key,"pass_hash",auth_pass.sha256_text())
	save_account()
	apply_settings()
	auth_msg=""
	auth_pass=""
	for n in data.get("notifications",[]):
		show_banner(str(n.get("title","BİLDİRİM")),str(n.get("message","")))
	ws_connect()
	profile()

func do_logout():
	save_account()
	ws_peer.close()
	logged_user=""
	player_name="SEN"
	NAMES[0]="SEN"
	acc_kills=0
	acc_deaths=0
	acc_matches=0
	acc_wins=0
	acc_xp=0
	acc_playtime=0.0
	acc_headshots=0
	acc_hits=0
	acc_best_streak=0
	acc_maps=[0,0,0,0,0,0,0]
	acc_guns=[0,0,0,0,0,0,0,0,0,0,0,0]
	auth_msg=""
	apply_settings()
	profile()

func profile():
	clear("info")
	if logged_user.is_empty():
		panel(320,108,640,504)
		label("HESAP  /  PROFİL",368,140,30,GOLD)
		label("Kayıt ol veya giriş yap — K/D ve seviye istatistiklerin kaydedilsin.",368,186,15,"cbd5e1")
		label("KULLANICI ADI",368,234,14,BLUE)
		var u_box=styled_input(368,260,544,46,auth_user,"Kullanıcı adını yaz...")
		u_box.text_changed.connect(func(t): auth_user=t)
		label("ŞİFRE",368,324,14,BLUE)
		var p_box=styled_input(368,350,544,46,auth_pass,"Şifreni yaz...",true)
		p_box.text_changed.connect(func(t): auth_pass=t)
		if not auth_msg.is_empty(): label(auth_msg,368,408,15,RED)
		button("Giriş Yap",368,444,264,50,do_login,true)
		button("Hesap Aç (Kayıt Ol)",648,444,264,50,do_register)
		button("Geri",368,520,544,48,menu)
		return
	panel(180,68,920,584,"081523f6")
	panel(180,68,920,3,GOLD)
	menu_icon("user",224,102,44,"f5a623")
	label(player_name.to_upper(),282,98,30)
	var lv=account_level()
	var xp_in=acc_xp%250
	label("SEVİYE  %d   •   %d / 250 XP"%[lv,xp_in],284,136,15,GOLD)
	panel(540,142,260,8,"1a2d40")
	panel(540,142,maxf(4.0,260.0*xp_in/250.0),8,"f5a623")
	button("Çıkış Yap",920,102,136,42,do_logout)
	var stat_titles=["K/D ORANI","TOPLAM ELEME","TOPLAM ÖLÜM","MAÇ  /  ZAFER"]
	var stat_vals=["%.2f"%account_kd(),str(acc_kills),str(acc_deaths),"%d  /  %d"%[acc_matches,acc_wins]]
	for i in 4:
		var sx=224+i*212
		panel(sx,184,198,84,"122233")
		panel(sx,184,198,3,GOLD if i==0 else BLUE)
		label(stat_titles[i],sx+14,196,12,"94a3b8")
		label(stat_vals[i],sx+14,220,26,"ffffff" if i!=0 else GOLD)
	var pt_sec=int(acc_playtime)
	var pt_str=("%d sa %02d dk"%[pt_sec/3600,(pt_sec%3600)/60]) if pt_sec>=3600 else ("%d dk %02d sn"%[pt_sec/60,pt_sec%60])
	var fav_map_i=0
	for mi in 7:
		if acc_maps[mi]>acc_maps[fav_map_i]: fav_map_i=mi
	var fav_map_str=("%s (%d)"%[MAPS[fav_map_i],acc_maps[fav_map_i]]) if acc_maps[fav_map_i]>0 else "Henüz yok"
	var fav_gun_i=0
	for gi in GUNS.size():
		if acc_guns[gi]>acc_guns[fav_gun_i]: fav_gun_i=gi
	var fav_gun_str=("%s (%d)"%[GUNS[fav_gun_i][0],acc_guns[fav_gun_i]]) if acc_guns[fav_gun_i]>0 else "Henüz yok"
	var hs_pct=roundi(100.0*float(acc_headshots)/maxf(1.0,float(acc_kills)))
	var stat2_titles=["TOPLAM OYNAMA SÜRESİ","EN ÇOK OYNANAN HARİTA","EN ÇOK KULLANILAN SİLAH","İSABET  /  KAFA VURUŞU"]
	var stat2_vals=[pt_str,fav_map_str,fav_gun_str,"%d Vuruş • %d%% HS"%[acc_hits,hs_pct]]
	for i in 4:
		var sx=224+i*212
		panel(sx,284,198,88,"0e1c2b")
		panel(sx,284,198,3,"22d3ee")
		label(stat2_titles[i],sx+12,296,11,"94a3b8")
		label(stat2_vals[i],sx+12,324,16,"ffffff")
	var wr=roundi(100.0*float(acc_wins)/maxf(1.0,float(acc_matches)))
	panel(224,392,410,72,"0c1926")
	label("EN İYİ ÖLDÜRME SERİSİ",242,404,12,"94a3b8")
	label("%d Ardışık Eleme"%acc_best_streak,242,428,20,GOLD)
	panel(648,392,408,72,"0c1926")
	label("KAZANMA ORANI  /  KAFA VURUŞU",666,404,12,"94a3b8")
	label("%d%% Galibiyet   •   %d Kafa Vuruşu"%[wr,acc_headshots],666,428,18,BLUE)
	button("Ana Menüye Dön",224,558,832,54,save_profile,true)

func save_profile():
	apply_settings()
	menu()

func online_menu(refresh_list=true):
	clear("online")
	if refresh_list:
		fetch_updates()
		fetch_servers()
	panel(140,56,1000,608)
	label(L("ONLINE SUNUCULAR","ONLINE SERVERS"),184,84,30,GOLD)
	label("%s   •   %s"%[player_name,GUNS[fav_weapon][0]],840,94,16,BLUE)
	panel(184,136,912,1,"ffffff26")
	if not online_enabled:
		panel(300,220,680,210,"091422e8")
		panel(300,220,680,3,"ff5945")
		label(L("ONLINE MOD KAPALI","ONLINE MODE CLOSED"),475,248,28,"ff5945")
		var r_txt=online_close_reason if not online_close_reason.is_empty() else L("Online mod yönetici tarafından geçici olarak kapatıldı.","Online mode is temporarily closed by the administrator.")
		var rl=label(r_txt,340,298,17,"e2e8f0")
		rl.custom_minimum_size=Vector2(600,0)
		rl.size=Vector2(600,56)
		rl.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		rl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		if not online_open_at.is_empty():
			var ol=label(L("Açılış Zamanı: ","Reopens at: ")+online_open_at,340,368,17,GOLD)
			ol.size=Vector2(600,28)
			ol.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		button(L("Yenile","Refresh"),500,528,130,44,online_menu)
		button(L("Geri","Back"),650,528,140,44,menu)
		return
	label(L("SUNUCU","SERVER"),196,144,13,"94a3b8")
	label(L("HARİTA","MAP"),580,144,13,"94a3b8")
	label(L("OYUNCU","PLAYERS"),755,144,13,"94a3b8")
	label(L("PİNG","PING"),865,144,13,"94a3b8")
	var show_count=mini(5,live_servers.size())
	for i in show_count:
		var s=live_servers[i]
		var y=174+i*66
		var is_c=bool(s.get("isCustom",false))
		panel(184,y,912,56,"1a2c40" if is_c else "132334")
		label("%02d"%(i+1),200,y+16,16,GOLD)
		label(str(s.name),240,y+15,17,GOLD if is_c else "ffffff")
		label(MAPS[int(s.map)],580,y+16,16,"cbd5e1")
		label(str(s.players),755,y+16,16,BLUE)
		var ping=maxi(9,int(s.ping)+randi_range(-3,4))
		label("%d ms"%ping,865,y+16,16,"4ade80" if ping<35 else GOLD)
		button(L("Katıl","Join"),966,y+7,114,42,join_server.bind(i),i==0 or is_c)
	panel(184,512,912,1,"ffffff26")
	var code_box=styled_input(184,528,220,44,join_code,L("Davet Kodu (ör. RHT482)","Invite Code (e.g. RHT482)"))
	code_box.max_length=8
	code_box.add_theme_font_size_override("font_size",15)
	code_box.text_changed.connect(func(t): join_code=t.strip_edges().to_upper())
	button(L("Kod ile Katıl","Join by Code"),416,528,150,44,join_by_code)
	button(L("Oda Kur","Create Room"),578,528,170,44,create_room_menu,true)
	button(L("Yenile","Refresh"),760,528,120,44,online_menu)
	button(L("Geri","Back"),892,528,204,44,menu)
	if not online_status.is_empty(): label(online_status,184,592,15,GOLD)

func create_room_menu():
	if logged_user.is_empty():
		auth_msg="Oda kurmak için önce üye olup giriş yapmalısın."
		profile()
		return
	clear("online")
	if room_name.is_empty(): room_name=(player_name if player_name!="SEN" else "Oyuncu")+"'in Odası"
	panel(0,0,1280,720,"050c16b8")
	panel(140,56,1000,608,"081523f6")
	panel(140,56,1000,3,GOLD)
	panel(180,88,3,16,GOLD)
	label("ÖZEL ODA OLUŞTUR",192,84,13,GOLD)
	label("ODA KUR",180,104,34)
	label("ODA ADI",180,158,12,"94a3b8")
	var nb=styled_input(180,180,440,42,room_name,"Oda adını yaz...")
	nb.max_length=32
	nb.text_changed.connect(func(t): room_name=t)
	label("HARİTA SEÇ",180,238,12,"94a3b8")
	for i in 7:
		var mx=180+(i%3)*150
		var my=262+floori(i/3.)*98
		var is_open=i in enabled_maps
		var active=i==room_map and is_open
		var mb=button("",mx,my,140,86,func():
			if not is_open: return
			room_map=i
			create_room_menu()
		)
		mb.disabled=not is_open
		mb.clip_contents=true
		var tex=load_map_thumb(i)
		if tex:
			var tr=TextureRect.new()
			tr.texture=tex
			tr.size=Vector2(140,86)
			tr.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.mouse_filter=Control.MOUSE_FILTER_IGNORE
			if not is_open: tr.modulate=Color(0.35,0.35,0.4,0.65)
			mb.add_child(tr)
		var ov=panel(0,56,140,30,"050b12d8")
		ov.reparent(mb,false)
		var ml=label(MAPS[i],0,0,13,"ffffff")
		ml.reparent(mb,false)
		ml.position=Vector2(8,61)
		if not is_open:
			var cl=label("KAPALI",0,0,11,"ff5945")
			cl.reparent(mb,false)
			cl.position=Vector2(88,6)
		var fr=Control.new()
		fr.size=Vector2(140,86)
		fr.mouse_filter=Control.MOUSE_FILTER_IGNORE
		fr.draw.connect(func():
			fr.draw_rect(Rect2(Vector2.ZERO,Vector2(140,86)),Color("f5a623" if active else "ffffff40"),false,2.5 if active else 1.0)
		)
		mb.add_child(fr)
		if active: menu_icon("check",116,6,16,"f5a623",mb)
	panel(646,96,1,468,"ffffff22")
	label("MAKSİMUM OYUNCU",676,104,12,"94a3b8")
	var sizes=[2,4,6,8,10]
	for k in sizes.size():
		var lbl="1v1" if sizes[k]==2 else "%d"%sizes[k]
		button(lbl,676+k*86,128,78,40,func():
			room_max=sizes[k]
			create_room_menu()
		,room_max==sizes[k])
	label("HEDEF ELEME (RAUND)",676,188,12,"94a3b8")
	var kills_opts=[10,20,30,50]
	for k in kills_opts.size():
		button("%d Eleme"%kills_opts[k],676+k*108,212,100,40,func():
			room_kills=kills_opts[k]
			create_room_menu()
		,room_kills==kills_opts[k])
	label("MAÇ SÜRESİ",676,272,12,"94a3b8")
	var min_opts=[3,5,10,15]
	for k in min_opts.size():
		button("%d Dakika"%min_opts[k],676+k*108,296,100,40,func():
			room_mins=min_opts[k]
			create_room_menu()
		,room_mins==min_opts[k])
	label("TAKIM SEÇ",676,356,12,"94a3b8")
	button("MAVİ TAKIM",676,380,206,46,func():
		my_team=0
		create_room_menu()
	,my_team==0)
	button("KIRMIZI TAKIM",894,380,206,46,func():
		my_team=1
		create_room_menu()
	,my_team==1)
	panel(676,450,424,104,"0b1929")
	panel(676,450,4,104,GOLD)
	label("ODA ÖZETİ",694,462,12,GOLD)
	label("%s  •  %s"%[MAPS[room_map],"1v1 Düello" if room_max==2 else "%d Kişilik"%room_max],694,484,16)
	label("Hedef: %d Eleme   •   Süre: %d Dakika"%[room_kills,room_mins],694,514,14,"cbd5e1")
	button("Odayı Aç ve Başlat",676,574,280,52,submit_create_room,true)
	button("Geri",968,574,132,52,online_menu)

func choose_team_menu(rm,refresh=true):
	if logged_user.is_empty():
		auth_msg=L("Online odaya girmek için önce üye olup giriş yapmalısın.","You must sign in or register to join an online room.")
		profile()
		return
	pending_room=rm
	clear("team_select")
	var rid=int(rm.get("id",0))
	var max_p=int(rm.get("maxPlayers",10))
	var max_team=maxi(1,max_p/2)
	if refresh:
		room_roster={"blue":[],"red":[],"maxPerTeam":max_team}
		fetch_roster(rid)
	else:
		max_team=int(room_roster.get("maxPerTeam",max_team))
	var blue_list=room_roster.get("blue",[])
	var red_list=room_roster.get("red",[])
	panel(0,0,1280,720,"050c16b8")
	panel(220,76,840,568,"081523f6")
	panel(220,76,840,3,GOLD)
	label("TAKIM SEÇ",264,106,32,GOLD)
	var mode_txt="1v1 DÜELLO" if max_p==2 else "%d KİŞİLİK ODA"%max_p
	label("%s   •   %s   •   %s"%[str(rm.get("name","Oda")),MAPS[int(rm.get("map",0))],mode_txt],264,150,15,"cbd5e1")
	var blue_full=blue_list.size()>=max_team and not (player_name in blue_list)
	var red_full=red_list.size()>=max_team and not (player_name in red_list)
	# Mavi Takım Kutusu
	panel(264,196,364,274,"0d1e30")
	panel(264,196,364,3,BLUE)
	label("MAVİ TAKIM",282,212,20,BLUE)
	label("%d / %d"%[blue_list.size(),max_team],554,212,18,RED if blue_full else BLUE)
	if blue_list.is_empty():
		label("•  Henüz oyuncu yok",282,256,15,"64748b")
	else:
		for k in mini(5,blue_list.size()):
			label("•  "+str(blue_list[k]),282,254+k*30,16,"ffffff")
	var b_btn=button("TAKIM DOLU" if blue_full else "MAVİ TAKIMA KATIL",264,484,364,56,enter_room_with_team.bind(0),not blue_full)
	b_btn.disabled=blue_full
	# Kırmızı Takım Kutusu
	panel(652,196,364,274,"211119")
	panel(652,196,364,3,RED)
	label("KIRMIZI TAKIM",670,212,20,RED)
	label("%d / %d"%[red_list.size(),max_team],942,212,18,RED)
	if red_list.is_empty():
		label("•  Henüz oyuncu yok",670,256,15,"64748b")
	else:
		for k in mini(5,red_list.size()):
			label("•  "+str(red_list[k]),670,254+k*30,16,"ffffff")
	var r_btn=button("TAKIM DOLU" if red_full else "KIRMIZI TAKIMA KATIL",652,484,364,56,enter_room_with_team.bind(1),not red_full)
	r_btn.disabled=red_full
	button("Yenile",264,560,364,48,choose_team_menu.bind(rm,true))
	button("Geri",652,560,364,48,online_menu)

func enter_room_with_team(team_idx):
	my_team=team_idx
	var rm=pending_room
	online_room=int(rm.get("id",0))
	room_max_players=int(rm.get("maxPlayers",10))
	match_limit=int(rm.get("targetKills",30))
	match_duration=float(rm.get("durationSec",300))
	remaining=match_duration
	room_start_ms=0.0
	invite_code=str(rm.get("code",""))
	remote_players.clear()
	remote_targets.clear()
	if not invite_code.is_empty():
		DisplayServer.clipboard_set(invite_code)
		show_banner("ODA HAZIR • DAVET KODU: "+invite_code,"Kod panoya kopyalandı! Arkadaşlarınla paylaşabilirsin.")
	ws_connect(online_room)
	load_map_only(int(rm.get("map",0)))
	start()

func submit_create_room():
	online_status="Oda oluşturuluyor..."
	room_req.cancel_request()
	var body=JSON.stringify({"name":room_name,"map":room_map,"maxPlayers":room_max,"targetKills":room_kills,"durationMin":room_mins,"host":player_name})
	room_req.request(server_url+"/api/rooms",["Content-Type: application/json"],HTTPClient.METHOD_POST,body)

func join_by_code():
	if logged_user.is_empty():
		auth_msg=L("Online odaya girmek için önce üye olup giriş yapmalısın.","You must sign in or register to join an online room.")
		profile()
		return
	var c=join_code.strip_edges().to_upper()
	if c.length()<4:
		online_status="Geçerli bir davet kodu gir."
		online_menu(false)
		return
	online_status="Davet kodu aranıyor: "+c
	room_req.cancel_request()
	room_req.request(server_url+"/api/rooms/by-code/"+c.uri_encode())

func load_map_only(i):
	if i!=selected:
		var scene=load("res://Maps/M%d.tscn"%i if i else "res://Port/Rihtim.tscn")
		if not scene: return
		selected=i
		$Port.free()
		var level=scene.instantiate()
		level.name="Port"
		add_child(level)
		grid=AStarGrid2D.new()
		routes()
		apply_settings()

func join_server(idx):
	if logged_user.is_empty():
		auth_msg=L("Online odaya girmek için önce üye olup giriş yapmalısın.","You must sign in or register to join an online room.")
		profile()
		return
	var s=live_servers[idx]
	choose_team_menu(s)

func host_server():
	var peer=ENetMultiplayerPeer.new()
	if peer.create_server(7777,10)==OK:
		multiplayer.multiplayer_peer=peer
		online_status="Oda kuruldu (Port 7777) — Maç başlatılıyor..."
		start()
	else:
		online_status="Port 7777 açılamadı."
		online_menu()

func connect_ip():
	var peer=ENetMultiplayerPeer.new()
	var ip=join_ip.strip_edges()
	if ip.is_empty(): ip="127.0.0.1"
	if peer.create_client(ip,7777)==OK:
		multiplayer.multiplayer_peer=peer
		online_status="%s adresine bağlanılıyor..."%ip
	else:
		online_status="%s adresine bağlanılamadı."%ip
	online_menu()

func cycle():
	difficulty=(difficulty+1)%3
	apply_settings()
	menu()

func controls():
	clear("info")
	panel(280,72,720,576)
	label(L("KONTROLLER","CONTROLS"),335,111,32,GOLD)
	var keys=["W A S D  /  Shift",L("Fare 1  /  Fare 2","Mouse 1  /  Mouse 2"),"R  /  B",L("1  /  2  /  Tekerlek","1  /  2  /  Scroll"),L("Boşluk  /  Ctrl","Space  /  Ctrl"),"T  /  U","Tab  /  Esc"]
	var hints=[L("Hareket  /  Sessiz Yürü","Move  /  Walk Quietly"),L("Ateş  /  Nişan","Fire  /  Aim"),L("Şarjör  /  Mağaza","Reload  /  Armory"),L("Silah değiştir","Switch weapon"),L("Zıpla  /  Eğil","Jump  /  Crouch"),L("Sesli Sohbet  /  Yazılı Sohbet","Voice Chat  /  Text Chat"),L("Skor tablosu  /  Duraklat","Scoreboard  /  Pause")]
	for i in keys.size():
		label(keys[i],335,187+48*i,18,BLUE)
		label(hints[i],561,187+48*i,18)
	button(L("Geri","Back"),335,553,598,53,menu,true)

func setting(i):
	match i:
		0: quality=(quality+1)%3
		1: zoom=65+(zoom-60)%35
		2: sensitivity=.0005*(2+(roundi(sensitivity*2000)-1)%11)
		3: volume=(volume+10)%110
		4:
			var full=not cfg.get_value("settings","fullscreen",false)
			cfg.set_value("settings","fullscreen",full)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)
	apply_settings()
	settings()

func settings(from_pause=false):
	clear("pause" if from_pause else "info")
	panel(0,0,1280,720,"050c16b8")
	panel(190,72,900,576,"081523f6")
	panel(190,72,900,3,GOLD)
	panel(230,108,3,16,GOLD)
	label(L("SİSTEM","SYSTEM"),242,104,14,GOLD)
	label(L("AYARLAR","SETTINGS"),230,124,34)
	label(L("GRAFİK KALİTESİ","GRAPHICS QUALITY"),230,186,13,"94a3b8")
	var q_names=[L("Performans","Low"),L("Dengeli","Medium"),L("Yüksek","High")]
	for k in 3:
		button(q_names[k],230+k*114,212,106,40,func():
			quality=k
			apply_settings()
			settings(from_pause)
		,quality==k)
	var fov_lbl=label(L("GÖRÜŞ AÇISI (FOV):  %d°","FIELD OF VIEW (FOV):  %d°")%zoom,230,274,13,"94a3b8")
	var fov_sl=make_slider(230,298,334,65,95,1,zoom)
	fov_sl.value_changed.connect(func(v):
		zoom=int(v)
		fov_lbl.text=L("GÖRÜŞ AÇISI (FOV):  %d°","FIELD OF VIEW (FOV):  %d°")%zoom
		apply_settings()
	)
	var vol_lbl=label(L("ANA SES DÜZEYİ:  %d%%","MASTER VOLUME:  %d%%")%volume,230,348,13,"94a3b8")
	var vol_sl=make_slider(230,372,334,0,100,1,volume)
	vol_sl.value_changed.connect(func(v):
		volume=int(v)
		vol_lbl.text=L("ANA SES DÜZEYİ:  %d%%","MASTER VOLUME:  %d%%")%volume
		apply_settings()
	)
	label(L("EKRAN MODU","DISPLAY MODE"),230,424,13,"94a3b8")
	var is_full=bool(cfg.get_value("settings","fullscreen",false))
	button(L("Pencere","Windowed"),230,450,162,40,func():
		cfg.set_value("settings","fullscreen",false)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		apply_settings()
		settings(from_pause)
	,not is_full)
	button(L("Tam Ekran","Fullscreen"),402,450,162,40,func():
		cfg.set_value("settings","fullscreen",true)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		apply_settings()
		settings(from_pause)
	,is_full)
	label(L("MENÜ MÜZİĞİ","MENU MUSIC"),230,502,13,"94a3b8")
	button(L("Açık","On"),230,524,162,36,func():
		menu_music_enabled=true
		apply_settings()
		settings(from_pause)
	,menu_music_enabled)
	button(L("Kapalı","Off"),402,524,162,36,func():
		menu_music_enabled=false
		apply_settings()
		settings(from_pause)
	,not menu_music_enabled)
	panel(600,118,1,428,"ffffff22")
	label("FARE & NİŞANGAH",638,114,15,GOLD)
	var sens_lbl=label("FARE HASSASİYETİ:  %d / 12"%roundi(sensitivity*2000),638,150,13,"94a3b8")
	var sens_sl=make_slider(638,172,412,1,12,1,roundi(sensitivity*2000))
	sens_sl.value_changed.connect(func(v):
		sensitivity=v*.0005
		sens_lbl.text="FARE HASSASİYETİ:  %d / 12"%int(v)
		apply_settings()
	)
	label("NİŞANGAH RENGİ",638,210,13,"94a3b8")
	for k in CH_COLORS.size():
		var cx=638+k*64
		var cb=button("",cx,234,54,30,func():
			ch_color=k
			apply_settings()
			settings(from_pause)
		)
		for st_name in ["normal","hover","pressed","focus"]:
			var st=StyleBoxFlat.new()
			st.bg_color=Color(CH_COLORS[k])
			st.set_corner_radius_all(4)
			if k==ch_color:
				st.border_color=Color("ffffff")
				st.set_border_width_all(3)
			cb.add_theme_stylebox_override(st_name,st)
	var prev=panel(834,462,216,84,"06101a")
	var pv_draw=Control.new()
	pv_draw.size=Vector2(216,84)
	pv_draw.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pv_draw.draw.connect(func():
		var c=Vector2(108,42)
		var col=Color(CH_COLORS[ch_color])
		pv_draw.draw_rect(Rect2(c.x-ch_thick*.5,c.y-ch_gap-ch_len,ch_thick,ch_len),col)
		pv_draw.draw_rect(Rect2(c.x-ch_thick*.5,c.y+ch_gap,ch_thick,ch_len),col)
		pv_draw.draw_rect(Rect2(c.x-ch_gap-ch_len,c.y-ch_thick*.5,ch_len,ch_thick),col)
		pv_draw.draw_rect(Rect2(c.x+ch_gap,c.y-ch_thick*.5,ch_len,ch_thick),col)
		if ch_dot: pv_draw.draw_rect(Rect2(c.x-1.5,c.y-1.5,3,3),col)
	)
	prev.add_child(pv_draw)
	var len_lbl=label("NİŞANGAH UZUNLUĞU:  %d px"%ch_len,638,280,13,"94a3b8")
	var len_sl=make_slider(638,300,412,4,20,1,ch_len)
	len_sl.value_changed.connect(func(v):
		ch_len=int(v)
		len_lbl.text="NİŞANGAH UZUNLUĞU:  %d px"%ch_len
		pv_draw.queue_redraw()
		apply_settings()
	)
	var th_lbl=label("NİŞANGAH KALINLIĞI:  %d px"%ch_thick,638,334,13,"94a3b8")
	var th_sl=make_slider(638,354,412,1,6,1,ch_thick)
	th_sl.value_changed.connect(func(v):
		ch_thick=int(v)
		th_lbl.text="NİŞANGAH KALINLIĞI:  %d px"%ch_thick
		pv_draw.queue_redraw()
		apply_settings()
	)
	var gap_lbl=label("NİŞANGAH ARALIĞI:  %d px"%ch_gap,638,388,13,"94a3b8")
	var gap_sl=make_slider(638,408,412,2,18,1,ch_gap)
	gap_sl.value_changed.connect(func(v):
		ch_gap=int(v)
		gap_lbl.text="NİŞANGAH ARALIĞI:  %d px"%ch_gap
		pv_draw.queue_redraw()
		apply_settings()
	)
	label("MERKEZ NOKTASI",638,448,13,"94a3b8")
	button("Açık" if ch_dot else "Kapalı",638,474,150,40,func():
		ch_dot=not ch_dot
		apply_settings()
		settings(from_pause)
	,ch_dot)
	label("CANLI ÖNİZLEME",834,442,12,"94a3b8")
	button("Kaydet ve dön",230,572,820,50,pause_menu if from_pause else menu,true)

func make_slider(x,y,w,min_v,max_v,step_v,val):
	var sl=HSlider.new()
	sl.position=Vector2(x,y)
	sl.size=Vector2(w,24)
	sl.min_value=min_v
	sl.max_value=max_v
	sl.step=step_v
	sl.value=val
	var track=StyleBoxFlat.new()
	track.bg_color=Color("15283d")
	track.set_corner_radius_all(4)
	track.content_margin_top=4
	track.content_margin_bottom=4
	var fill=StyleBoxFlat.new()
	fill.bg_color=Color(GOLD)
	fill.set_corner_radius_all(4)
	sl.add_theme_stylebox_override("slider",track)
	sl.add_theme_stylebox_override("grabber_area",fill)
	sl.add_theme_stylebox_override("grabber_area_highlight",fill)
	$UI.add_child(sl)
	return sl

func pause_menu():
	clear("pause")
	panel(0,0,1280,720,"050c16b8")
	panel(190,82,900,556,"081523f6")
	panel(190,82,900,3,GOLD)
	panel(230,118,3,16,GOLD)
	label("OYUN MENÜSÜ",242,114,14,GOLD)
	label("DURAKLATILDI",230,136,36)
	if not invite_code.is_empty():
		label("DAVET KODU:  "+invite_code,230,184,15,BLUE)
	button("Devam et",230,222,310,52,play,true)
	button("Silah mağazası",230,286,310,52,shop)
	button("Ekran ayarları",230,350,310,52,settings.bind(true))
	button("Yeniden başla",230,414,310,52,start)
	button("Ana menü",230,478,310,52,menu)
	panel(576,118,1,484,"ffffff22")
	label("FARE & NİŞANGAH AYARLARI",614,118,15,GOLD)
	var sens_lbl=label("FARE HASSASİYETİ:  %d / 12"%roundi(sensitivity*2000),614,154,13,"94a3b8")
	var sens_sl=make_slider(614,178,436,1,12,1,roundi(sensitivity*2000))
	sens_sl.value_changed.connect(func(v):
		sensitivity=v*.0005
		sens_lbl.text="FARE HASSASİYETİ:  %d / 12"%int(v)
		apply_settings()
	)
	label("NİŞANGAH RENGİ",614,218,13,"94a3b8")
	for k in CH_COLORS.size():
		var cx=614+k*64
		var cb=button("",cx,242,54,32,func():
			ch_color=k
			apply_settings()
			pause_menu()
		)
		for st_name in ["normal","hover","pressed","focus"]:
			var st=StyleBoxFlat.new()
			st.bg_color=Color(CH_COLORS[k])
			st.set_corner_radius_all(4)
			if k==ch_color:
				st.border_color=Color("ffffff")
				st.set_border_width_all(3)
			cb.add_theme_stylebox_override(st_name,st)
	var prev=panel(814,486,236,104,"06101a")
	var pv_draw=Control.new()
	pv_draw.size=Vector2(236,104)
	pv_draw.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pv_draw.draw.connect(func():
		var c=Vector2(118,52)
		var col=Color(CH_COLORS[ch_color])
		pv_draw.draw_rect(Rect2(c.x-ch_thick*.5,c.y-ch_gap-ch_len,ch_thick,ch_len),col)
		pv_draw.draw_rect(Rect2(c.x-ch_thick*.5,c.y+ch_gap,ch_thick,ch_len),col)
		pv_draw.draw_rect(Rect2(c.x-ch_gap-ch_len,c.y-ch_thick*.5,ch_len,ch_thick),col)
		pv_draw.draw_rect(Rect2(c.x+ch_gap,c.y-ch_thick*.5,ch_len,ch_thick),col)
		if ch_dot: pv_draw.draw_rect(Rect2(c.x-1.5,c.y-1.5,3,3),col)
	)
	prev.add_child(pv_draw)
	var len_lbl=label("NİŞANGAH UZUNLUĞU:  %d px"%ch_len,614,292,13,"94a3b8")
	var len_sl=make_slider(614,314,436,4,20,1,ch_len)
	len_sl.value_changed.connect(func(v):
		ch_len=int(v)
		len_lbl.text="NİŞANGAH UZUNLUĞU:  %d px"%ch_len
		pv_draw.queue_redraw()
		apply_settings()
	)
	var th_lbl=label("NİŞANGAH KALINLIĞI:  %d px"%ch_thick,614,352,13,"94a3b8")
	var th_sl=make_slider(614,374,436,1,6,1,ch_thick)
	th_sl.value_changed.connect(func(v):
		ch_thick=int(v)
		th_lbl.text="NİŞANGAH KALINLIĞI:  %d px"%ch_thick
		pv_draw.queue_redraw()
		apply_settings()
	)
	var gap_lbl=label("NİŞANGAH ARALIĞI:  %d px"%ch_gap,614,412,13,"94a3b8")
	var gap_sl=make_slider(614,434,436,2,18,1,ch_gap)
	gap_sl.value_changed.connect(func(v):
		ch_gap=int(v)
		gap_lbl.text="NİŞANGAH ARALIĞI:  %d px"%ch_gap
		pv_draw.queue_redraw()
		apply_settings()
	)
	label("MERKEZ NOKTASI",614,474,13,"94a3b8")
	button("Açık" if ch_dot else "Kapalı",614,500,150,40,func():
		ch_dot=not ch_dot
		apply_settings()
		pause_menu()
	,ch_dot)
	label("CANLI ÖNİZLEME",814,464,12,"94a3b8")

func in_base():
	var base_marker=$Port.get_node(("Blue" if my_team==0 else "Red")+"/Spawn3")
	return units[0].b.position.distance_to(base_marker.position)<=11.0

func can_buy():
	return in_base() and buy_timer>0.0

func draw_shop_gun(c:Control,w:int):
	var cols=["687b90","d6c7a3","4d6d7a","4a6f9c","b56e47","567477","c47047","7d9669","a89455","55828c","465d70","3c6280"]
	var col=Color(cols[w])
	var dark=Color("0e1824")
	if w<=1:
		c.draw_rect(Rect2(18,13,28,7),col)
		c.draw_rect(Rect2(16,13,30,3),dark)
		c.draw_rect(Rect2(18,20,8,13),dark)
		c.draw_rect(Rect2(46,14,6,3),col)
	elif w in [2,3,11]:
		c.draw_rect(Rect2(12,15,34,7),col)
		c.draw_rect(Rect2(6,17,7,10),dark)
		c.draw_rect(Rect2(46,16,10 if w==11 else 7,4),dark)
		c.draw_rect(Rect2(16,22,6,11),dark)
		c.draw_rect(Rect2(30,22,5,13),Color("253445"))
	elif w==4:
		c.draw_rect(Rect2(6,16,42,6),col)
		c.draw_rect(Rect2(48,16,10,4),dark)
		c.draw_rect(Rect2(8,22,9,10),col)
		c.draw_rect(Rect2(28,22,12,5),dark)
	elif w in [7,9]:
		c.draw_rect(Rect2(20,8,20,5),Color(GOLD))
		c.draw_rect(Rect2(6,16,40,6),col)
		c.draw_rect(Rect2(46,17,15,3),dark)
		c.draw_rect(Rect2(8,22,9,11),col)
		c.draw_rect(Rect2(26,22,6,10),dark)
	else:
		c.draw_rect(Rect2(7,15,38,7),col)
		c.draw_rect(Rect2(45,16,12 if w==10 else 8,4),dark)
		c.draw_rect(Rect2(7,22,8,10),col)
		c.draw_rect(Rect2(18,22,6,10),dark)
		c.draw_rect(Rect2(28,22,9 if w==8 else 6,13 if w==8 else 11),Color("253445"))

func draw_gear_icon(c:Control,kind:String):
	match kind:
		"armor":
			var col=Color(BLUE)
			c.draw_colored_polygon(PackedVector2Array([Vector2(6,4),Vector2(11,4),Vector2(14,8),Vector2(17,4),Vector2(22,4),Vector2(24,10),Vector2(22,24),Vector2(6,24),Vector2(4,10)]),Color("1e4e6e"))
			c.draw_rect(Rect2(8,10,12,11),col)
		"helmet":
			c.draw_arc(Vector2(14,15),9,PI,TAU,18,Color(BLUE),5.0,true)
			c.draw_rect(Rect2(6,15,16,5),Color("2a668c"))
			c.draw_rect(Rect2(10,12,10,3),Color("9dd9d8"))
		"he":
			c.draw_circle(Vector2(14,16),8,Color(RED))
			c.draw_rect(Rect2(11,5,6,4),Color("94a3b8"))
			c.draw_arc(Vector2(19,7),3.5,0,TAU,12,Color(GOLD),1.6,true)
		"smoke":
			c.draw_rect(Rect2(9,9,10,15),Color("64748b"))
			c.draw_rect(Rect2(11,5,6,4),Color("cbd5e1"))
			c.draw_circle(Vector2(18,8),4,Color("cbd5e1"))
			c.draw_circle(Vector2(22,11),3,Color("94a3b8"))
		"flash":
			c.draw_rect(Rect2(9,9,10,15),Color("e2e8f0"))
			c.draw_rect(Rect2(11,5,6,4),Color(GOLD))
			c.draw_line(Vector2(14,2),Vector2(14,8),Color(GOLD),2.0)
			c.draw_line(Vector2(20,5),Vector2(24,3),Color(GOLD),2.0)
		"ammo":
			for k in 3:
				c.draw_rect(Rect2(6+k*6,10,4,14),Color(GOLD))
				c.draw_rect(Rect2(6+k*6,6,4,4),Color("d97706"))

func preview_3d(parent,x,y,w,h,kind,idx=0):
	var svc=SubViewportContainer.new()
	svc.position=Vector2(x,y)
	svc.size=Vector2(w,h)
	svc.stretch=true
	svc.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(svc)
	var vp=SubViewport.new()
	vp.own_world_3d=true
	vp.transparent_bg=true
	vp.msaa_3d=Viewport.MSAA_2X
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	svc.add_child(vp)
	var we=WorldEnvironment.new()
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b8cde0")
	env.ambient_light_energy=1.1
	we.environment=env
	vp.add_child(we)
	var dl=DirectionalLight3D.new()
	dl.rotation_degrees=Vector3(-35,35,0)
	dl.light_energy=1.5
	vp.add_child(dl)
	var c=Camera3D.new()
	c.fov=32
	vp.add_child(c)
	if kind=="gun":
		var m=model(vp,idx)
		var l=GUNS[idx][8]
		m.rotation_degrees=Vector3(6,84,0)
		m.position=Vector3(-l*0.36,-0.01,0)
		c.position=Vector3(0,0.02,0.42+l*0.95)
	else:
		var holder=Node3D.new()
		vp.add_child(holder)
		holder.rotation_degrees=Vector3(12,28,0)
		c.position=Vector3(0,0.02,0.72)
		match str(idx):
			"armor":
				block(holder,"223042",Vector3(0,0,0),Vector3(.24,.26,.14),"armor")
				block(holder,BLUE,Vector3(0,.02,.075),Vector3(.16,.14,.02),"armor")
			"helmet":
				block(holder,BLUE,Vector3(0,.04,0),Vector3(.22,.14,.22),"armor")
				block(holder,"17212c",Vector3(0,-.04,0),Vector3(.2,.08,.2),"cloth")
				block(holder,"9dd9d8",Vector3(0,-.01,.105),Vector3(.17,.05,.02),"visor")
			"he":
				var gbody=MeshInstance3D.new()
				var sp=SphereMesh.new(); sp.radius=.09; sp.height=.19
				gbody.mesh=sp
				var bm=StandardMaterial3D.new(); bm.albedo_color=Color("3f4d36"); bm.roughness=.55
				gbody.material_override=bm
				holder.add_child(gbody)
				block(holder,"b93829",Vector3(0,.03,0),Vector3(.185,.02,.185),"metal")
				block(holder,"6b7a8a",Vector3(0,.11,0),Vector3(.06,.05,.06),"metal")
				block(holder,GOLD,Vector3(-.05,.12,0),Vector3(.04,.04,.02),"metal")
			"smoke":
				var sm=MeshInstance3D.new()
				var cm=CylinderMesh.new(); cm.top_radius=.065; cm.bottom_radius=.065; cm.height=.22
				sm.mesh=cm
				var smat=StandardMaterial3D.new(); smat.albedo_color=Color("4a5968"); smat.metallic=.45
				sm.material_override=smat
				holder.add_child(sm)
				block(holder,"cbd5e1",Vector3(0,.04,0),Vector3(.134,.035,.134),"metal")
				block(holder,"6b7a8a",Vector3(0,.12,0),Vector3(.06,.03,.06),"metal")
			"flash":
				var fm=MeshInstance3D.new()
				var fcm=CylinderMesh.new(); fcm.top_radius=.062; fcm.bottom_radius=.062; fcm.height=.22
				fm.mesh=fcm
				var fmat=StandardMaterial3D.new(); fmat.albedo_color=Color("1f2b38"); fmat.metallic=.5
				fm.material_override=fmat
				holder.add_child(fm)
				block(holder,GOLD,Vector3(0,.04,0),Vector3(.13,.035,.13),"metal")
				block(holder,"6b7a8a",Vector3(0,.12,0),Vector3(.06,.03,.06),"metal")
			"ammo":
				for k in [-1,0,1]:
					block(holder,"d4af37",Vector3(k*.055,-.02,0),Vector3(.036,.15,.036),"metal")
					block(holder,"b45309",Vector3(k*.055,.075,0),Vector3(.026,.05,.026),"metal")

func gear_btn(title,price_txt,x,y,w,h,kind,action,dis):
	var b=button("",x,y,w,h,action)
	b.disabled=dis
	b.clip_contents=true
	preview_3d(b,4,4,58,h-8,"gear",kind)
	var tl=label(title,0,0,15,"ffffff" if not dis else "7a8fa3")
	tl.reparent(b,false)
	tl.position=Vector2(68,10)
	var pl=label(price_txt,0,0,14,GOLD if not dis else "6b7a8a")
	pl.reparent(b,false)
	pl.position=Vector2(68,32)
	return b

func shop():
	clear("shop")
	var at_base=can_buy()
	panel(0,0,1280,720,"050c16e0")
	panel(40,20,1200,680,"081320f4")
	panel(40,20,1200,3,BLUE)
	panel(68,40,5,24,BLUE)
	label("CEPHANELİK",84,36,32)
	panel(946,34,264,42,"0c1b2c")
	panel(946,34,264,2,GOLD)
	label("BAKİYE     %d ₺"%funds,964,43,20,GOLD)
	if not in_base():
		label("BASE DIŞINDASIN!  Silah ve ekipman almak için kendi base bölgende olmalısın.",70,78,15,RED)
	elif buy_timer<=0.0:
		label("SATIN ALMA SÜRESİ DOLDU!  Sadece ilk 15 sn ve doğduktan sonraki 15 sn içinde alabilirsin.",70,78,15,RED)
	else:
		label("SATIN ALMA: %d sn   •   Yelek: %d/100   •   Kask: %s   •   Bomba: %d   •   Sis: %d   •   Flaş: %d"%[ceili(buy_timer),armor,"Var" if helmet else "Yok",he_count,smoke_count,flash_count],70,78,15,BLUE)
	for w in GUNS.size():
		var x=68+(w%2)*580
		var y=114+floori(w/2.)*68
		var a=GUNS[w]
		var sel=w==weapon
		panel(x,y,562,58,"11283d" if sel else "0c1a28")
		if sel:
			panel(x,y,562,2,BLUE)
			panel(x,y+56,562,2,BLUE)
			panel(x,y,3,58,BLUE)
		label("%02d"%(w+1),x+12,y+17,16,"94a3b8")
		panel(x+40,y+4,132,50,"08121d")
		preview_3d($UI,x+40,y+4,132,50,"gun",w)
		label(a[0].to_upper(),x+182,y+7,17)
		label("Hasar %s  •  Şarjör %d  •  %d/dk"%[str(a[2])+(" ×8" if w==4 else ""),a[3],60/a[4]],x+182,y+31,13,"9cb3c7")
		var txt=("SEÇİLİ" if sel else "KUŞAN") if owned.has(w) else str(a[1])+" ₺"
		var b=button(txt,x+436,y+10,114,38,buy.bind(w),at_base and not owned.has(w) and funds>=a[1])
		b.disabled=not at_base or (not owned.has(w) and funds<a[1])
	gear_btn("YELEK","350 ₺",68,530,180,62,"armor",buy_gear.bind("armor"),not at_base or funds<350 or armor>=100)
	gear_btn("KASK","250 ₺",258,530,180,62,"helmet",buy_gear.bind("helmet"),not at_base or funds<250 or helmet)
	gear_btn("BOMBA","250 ₺",448,530,180,62,"he",buy_gear.bind("he"),not at_base or funds<250 or he_count>=2)
	gear_btn("SİS","200 ₺",638,530,180,62,"smoke",buy_gear.bind("smoke"),not at_base or funds<200 or smoke_count>=2)
	gear_btn("FLAŞ","200 ₺",828,530,180,62,"flash",buy_gear.bind("flash"),not at_base or funds<200 or flash_count>=2)
	var cw=maxi(0,weapon)
	gear_btn("MERMİ","100 ₺",1018,530,192,62,"ammo",restock,not at_base or funds<100 or not owned.has(cw) or owned[cw][1]>=GUNS[cw][3]*4)
	label("1 Tabanca   •   2 Silah   •   3 Bıçak   •   4 Bomba   •   5 Sis   •   6 Flaş",68,622,15,"cbd5e1")
	button("OYUNA DÖN   [ B ]  ›",892,610,318,56,play,true)

func buy_gear(kind):
	if not can_buy(): return
	match kind:
		"armor":
			if funds>=350 and armor<100: funds-=350; armor=100
		"helmet":
			if funds>=250 and not helmet: funds-=250; helmet=true
		"he":
			if funds>=250 and he_count<2: funds-=250; he_count+=1
		"smoke":
			if funds>=200 and smoke_count<2: funds-=200; smoke_count+=1
		"flash":
			if funds>=200 and flash_count<2: funds-=200; flash_count+=1
	shop()

func restock():
	if not can_buy(): return
	var cw=maxi(0,weapon)
	if funds>=100 and owned.has(cw) and owned[cw][1]<GUNS[cw][3]*4:
		funds-=100
		owned[cw][1]=GUNS[cw][3]*4
		shop()

func buy(w):
	if not can_buy(): return
	if not owned.has(w):
		if funds<GUNS[w][1]: return
		funds-=GUNS[w][1]
		refill(w)
	equip(w)
	shop()

func play():
	clear("play")
	hud.damage=panel(0,0,1280,720,RED)
	hud.damage.hide()
	hud.smoke_fog=panel(0,0,1280,720,"9aa5b1")
	hud.smoke_fog.hide()
	hud.blind=panel(0,0,1280,720,"ffffff")
	hud.blind.hide()
	hud.indicator=panel(637,357,6,6,"00000000")
	var arrow=panel(0,0,45,5,RED)
	arrow.reparent(hud.indicator)
	arrow.position=Vector2(-20,-90)
	hud.radar=mapview(28,28,false)
	panel(28,140,214,31)
	label(MAPS[selected].to_upper(),40,144,15)
	panel(28,171,214,34,"091725c0")
	hud.kd=label("",39,178,15)
	panel(482,21,316,58,"08121ee8")
	for i in 2:
		var c=BLUE if not i else RED
		panel(482+i*221,21,95,3,c)
		var l=label("",510+221*i,26,31,c)
		hud["left" if not i else "right"]=l
		hud["progress"+str(i)]=panel(482+i*159,78,1,4,c)
	hud.time=label("",603,25,25)
	label("HEDEF   %d"%match_limit,604,58,12,"b0c9dc")
	hud.feed_rows=[]
	for r in 3:
		var fbg=panel(860,24+r*34,390,28,"07121ed8")
		var kl=label("",0,0,15,BLUE)
		kl.reparent(fbg,false)
		kl.position=Vector2(10,3)
		kl.size=Vector2(120,22)
		kl.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		var gi=Control.new()
		gi.position=Vector2(140,4)
		gi.size=Vector2(48,20)
		gi.mouse_filter=Control.MOUSE_FILTER_IGNORE
		gi.set_meta("w",0)
		gi.draw.connect(func():
			var gw=int(gi.get_meta("w",0))
			var col=Color("e2e8f0")
			if gw==-2:
				gi.draw_circle(Vector2(24,11),7,Color("5a6e4c"))
				gi.draw_rect(Rect2(21,2,6,3),col)
				gi.draw_arc(Vector2(29,5),2.5,0,TAU,10,Color(GOLD),1.4,true)
			elif gw==-1:
				gi.draw_rect(Rect2(10,9,10,4),Color("334155"))
				gi.draw_rect(Rect2(20,8,18,5),col)
			elif gw<=1:
				gi.draw_rect(Rect2(12,4,20,5),col)
				gi.draw_rect(Rect2(12,9,6,8),col)
			elif gw<=3:
				gi.draw_rect(Rect2(6,5,28,5),col)
				gi.draw_rect(Rect2(34,6,8,3),col)
				gi.draw_rect(Rect2(10,10,5,7),col)
				gi.draw_rect(Rect2(20,10,4,8),col)
			elif gw==4:
				gi.draw_rect(Rect2(4,6,34,4),col)
				gi.draw_rect(Rect2(38,6,6,3),col)
				gi.draw_rect(Rect2(6,10,7,6),col)
			elif gw in [7,9]:
				gi.draw_rect(Rect2(14,2,14,3),Color(GOLD))
				gi.draw_rect(Rect2(4,6,32,4),col)
				gi.draw_rect(Rect2(36,7,10,2),col)
				gi.draw_rect(Rect2(8,10,6,7),col)
				gi.draw_rect(Rect2(20,10,4,6),col)
			else:
				gi.draw_rect(Rect2(5,5,30,5),col)
				gi.draw_rect(Rect2(35,6,9,3),col)
				gi.draw_rect(Rect2(8,10,5,7),col)
				gi.draw_rect(Rect2(20,10,6 if gw==8 else 4,8),col)
		)
		fbg.add_child(gi)
		var vl=label("",0,0,15,RED)
		vl.reparent(fbg,false)
		vl.position=Vector2(198,3)
		vl.size=Vector2(130,22)
		var hsl=label("HS",0,0,13,GOLD)
		hsl.reparent(fbg,false)
		hsl.position=Vector2(348,4)
		fbg.hide()
		hud.feed_rows.append([fbg,kl,gi,vl,hsl])
	panel(30,593,271,32,"071322cb")
	hud.cash=label("",43,598,16,GOLD)
	panel(30,630,271,63)
	label("+",42,635,34,BLUE)
	hud.hp=label("",77,635,34)
	panel(308,645,176,34,"071322cb")
	menu_icon("shield",316,652,20,BLUE)
	hud.armor=label("",342,651,15,BLUE)
	hud.gear=label("",955,584,14,"cbd5e1")
	hud.bars=[]
	for i in 10:
		panel(162+i*12,649,10,23,"304155")
		hud.bars.append(panel(162+i*12,649,10,23,BLUE))
	panel(955,611,296,82)
	panel(955,611,4,82,GOLD)
	hud.name=label("",974,621,18,GOLD)
	hud.ammo=label("",974,644,28)
	hud.clip=[]
	for i in 20:
		hud.clip.append(panel(1116+i*6,660,4,14,"ffffff"))
	hud.msg=label("",0,454,20,GOLD)
	hud.msg.size.x=1280
	hud.msg.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hud.countdown_title=label("MAÇ BAŞLIYOR",0,212,18,"e2e8f0")
	hud.countdown_title.size.x=1280
	hud.countdown_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hud.countdown=label("10",0,238,58,GOLD)
	hud.countdown.size.x=1280
	hud.countdown.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hud.scope=Control.new()
	$UI.add_child(hud.scope)
	hud.scope.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.scope.draw.connect(scope_draw)
	hud.scope.hide()
	hud.reticle=[]
	var r_col=CH_COLORS[ch_color]
	for dir in [Vector2.UP,Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN]:
		var p=panel(0,0,ch_thick if dir.y else ch_len,ch_len if dir.y else ch_thick,r_col)
		var stroke=panel(0,0,p.size.x+2,p.size.y+2,"06111dee")
		stroke.z_index=0
		p.z_index=1
		hud.reticle.append([p,dir,stroke])
	if ch_dot:
		panel(638,358,4,4,"08131c")
		panel(639,359,2,2,r_col)
	hud.hit=label("×",627,334,36,GOLD)
	hud.speak_lbl=label("",30,392,15,GOLD)
	hud.chat_lbls=[]
	for ci in 5:
		var cl=label("",30,418+ci*22,14,"ffffff")
		hud.chat_lbls.append(cl)
	hud.voice_lbl=label("[ T ]  Mikrofon Kapalı   •   [ U ]  Sohbet",30,532,13,"94a3b8")
	chat_input=styled_input(30,552,380,34,"","Mesaj yaz ve Enter'a bas...")
	chat_input.max_length=80
	chat_input.add_theme_font_size_override("font_size",14)
	chat_input.text_submitted.connect(func(txt):
		var msg=txt.strip_edges()
		if not msg.is_empty():
			chat_log.append({"t":Time.get_ticks_msec()*.001+8.0,"name":player_name,"team":my_team,"msg":msg})
			if chat_log.size()>5: chat_log.pop_front()
			if online_room>=0 and ws_peer.get_ready_state()==WebSocketPeer.STATE_OPEN:
				ws_peer.send_text(JSON.stringify({"type":"relay","kind":"chat","name":player_name,"team":my_team,"msg":msg}))
		close_chat()
	)
	chat_input.hide()
	chat_open=false
	board=panel(200,86,880,548,"06101bf5")
	board.mouse_filter=Control.MOUSE_FILTER_STOP
	var top_bar=panel(0,0,880,3,GOLD)
	top_bar.reparent(board,false)
	var b_title=label("SKOR TABLOSU   •   "+MAPS[selected].to_upper(),24,18,22,GOLD)
	b_title.reparent(board,false)
	var b_hint=label("[ F ]  İmleci Aç & Şikayet Et",630,22,14,"94a3b8")
	b_hint.reparent(board,false)
	var hdr=panel(20,56,840,32,"0d1d2e")
	hdr.reparent(board,false)
	for col in [[20,"OYUNCU"],[240,"TAKIM"],[360,"ELEME"],[440,"ÖLÜM"],[520,"K/D"],[610,"MS"],[720,"İŞLEM"]]:
		var hl=label(col[1],0,0,13,"94a3b8")
		hl.reparent(hdr,false)
		hl.position=Vector2(col[0],7)
	tab_rows=[]
	for i in 10:
		var rbg=panel(20,94+i*43,840,38,"0b1725" if i%2==0 else "102032")
		rbg.reparent(board,false)
		var bar=panel(0,0,4,38,BLUE)
		bar.reparent(rbg,false)
		var row=[bar]
		for x in [18,238,358,438,518,608]:
			var l=label("",0,0,16,"ffffff")
			l.reparent(rbg,false)
			l.position=Vector2(x,7)
			row.append(l)
		if i>0:
			var rb=button("Şikayet Et",0,0,112,28,report_menu.bind(i))
			rb.reparent(rbg,false)
			rb.position=Vector2(716,5)
			rb.add_theme_font_size_override("font_size",13)
			row.append(rb)
		tab_rows.append(row)
	update_ui()

func report_menu(target_idx):
	clear("pause")
	var target_name=NAMES[target_idx]
	panel(360,150,560,400)
	label("OYUNCU ŞİKAYET ET",404,184,28,GOLD)
	label("Şikayet edilen:  "+target_name,404,228,16,RED)
	var reasons=["Hile / Aimbot / Wallhack","Küfür / Hakaret","Takım Bozma / AFK"]
	for k in reasons.size():
		button(reasons[k],404,274+k*56,472,46,func():
			send_report(target_name,reasons[k])
			play()
		)
	button("İptal",404,458,472,46,play,true)

func send_report(target_name,reason):
	if not is_instance_valid(report_req): return
	report_req.cancel_request()
	var body=JSON.stringify({"reporter":player_name,"target":target_name,"reason":reason,"map":MAPS[selected]})
	report_req.request(server_url+"/api/report",["Content-Type: application/json"],HTTPClient.METHOD_POST,body)
	show_banner("ŞİKAYET GÖNDERİLDİ","%s (%s) admin paneline iletildi."%[target_name,reason])

func update_ui():
	var u=units[0]
	hud.radar.queue_redraw()
	if u.dead>0:
		hud.scope.hide()
		gun.hide()
	hud.hp.text="%03d"%u.hp
	for i in 10:
		hud.bars[i].visible=u.hp>i*10
		hud.bars[i].color=Color(RED if u.hp<=30 else BLUE)
	hud.cash.text=("%d ₺   •   [ B ] CEPHANELİK (%d sn)"%[funds,ceili(buy_timer)]) if can_buy() else ("%d ₺       [ B ]   CEPHANELİK"%funds)
	if br_mode:
		var alive_n=0
		for i in br_active_count:
			if units[i].hp>0: alive_n+=1
		hud.left.text="%02d"%alive_n
		hud.right.text="%dm"%int(br_zone_radius)
		hud["progress0"].size.x=155.*alive_n/20.0
		hud["progress1"].size.x=155.*br_zone_radius/480.0
	else:
		hud.left.text="%02d"%scores[0]
		hud.right.text="%02d"%scores[1]
		for i in 2: hud["progress"+str(i)].size.x=155.*scores[i]/float(match_limit)
	hud.time.text="%02d:%02d"%[int(remaining)/60,int(remaining)%60]
	hud.name.text="TAK. BIÇAK    /    03" if weapon==-1 else GUNS[weapon][0]+"    /    "+("01" if not weapon else "02")
	hud.ammo.text="∞  /  ∞" if weapon==-1 else "%02d  /  %03d"%owned[weapon]
	hud.armor.text="YELEK %d%s"%[armor,"  •  KASK" if helmet else ""]
	hud.gear.text="[4] Bomba: %d   [5] Sis: %d   [6] Flaş: %d"%[he_count,smoke_count,flash_count]
	for i in 20:
		if weapon==-1: hud.clip[i].color=Color("ffffff")
		else: hud.clip[i].color=Color(("ffffff" if owned[weapon][0]>GUNS[weapon][3]*.2 else RED) if owned[weapon][0]*20>i*GUNS[weapon][3] else "364757")
	hud.kd.text="E / Ö    %d / %d      SERİ    %d"%[u.kills,u.deaths,streak]
	hud.msg.text=""
	hud.countdown_title.visible=warmup>0
	hud.countdown.visible=warmup>0
	if warmup>0:
		hud.countdown.text=str(ceili(warmup))
	elif u.dead>0: hud.msg.text="%s   •   YENİDEN DOĞUŞ    %.1f"%[last_attacker,u.dead]
	elif reload_time>0: hud.msg.text="ŞARJÖR DEĞİŞİYOR    %.1f"%reload_time
	elif weapon>=0 and owned[weapon][0]==0: hud.msg.text="[ R ]  ŞARJÖR" if owned[weapon][1] else "[ B ]   MERMİ AL"
	elif u.shield>0: hud.msg.text="KORUMA    %.1f"%u.shield
	elif br_mode:
		var dz=Vector2(u.b.position.x,u.b.position.z).distance_to(br_zone_center)
		if dz>br_zone_radius:
			hud.msg.text=L("⚠ ALAN DIŞINDASIN! GÜVENLİ ALANA GİR!","⚠ OUTSIDE SAFE ZONE! GET INSIDE!")
		else:
			for lt in br_loots:
				if lt.active and u.b.position.distance_to(lt.pos)<2.8:
					hud.msg.text=L("[ E ]  AL: ","[ E ]  PICK UP: ")+lt.label
					break
	elif feed_time>1.8 and feed.begins_with(NAMES[0]): hud.msg.text="+400 ₺    /    ELEME"
	var active_feed=[]
	for item in history:
		if item.t>elapsed: active_feed.append(item)
	for r in 3:
		var row=hud.feed_rows[r]
		if r<active_feed.size():
			var it=active_feed[r]
			row[0].show()
			row[1].text=str(it.killer)
			row[1].add_theme_color_override("font_color",Color(BLUE if int(it.kt)==0 else RED))
			row[2].set_meta("w",int(it.w))
			row[2].queue_redraw()
			row[3].text=str(it.victim)
			row[3].add_theme_color_override("font_color",Color(BLUE if int(it.vt)==0 else RED))
			row[4].visible=bool(it.hs)
		else:
			row[0].hide()
	var in_smk=0.0
	for s in smokes:
		var sd=cam.global_position.distance_to(s.n.position+Vector3.UP*1.4)
		if sd<4.8: in_smk=maxf(in_smk,clampf(1.0-(sd/4.8),0.0,0.96))
	hud.smoke_fog.visible=in_smk>0.02
	hud.smoke_fog.modulate.a=in_smk
	hud.blind.visible=blind_time>0
	hud.blind.modulate.a=clampf(blind_time*1.15,0.0,1.0)
	hud.hit.visible=hit>0
	hud.damage.visible=hurt>0
	hud.damage.modulate.a=maxf(0,hurt)
	hud.indicator.visible=hurt>-.35
	hud.indicator.rotation=damage_dir
	for item in hud.reticle:
		item[0].position=Vector2(640,360)-item[0].size*.5+item[1]*(ch_gap+kick*150+u.b.velocity.length()*.55)
		item[2].position=item[0].position-Vector2.ONE
	var tab_open=Input.is_key_pressed(KEY_TAB)
	board.visible=tab_open
	if not tab_open and not chat_open and mode=="play" and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	var now_s=Time.get_ticks_msec()*.001
	var active_chat=[]
	for cm in chat_log:
		if cm.t>now_s: active_chat.append(cm)
	for ci in 5:
		if ci<active_chat.size():
			var cm=active_chat[ci]
			var cteam=int(cm.team)
			hud.chat_lbls[ci].text=("• %s"%cm.msg) if cteam==-1 else ("%s: %s"%[cm.name,cm.msg])
			hud.chat_lbls[ci].add_theme_color_override("font_color",Color(GOLD if cteam==-1 else (BLUE if cteam==0 else RED)))
		else:
			hud.chat_lbls[ci].text=""
	hud.voice_lbl.text=("[ T ]  Mikrofon AÇIK" if voice_on else "[ T ]  Mikrofon Kapalı")+"   •   [ U ]  Sohbet"
	hud.voice_lbl.add_theme_color_override("font_color",Color("4ade80" if voice_on else "94a3b8"))
	hud.speak_lbl.text=("🔊  %s konuşuyor..."%speaking_name) if speaking_timer>0 else ""
	if board.visible:
		for i in br_active_count:
			var tu=units[i]
			var show_row=br_mode or online_room<0 or i==0 or i in remote_players.values()
			if i<tab_rows.size():
				tab_rows[i][0].get_parent().visible=show_row
				if not show_row: continue
				var tc=BLUE if (not br_mode and tu.team==0) else (GOLD if br_mode and i==0 else RED)
				tab_rows[i][0].color=Color(tc)
				tab_rows[i][1].text=NAMES[i]
				tab_rows[i][1].add_theme_color_override("font_color",Color(tc))
				tab_rows[i][2].text=(L("HAYATTA","ALIVE") if tu.hp>0 else L("ELENDİ","ELIM")) if br_mode else ("MAVİ" if tu.team==0 else "KIRMIZI")
				tab_rows[i][2].add_theme_color_override("font_color",Color("4ade80" if br_mode and tu.hp>0 else tc))
			tab_rows[i][3].text=str(tu.kills)
			tab_rows[i][4].text=str(tu.deaths)
			tab_rows[i][5].text="%.2f"%(float(tu.kills)/maxf(1.0,float(tu.deaths)))
			if online_room>=0:
				var p_ms=my_ping_ms if i==0 else int(player_pings.get(i,0))
				tab_rows[i][6].text=("%d ms"%p_ms) if p_ms>0 else "..."
				tab_rows[i][6].add_theme_color_override("font_color",Color("4ade80" if p_ms<65 else (GOLD if p_ms<140 else RED)))
			else:
				tab_rows[i][6].text="0 ms" if i==0 else "BOT"
				tab_rows[i][6].add_theme_color_override("font_color",Color("4ade80" if i==0 else "94a3b8"))
			if tab_rows[i].size()>7:
				tab_rows[i][7].visible=tu.b.visible or tu.kills>0 or tu.deaths>0

func finish():
	if br_mode:
		finish_br()
		return
	if not logged_user.is_empty():
		acc_matches+=1
		acc_xp+=40
		acc_maps[clampi(selected,0,6)]+=1
		acc_best_streak=maxi(acc_best_streak,best_streak)
		if scores[0]>scores[1]:
			acc_wins+=1
			acc_xp+=100
		save_account()
	clear("end")
	panel(282,36,716,644)
	label("BERABERE" if scores[0]==scores[1] else ("ZAFER" if scores[0]>scores[1] else "YENİLGİ"),338,68,45,GOLD)
	label("%02d    /    %02d"%scores,700,73,36)
	label("OYUNCU                                    ELEME                ÖLÜM",340,154,18)
	for i in 10:
		var y=197+i*35
		var c=BLUE if i<5 else RED
		label(NAMES[i],340,y,18,c)
		label(str(units[i].kills),620,y,18,c)
		label(str(units[i].deaths),790,y,18,c)
	label("En iyi seri    %d"%best_streak,340,543,16,GOLD)
	button("Tekrar oyna",340,580,280,57,start,true)
	button("Ana menü",644,580,280,57,menu)

func br_matchmaking_menu(request_new=true):
	clear("br_match")
	br_poll_timer=0.0
	if request_new:
		br_players_list=[]
		br_countdown=12
		if not logged_user.is_empty() and online_enabled and is_instance_valid(br_req):
			br_status_msg=L("Otomatik eşleştirme sunucusuna bağlanılıyor...","Connecting to matchmaking server...")
			br_req.cancel_request()
			br_req.request(server_url+"/api/br/matchmake",["Content-Type: application/json"],HTTPClient.METHOD_POST,"{}")
		else:
			br_room_id=-1
			br_status_msg=L("Çevrimdışı / Misafir Modu — 20 Kişilik Bot Arenası Hazır","Offline / Guest Mode — 20-Player Bot Arena Ready")
	panel(0,0,1280,720,"050c16cc")
	panel(240,86,800,548,"081523f6")
	panel(240,86,800,3,GOLD)
	label("///  "+L("1 KM × 1 KM HARİTA  •  20 OYUNCU","1 KM × 1 KM ARENA  •  20 PLAYERS"),284,114,13,GOLD)
	label(L("BATTLE ROYALE EŞLEŞTİRME","BATTLE ROYALE MATCHMAKING"),284,138,32,"ffffff")
	panel(284,190,712,1,"ffffff22")
	label(br_status_msg,284,210,16,"22d3ee")
	if br_room_id>=9000:
		label(L("Eşleşen Oyuncular: %d / 20   •   Başlangıç: %d sn","Matched Players: %d / 20   •   Starts in: %d s")%[br_players_list.size(),br_countdown],284,248,18,GOLD)
		var p_str=", ".join(br_players_list) if br_players_list.size()>0 else player_name
		var pl=label(L("Oyuncular: ","Players: ")+p_str,284,288,15,"cbd5e1")
		pl.custom_minimum_size=Vector2(712,0)
		pl.size=Vector2(712,80)
		pl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		label(L("Süre dolduğunda boş yerler akıllı botlarla 20 kişiye tamamlanır.","Empty slots will be filled with smart bots up to 20 when timer ends."),284,386,14,"94a3b8")
		button(L("Hemen Başlat (Botlarla)","Start Now (With Bots)"),284,536,300,48,func(): start_br(true),true)
	else:
		label(L("• 1000m × 1000m açık arazi, depolar, binalar ve siperler","• 1000m × 1000m open terrain, warehouses, buildings and cover"),284,264,16,"e2e8f0")
		label(L("• Daralan güvenli alan (Storm) ve yerden silah/ekipman yağmalama [E]","• Shrinking safe zone (Storm) and ground loot pickups [E]"),284,300,16,"e2e8f0")
		label(L("• Tek hayat: Son hayatta kalan #1 Zafer kazanır!","• Single life: Last survivor wins #1 Victory!"),284,336,16,"e2e8f0")
		button(L("BATTLE ROYALE BAŞLAT","START BATTLE ROYALE"),284,536,300,48,func(): start_br(false),true)
	button(L("Ana Menüye Dön","Back to Menu"),610,536,220,48,menu)

func _on_br_done(result,code,_h,body):
	if result!=HTTPRequest.RESULT_SUCCESS or code!=200:
		if mode=="br_match":
			br_status_msg=L("Sunucuya ulaşılamadı — Botlarla başlatabilirsin.","Server unreachable — You can start with bots.")
			br_matchmaking_menu(false)
		return
	var data=JSON.parse_string(body.get_string_from_utf8())
	if not (data is Dictionary) or not bool(data.get("ok",false)): return
	if data.has("room"):
		var rm=data.room
		br_room_id=int(rm.get("id",-1))
		br_seed=int(rm.get("zoneSeed",1337))
		br_countdown=int(rm.get("countdownSec",12))
		br_status_msg=L("Oda bulundu: ","Match found: ")+str(rm.get("name","Battle Royale"))
		ws_connect(br_room_id)
		if mode=="br_match": br_matchmaking_menu(false)
	elif data.has("playersCount"):
		br_players_list=data.get("players",[])
		br_countdown=int(data.get("countdownSec",0))
		br_seed=int(data.get("zoneSeed",br_seed))
		if bool(data.get("started",false)) and mode=="br_match":
			start_br(true)
		elif mode=="br_match":
			br_matchmaking_menu(false)

func start_br(is_online=false):
	br_mode=true
	br_active_count=20
	if is_online and br_room_id>=9000:
		online_room=br_room_id
		room_max_players=20
		my_team=0
	else:
		online_room=-1
		br_seed=randi()%90000+1000
	while units.size()<20:
		soldier(units.size())
	if is_instance_valid(bgm_player) and bgm_player.playing: bgm_player.stop()
	build_br_map()
	scores=[0,0]
	funds=0
	armor=0
	helmet=false
	he_count=0
	smoke_count=0
	flash_count=0
	blind_time=0.0
	for g in grenades:
		if is_instance_valid(g.n): g.n.queue_free()
	grenades.clear()
	for s in smokes:
		if is_instance_valid(s.n): s.n.queue_free()
	smokes.clear()
	owned={}
	refill(0)
	spare=0
	weapon=0
	history.clear()
	elapsed=0
	best_streak=0
	streak=0
	match_duration=420.0
	remaining=420.0
	warmup=8.0
	kick=0
	cam.fov=75
	hit=0
	hurt=-1
	feed_time=0
	br_zone_center=Vector2.ZERO
	br_zone_radius=480.0
	br_zone_dmg_cd=0.0
	for i in 20:
		units[i].team=i
		units[i].kills=0
		units[i].deaths=0
		units[i].weapon=0
		spawn(i)
	loading_screen()

func build_br_map():
	br_loots.clear()
	if is_instance_valid($Port): $Port.free()
	var port=Node3D.new()
	port.name="Port"
	port.set_meta("is_br",true)
	add_child(port)
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	var sky=Sky.new()
	sky.sky_material=ProceduralSkyMaterial.new()
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.fog_enabled=true
	env.fog_light_color=Color("8fb3cf")
	env.fog_density=0.0022
	var we=WorldEnvironment.new()
	we.name="World"
	we.environment=env
	port.add_child(we)
	var sun=DirectionalLight3D.new()
	sun.name="Sun"
	sun.rotation_degrees=Vector3(-48,35,0)
	sun.shadow_enabled=quality!=0
	port.add_child(sun)
	var g_body=StaticBody3D.new()
	g_body.collision_layer=1
	var g_col=CollisionShape3D.new()
	var g_shp=BoxShape3D.new()
	g_shp.size=Vector3(1000,2,1000)
	g_col.shape=g_shp
	g_col.position=Vector3(0,-1,0)
	g_body.add_child(g_col)
	var g_mesh=MeshInstance3D.new()
	var gm=BoxMesh.new()
	gm.size=Vector3(1000,2,1000)
	var gmat=StandardMaterial3D.new()
	gmat.albedo_color=Color("3a4f38")
	gmat.roughness=0.92
	gm.material=gmat
	g_mesh.mesh=gm
	g_mesh.position=Vector3(0,-1,0)
	g_body.add_child(g_mesh)
	port.add_child(g_body)
	var sea=MeshInstance3D.new()
	var sm=PlaneMesh.new()
	sm.size=Vector2(2400,2400)
	var smat=StandardMaterial3D.new()
	smat.albedo_color=Color("0e3a57")
	smat.roughness=0.2
	sm.material=smat
	sea.mesh=sm
	sea.position=Vector3(0,-0.6,0)
	port.add_child(sea)
	var rng=RandomNumberGenerator.new()
	rng.seed=br_seed
	var bmat=StandardMaterial3D.new()
	bmat.albedo_color=Color("64748b")
	bmat.roughness=0.85
	var cmat=StandardMaterial3D.new()
	cmat.albedo_color=Color("92400e")
	cmat.roughness=0.8
	for c_idx in 24:
		var cx=rng.randf_range(-410,410)
		var cz=rng.randf_range(-410,410)
		for p_idx in 4:
			var bx=cx+rng.randf_range(-18,18)
			var bz=cz+rng.randf_range(-18,18)
			var bw=rng.randf_range(4.0,11.0)
			var bh=rng.randf_range(2.6,7.5)
			var bd=rng.randf_range(4.0,11.0)
			var sb=StaticBody3D.new()
			sb.collision_layer=1
			sb.position=Vector3(bx,bh*0.5,bz)
			var cs=CollisionShape3D.new()
			var bs=BoxShape3D.new()
			bs.size=Vector3(bw,bh,bd)
			cs.shape=bs
			sb.add_child(cs)
			var mi=MeshInstance3D.new()
			var bm=BoxMesh.new()
			bm.size=Vector3(bw,bh,bd)
			bm.material=bmat if p_idx%2==0 else cmat
			mi.mesh=bm
			sb.add_child(mi)
			port.add_child(sb)
			if p_idx<2:
				var lpos=Vector3(bx+(bw*0.5+1.8),0.6,bz)
				var lkind=rng.randi_range(0,4)
				var lwep=rng.randi_range(2,11)
				var l_lbl=GUNS[lwep][0] if lkind==0 else (L("Yelek +50","Armor +50") if lkind==1 else (L("Kask","Helmet") if lkind==2 else (L("Sağlık Kiti +50","Medkit +50") if lkind==3 else L("Bomba Paketi","Grenade Pack"))))
				var lcol=Color("f5a623" if lkind==0 else ("38bdf8" if lkind in [1,2] else ("4ade80" if lkind==3 else "ff5945")))
				var lm=MeshInstance3D.new()
				var lbox=BoxMesh.new()
				lbox.size=Vector3(0.55,0.35,0.55)
				var lmat=StandardMaterial3D.new()
				lmat.albedo_color=lcol
				lmat.emission_enabled=true
				lmat.emission=lcol
				lmat.emission_energy_multiplier=1.4
				lbox.material=lmat
				lm.mesh=lbox
				lm.position=lpos
				port.add_child(lm)
				br_loots.append({"pos":lpos,"kind":lkind,"w":lwep,"label":l_lbl,"node":lm,"active":true})
	br_zone_wall=MeshInstance3D.new()
	var zmesh=CylinderMesh.new()
	zmesh.top_radius=1.0
	zmesh.bottom_radius=1.0
	zmesh.height=90.0
	zmesh.radial_segments=48
	zmesh.cap_top=false
	zmesh.cap_bottom=false
	var zmat=StandardMaterial3D.new()
	zmat.albedo_color=Color("ff443338")
	zmat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	zmat.cull_mode=BaseMaterial3D.CULL_DISABLED
	zmat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	zmesh.material=zmat
	br_zone_wall.mesh=zmesh
	br_zone_wall.position=Vector3(0,44,0)
	br_zone_wall.scale=Vector3(br_zone_radius,1,br_zone_radius)
	port.add_child(br_zone_wall)

func finish_br():
	br_mode=false
	br_active_count=10
	var alive_n=0
	for i in 20:
		if units[i].hp>0: alive_n+=1
	var won=units[0].hp>0 and alive_n<=1
	var rank=1 if won else clampi(alive_n+1,2,20)
	if not logged_user.is_empty():
		acc_matches+=1
		acc_xp+=60
		if won:
			acc_wins+=1
			acc_xp+=150
		save_account()
	clear("end")
	panel(320,120,640,460)
	label(L("#1 ZAFER!","#1 VICTORY!") if won else L("#%d / 20 ELENDİN","#%d / 20 ELIMINATED")%rank,370,164,42,GOLD if won else RED)
	label(L("Eleme: %d   •   Hayatta Kalma: %02d:%02d","Kills: %d   •   Survived: %02d:%02d")%[units[0].kills,int(elapsed)/60,int(elapsed)%60],370,242,20,"e2e8f0")
	button(L("Tekrar Eşleş","Matchmake Again"),370,450,250,54,br_matchmaking_menu,true)
	button(L("Ana Menü","Main Menu"),650,450,250,54,menu)

func open_chat():
	if not is_instance_valid(chat_input): return
	chat_open=true
	chat_input.text=""
	chat_input.show()
	chat_input.grab_focus()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func close_chat():
	chat_open=false
	if is_instance_valid(chat_input):
		chat_input.release_focus()
		chat_input.hide()
	if mode=="play": Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _unhandled_input(e):
	if mode=="play" and not chat_open and e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		equip(0 if weapon else spare)
	if e is InputEventKey and e.pressed and not e.echo:
		if chat_open:
			if e.keycode==KEY_ESCAPE: close_chat()
			return
		if mode in ["info","online","team_select","br_match"] and e.keycode==KEY_ESCAPE:
			menu()
			return
		if mode in ["shop","pause"] and e.keycode in [KEY_ESCAPE,KEY_B]:
			play()
			return
		if mode!="play": return
		match e.keycode:
			KEY_ESCAPE: pause_menu()
			KEY_B: shop()
			KEY_T: toggle_voice()
			KEY_U: open_chat()
			KEY_F:
				if Input.is_key_pressed(KEY_TAB):
					Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
			KEY_1: equip(0)
			KEY_2: equip(spare)
			KEY_3: equip(-1)
			KEY_4: throw_grenade(0)
			KEY_5: throw_grenade(1)
			KEY_E:
				if br_mode:
					for lt in br_loots:
						if lt.active and units[0].b.position.distance_to(lt.pos)<2.8:
							lt.active=false
							lt.node.hide()
							if lt.kind==0:
								refill(lt.w)
								spare=lt.w
								equip(lt.w)
							elif lt.kind==1: armor=mini(100,armor+50)
							elif lt.kind==2: helmet=true
							elif lt.kind==3: units[0].hp=mini(100,units[0].hp+50)
							elif lt.kind==4:
								he_count+=1; smoke_count+=1; flash_count+=1
							break
			KEY_6: throw_grenade(2)
			KEY_R: reload_gun()
	if mode=="play" and not chat_open and e is InputEventMouseMotion and units[0].hp>0:
		var f=sensitivity*cam.fov/75
		units[0].b.rotate_y(-e.relative.x*f)
		cam.rotation.x=clampf(cam.rotation.x-e.relative.y*f,-1.48,1.48)

func reload_gun():
	if weapon>=0 and reload_time<=0 and owned[weapon][0]<GUNS[weapon][3] and owned[weapon][1]>0:
		reload_time=GUNS[weapon][6]

func throw_grenade(gtype):
	if warmup>0 or units[0].dead>0: return
	if gtype==0 and he_count<=0: return
	if gtype==1 and smoke_count<=0: return
	if gtype==2 and flash_count<=0: return
	if gtype==0: he_count-=1
	elif gtype==1: smoke_count-=1
	else: flash_count-=1
	var o=cam.global_position-cam.global_basis.z*.6
	var v=-cam.global_basis.z*16.0+Vector3.UP*4.5
	spawn_grenade(gtype,o,v,true)
	if online_room>=0 and ws_peer.get_ready_state()==WebSocketPeer.STATE_OPEN:
		ws_peer.send_text(JSON.stringify({"type":"relay","kind":"throw","gt":gtype,"ox":o.x,"oy":o.y,"oz":o.z,"vx":v.x,"vy":v.y,"vz":v.z}))

func spawn_grenade(gtype,o,v,mine):
	var root=Node3D.new()
	add_child(root)
	root.position=o
	var metal="6b7a8a"
	if gtype==0:
		# Gercekci parca tesirli el bombasi (zeytin yesili govde + kirmizi serit + metal fuse + mandal + halka)
		var body=MeshInstance3D.new()
		var sp=SphereMesh.new()
		sp.radius=.095
		sp.height=.21
		body.mesh=sp
		var bmat=StandardMaterial3D.new()
		bmat.albedo_color=Color("3f4d36")
		bmat.roughness=.55
		bmat.metallic=.25
		body.material_override=bmat
		root.add_child(body)
		for ry in [-.035,.0,.035]:
			var band=MeshInstance3D.new()
			var bm=CylinderMesh.new()
			bm.top_radius=.098 if ry==0 else .092
			bm.bottom_radius=.098 if ry==0 else .092
			bm.height=.014
			band.mesh=bm
			var rmat=StandardMaterial3D.new()
			rmat.albedo_color=Color("b93829" if ry>.02 else "263020")
			band.material_override=rmat
			band.position.y=ry
			root.add_child(band)
		var neck=MeshInstance3D.new()
		var nm=CylinderMesh.new()
		nm.top_radius=.034; nm.bottom_radius=.042; nm.height=.06
		neck.mesh=nm
		neck.position.y=.115
		var nmat=StandardMaterial3D.new()
		nmat.albedo_color=Color(metal); nmat.metallic=.75; nmat.roughness=.3
		neck.material_override=nmat
		root.add_child(neck)
		block(root,"2a333d",Vector3(.055,.045,0),Vector3(.018,.13,.032)).rotation.z=-.18
		var ring=MeshInstance3D.new()
		var tm=TorusMesh.new()
		tm.inner_radius=.022; tm.outer_radius=.032
		ring.mesh=tm
		ring.position=Vector3(-.042,.125,0)
		ring.rotation.x=PI*.5
		var gmat=StandardMaterial3D.new()
		gmat.albedo_color=Color("d4af37"); gmat.metallic=.85; gmat.roughness=.25
		ring.material_override=gmat
		root.add_child(ring)
	else:
		# Gercekci sis / flas silindir kutusu
		var can=MeshInstance3D.new()
		var cm=CylinderMesh.new()
		cm.top_radius=.062; cm.bottom_radius=.062; cm.height=.22
		can.mesh=cm
		var cmat=StandardMaterial3D.new()
		cmat.albedo_color=Color("4a5968" if gtype==1 else "1f2b38")
		cmat.metallic=.45; cmat.roughness=.4
		can.material_override=cmat
		root.add_child(can)
		var stripe=MeshInstance3D.new()
		var sm=CylinderMesh.new()
		sm.top_radius=.064; sm.bottom_radius=.064; sm.height=.035
		stripe.mesh=sm
		stripe.position.y=.04
		var smat=StandardMaterial3D.new()
		smat.albedo_color=Color("cbd5e1" if gtype==1 else GOLD)
		stripe.material_override=smat
		root.add_child(stripe)
		block(root,metal,Vector3(0,.12,0),Vector3(.06,.03,.06))
		block(root,"2a333d",Vector3(.06,.04,0),Vector3(.016,.14,.03)).rotation.z=-.1
	grenades.append({"n":root,"type":gtype,"vel":v,"t":1.5 if gtype==0 else (1.1 if gtype==1 else 1.25),"mine":mine})

func spawn_fx(pos,kind):
	var root=Node3D.new()
	add_child(root)
	root.position=pos
	var p=GPUParticles3D.new()
	var pm=ParticleProcessMaterial.new()
	var mesh=SphereMesh.new()
	var mat=StandardMaterial3D.new()
	p.one_shot=true
	p.explosiveness=0.95
	if kind==0:
		# 1. Ates topu cekirdegi
		p.amount=64
		p.lifetime=0.65
		pm.direction=Vector3.UP
		pm.spread=180.0
		pm.initial_velocity_min=4.0
		pm.initial_velocity_max=13.0
		pm.gravity=Vector3(0,-4.0,0)
		pm.scale_min=0.8
		pm.scale_max=2.4
		mat.albedo_color=Color("ffaa33")
		mat.emission_enabled=true
		mat.emission=Color("ff5500")*4.5
		mesh.radius=0.22
		mesh.height=0.44
		# 2. Hizli kivilcim & sarapnel parcaciklari
		var spk=GPUParticles3D.new()
		var spm=ParticleProcessMaterial.new()
		var smesh=BoxMesh.new()
		var smat=StandardMaterial3D.new()
		spk.one_shot=true
		spk.explosiveness=1.0
		spk.amount=75
		spk.lifetime=0.85
		spm.particle_flag_align_y=true
		spm.direction=Vector3.UP
		spm.spread=180.0
		spm.initial_velocity_min=14.0
		spm.initial_velocity_max=28.0
		spm.gravity=Vector3(0,-16.0,0)
		smat.albedo_color=Color("ffd166")
		smat.emission_enabled=true
		smat.emission=Color("ff9900")*5.0
		smesh.size=Vector3(0.05,0.36,0.05)
		smesh.material=smat
		spk.process_material=spm
		spk.draw_pass_1=smesh
		spk.emitting=true
		root.add_child(spk)
		# 3. Yogun yukselen duman bulutu
		var dp=GPUParticles3D.new()
		var dpm=ParticleProcessMaterial.new()
		var dm=SphereMesh.new()
		var dmat=StandardMaterial3D.new()
		dp.one_shot=true
		dp.explosiveness=0.88
		dp.amount=36
		dp.lifetime=2.0
		dpm.direction=Vector3.UP
		dpm.spread=110.0
		dpm.initial_velocity_min=2.5
		dpm.initial_velocity_max=7.5
		dpm.gravity=Vector3(0,2.2,0)
		dmat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		dmat.albedo_color=Color(0.18,0.2,0.23,0.82)
		dm.radius=0.65
		dm.height=1.3
		dm.material=dmat
		dp.process_material=dpm
		dp.draw_pass_1=dm
		dp.emitting=true
		root.add_child(dp)
		# 4. Anlik patlama isigi
		var fl=OmniLight3D.new()
		fl.light_color=Color("ff8822")
		fl.light_energy=6.5
		fl.omni_range=12.0
		root.add_child(fl)
		get_tree().create_timer(0.18).timeout.connect(func():
			if is_instance_valid(fl): fl.hide()
		)
	else:
		p.amount=34
		p.lifetime=0.45
		pm.spread=180.0
		pm.initial_velocity_min=8.0
		pm.initial_velocity_max=18.0
		pm.gravity=Vector3.ZERO
		mat.albedo_color=Color("ffffff")
		mat.emission_enabled=true
		mat.emission=Color("e0f7ff")*4.0
		mesh.radius=0.1
		mesh.height=0.2
	mesh.material=mat
	p.process_material=pm
	p.draw_pass_1=mesh
	p.emitting=true
	root.add_child(p)
	get_tree().create_timer(1.7).timeout.connect(root.queue_free)

func get_smoke_tex():
	if smoke_tex: return smoke_tex
	var img=Image.create(64,64,false,Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var dx=(x-31.5)/31.5
			var dy=(y-31.5)/31.5
			var d=sqrt(dx*dx+dy*dy)
			var a=clampf(1.0-d,0.0,1.0)
			a=pow(a,1.2)*randf_range(0.88,1.0)
			img.set_pixel(x,y,Color(0.82,0.86,0.9,a))
	smoke_tex=ImageTexture.create_from_image(img)
	return smoke_tex

func spawn_smoke(pos):
	var root=Node3D.new()
	add_child(root)
	root.position=pos
	var tex=get_smoke_tex()
	# 1. Yogun taktik sis bulutu (yumusak billboarded QuadMesh)
	var sp=GPUParticles3D.new()
	var spm=ParticleProcessMaterial.new()
	var qm=QuadMesh.new()
	var smat=StandardMaterial3D.new()
	sp.amount=140
	sp.lifetime=3.8
	spm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	spm.emission_sphere_radius=2.1
	spm.direction=Vector3.UP
	spm.spread=145.0
	spm.initial_velocity_min=0.4
	spm.initial_velocity_max=1.4
	spm.gravity=Vector3(0,0.16,0)
	spm.scale_min=0.95
	spm.scale_max=1.6
	smat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	smat.albedo_texture=tex
	smat.albedo_color=Color(0.74,0.79,0.84,0.84)
	smat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.size=Vector2(4.4,4.4)
	qm.material=smat
	sp.process_material=spm
	sp.draw_pass_1=qm
	sp.emitting=true
	root.add_child(sp)
	# 2. Yukselen ince sis tutamlari
	var wp=GPUParticles3D.new()
	var wpm=ParticleProcessMaterial.new()
	var wqm=QuadMesh.new()
	var wmat=StandardMaterial3D.new()
	wp.amount=60
	wp.lifetime=3.0
	wpm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	wpm.emission_sphere_radius=0.8
	wpm.direction=Vector3.UP
	wpm.spread=40.0
	wpm.initial_velocity_min=0.7
	wpm.initial_velocity_max=1.6
	wpm.gravity=Vector3(0,0.32,0)
	wmat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	wmat.albedo_texture=tex
	wmat.albedo_color=Color(0.82,0.87,0.91,0.62)
	wmat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	wqm.size=Vector2(2.8,2.8)
	wqm.material=wmat
	wp.process_material=wpm
	wp.draw_pass_1=wqm
	wp.emitting=true
	root.add_child(wp)
	smokes.append({"n":root,"t":10.0})

func player(d):
	var u=units[0]
	var b=u.b
	var move=Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),0,float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	if trolls.reverse: move=-move
	if trolls.freeze: move=Vector3.ZERO
	var aim=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not trolls.disarm and not trolls.freeze
	var duck=Input.is_key_pressed(KEY_CTRL)
	var collider=b.get_child(0)
	if not duck and collider.shape.height<1.8:
		duck=not ray(b,b.position+Vector3.UP*1.18,b.position+Vector3.UP*1.92).is_empty()
	collider.shape.height=1.32 if duck else 1.88
	collider.position.y=collider.shape.height*.5
	cam.position.y=lerpf(cam.position.y,1.1 if duck else 1.62,.24)
	var sneak=Input.is_key_pressed(KEY_SHIFT)
	var speed=(2.2 if duck else (2.7 if sneak else (3.0 if aim else 5.8))+(1.2 if weapon==-1 else 0.0))*(0.28 if trolls.slow else 1.0)
	var vy=b.velocity.y-20*d
	if not trolls.freeze and not duck and b.is_on_floor() and Input.is_key_pressed(KEY_SPACE): vy=6.1
	b.velocity=b.basis*move.normalized()*speed+Vector3.UP*vy
	b.move_and_slide()
	u.step_cd-=d
	if b.is_on_floor() and move.length()>.1 and not sneak and not duck and not trolls.freeze and u.step_cd<=0.0:
		u.step_cd=.34 if weapon==-1 else .38
		u.step_a.stream=step_sound
		u.step_a.volume_db=-13
		u.step_a.pitch_scale=randf_range(.92,1.08)
		u.step_a.play()
	if trolls.spin: b.rotate_y(d*9.0)
	if reload_time>0:
		reload_time-=d
		if reload_time<=0:
			var count=mini(GUNS[weapon][3]-owned[weapon][0],owned[weapon][1])
			owned[weapon][0]+=count
			owned[weapon][1]-=count
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and u.cd<=0 and not trolls.freeze and not trolls.disarm:
		if weapon==-1: fire(0,cam.global_position,-cam.global_basis.z,-1)
		elif owned[weapon][0]>0: fire(0,cam.global_position,-cam.global_basis.z,weapon)
		else: reload_gun()
	var target_fov=(118.0+sin(elapsed*5.0)*10.0) if trolls.drunk else ((36. if weapon in [7,9] else 54.) if aim else float(zoom))
	cam.fov=lerpf(cam.fov,target_fov,.22)
	cam.rotation.z=sin(elapsed*3.5)*.22 if trolls.drunk else 0.0
	hud.scope.visible=aim and weapon in [7,9] and reload_time<=0
	gun.visible=not hud.scope.visible and not trolls.disarm
	var sway=sin(elapsed*13)*.009*move.length()
	var offset=Vector3(.0,-.11,-.52) if aim else Vector3(.22,-.213+sway,-.42)
	gun.position=gun.position.lerp((offset+Vector3.BACK*kick)*.22,.38)
	gun.rotation.x=-.65 if reload_time>0 else kick
	gun.get_node("Flash").visible=u.flash>0

func _physics_process(d):
	if banner_timer>0:
		banner_timer-=d
		if banner_timer<=0 and is_instance_valid(notify_layer):
			for c in notify_layer.get_children(): c.queue_free()
	if ws_peer.get_ready_state()!=WebSocketPeer.STATE_CLOSED:
		ws_peer.poll()
		while ws_peer.get_ready_state()==WebSocketPeer.STATE_OPEN and ws_peer.get_available_packet_count()>0:
			var raw=ws_peer.get_packet().get_string_from_utf8()
			var pkt=JSON.parse_string(raw)
			if typeof(pkt)==TYPE_DICTIONARY:
				match pkt.get("type",""):
					"notification": show_banner(str(pkt.get("title","BİLDİRİM")),str(pkt.get("message","")))
					"banned": force_ban(pkt.get("reason","Kural ihlali"))
					"troll":
						var act=str(pkt.get("action",""))
						match act:
							"freeze": trolls.freeze=true
							"launch": units[0].b.velocity.y=28.0
							"kill":
								units[0].hp=0
								units[0].dead=3.0
								units[0].b.hide()
								units[0].b.collision_layer=0
								units[0].deaths+=1
							"disarm":
								trolls.disarm=true
								if is_instance_valid(gun): gun.hide()
							"spin": trolls.spin=true
							"reverse": trolls.reverse=true
							"giant_fov": trolls.drunk=true
							"slowmo": trolls.slow=true
							"reset_kd":
								acc_kills=0
								acc_deaths=0
								units[0].kills=0
								units[0].deaths=0
								save_account()
							"stop": reset_trolls()
					"room_event":
						var ev_name=str(pkt.get("name","Oyuncu"))
						var ev_user=str(pkt.get("user",""))
						if pkt.get("action","")=="join":
							chat_log.append({"t":Time.get_ticks_msec()*.001+8.0,"name":"SİSTEM","team":-1,"msg":"%s odaya girdi."%ev_name})
							if chat_log.size()>5: chat_log.pop_front()
							show_banner("ODAYA KATILDI","%s odaya girdi."%ev_name)
						elif pkt.get("action","")=="leave":
							if remote_players.has(ev_user):
								var lslot=int(remote_players[ev_user])
								remote_players.erase(ev_user)
								remote_targets.erase(lslot)
								NAMES[lslot]=""
								units[lslot].b.hide()
								units[lslot].b.collision_layer=0
								units[lslot].hp=0
								units[lslot].dead=9999.0
							if voice_players.has(ev_user):
								voice_players[ev_user].queue_free()
								voice_players.erase(ev_user)
							chat_log.append({"t":Time.get_ticks_msec()*.001+8.0,"name":"SİSTEM","team":-1,"msg":"%s odadan ayrıldı."%ev_name})
							if chat_log.size()>5: chat_log.pop_front()
							show_banner("ODADAN AYRILDI","%s odadan ayrıldı."%ev_name)
					"pong":
						my_ping_ms=clampi(Time.get_ticks_msec()-int(pkt.get("t",Time.get_ticks_msec())),1,999)
					"room_sync":
						server_offset_ms=float(pkt.get("now",0))-Time.get_unix_time_from_system()*1000.0
						room_start_ms=float(pkt.get("roundStartAt",0))
						room_max_players=int(pkt.get("maxPlayers",10))
						match_limit=int(pkt.get("targetKills",30))
						match_duration=float(pkt.get("durationSec",300))
						if online_room>=0:
							for k in range(1,10):
								if not (k in remote_players.values()):
									units[k].b.hide()
									units[k].b.collision_layer=0
									units[k].hp=0
									units[k].dead=9999.0
					"relay":
						var from_id=str(pkt.get("from",""))
						if not from_id.is_empty():
							if not remote_players.has(from_id):
								var r_team=clampi(int(pkt.get("team",1)),0,1)
								var base_slot=1 if r_team==0 else 5
								var slot=base_slot+(remote_players.size()%(4 if r_team==0 else 5))
								remote_players[from_id]=slot
								NAMES[slot]=str(pkt.get("name",from_id))
							var rslot=int(remote_players[from_id])
							var ru=units[rslot]
							match pkt.get("kind",""):
								"state":
									NAMES[rslot]=str(pkt.get("name",NAMES[rslot]))
									ru.team=clampi(int(pkt.get("team",1)),0,1)
									player_pings[rslot]=int(pkt.get("ping",0))
									var rdead=float(pkt.get("dead",0.0))
									var rhp=int(pkt.get("hp",100))
									if ru.kill_lock>0.0:
										if rdead<=0.0 and rhp>0: continue
										ru.kill_lock=0.0
									var tpos=Vector3(float(pkt.get("x",0)),float(pkt.get("y",0)),float(pkt.get("z",0)))
									var try=float(pkt.get("ry",0))
									if not remote_targets.has(rslot) or ru.b.position.distance_to(tpos)>4.0:
										ru.b.position=tpos
										ru.b.rotation.y=try
									remote_targets[rslot]={"pos":tpos,"ry":try,"silent":bool(pkt.get("silent",false))}
									ru.dead=rdead
									ru.hp=rhp
									if rdead>0.0 or ru.hp<=0:
										ru.b.hide()
										ru.b.collision_layer=0
									else:
										ru.b.show()
										ru.b.collision_layer=2
								"hit":
									if str(pkt.get("target",""))==my_ws_uid and units[0].hp>0 and units[0].shield<=0.0:
										var dmg=int(pkt.get("dmg",0))
										var hw=int(pkt.get("w",0))
										var wname="El Bombası" if hw==-2 else ("Bıçak" if hw==-1 else GUNS[clampi(hw,0,GUNS.size()-1)][0])
										var aname=str(pkt.get("from_name",NAMES[rslot]))
										if not bool(pkt.get("hs",false)) and armor>0:
											var ad=mini(armor,roundi(dmg*.45))
											armor-=ad
											dmg-=ad
										elif bool(pkt.get("hs",false)) and helmet:
											dmg=roundi(dmg*0.65)
										units[0].hp-=dmg
										hurt=.22
										var inc=units[0].b.basis.inverse()*(ru.b.position-units[0].b.position)
										damage_dir=atan2(inc.x,-inc.z)
										last_attacker=aname+"   /   "+wname
										if units[0].hp<=0:
											units[0].hp=0
											units[0].dead=3.0
											units[0].b.hide()
											units[0].b.collision_layer=0
											units[0].deaths+=1
											ru.kills+=1
											scores[ru.team]+=1
											feed=aname+"   /   "+wname+"   /   "+NAMES[0]
											feed_time=3.0
											history.push_front({"t":elapsed+4.0,"killer":aname,"kt":ru.team,"w":hw,"victim":NAMES[0],"vt":units[0].team,"hs":bool(pkt.get("hs",false))})
											if history.size()>3: history.pop_back()
											streak=0
											funds+=200
											if not logged_user.is_empty(): acc_deaths+=1
								"fire":
									fire(rslot,Vector3(float(pkt.get("ox",0)),float(pkt.get("oy",0)),float(pkt.get("oz",0))),Vector3(float(pkt.get("dx",0)),float(pkt.get("dy",0)),float(pkt.get("dz",0))),int(pkt.get("w",0)))
								"throw":
									spawn_grenade(int(pkt.get("gt",0)),Vector3(float(pkt.get("ox",0)),float(pkt.get("oy",0)),float(pkt.get("oz",0))),Vector3(float(pkt.get("vx",0)),float(pkt.get("vy",0)),float(pkt.get("vz",0))),false)
								"chat":
									chat_log.append({"t":Time.get_ticks_msec()*.001+8.0,"name":str(pkt.get("name",NAMES[rslot])),"team":int(pkt.get("team",ru.team)),"msg":str(pkt.get("msg",""))})
									if chat_log.size()>5: chat_log.pop_front()
								"voice":
									speaking_name=str(pkt.get("name",NAMES[rslot]))
									speaking_timer=0.8
									play_voice(from_id,str(pkt.get("pcm","")),int(pkt.get("rate",16000)))
	if speaking_timer>0: speaking_timer-=d
	if voice_on and online_room>=0 and ws_peer.get_ready_state()==WebSocketPeer.STATE_OPEN and mic_capture:
		voice_timer+=d
		if voice_timer>=0.08:
			voice_timer=0.0
			var avail=mic_capture.get_frames_available()
			if avail>=1024:
				var buf=mic_capture.get_buffer(mini(avail,4096))
				var step=maxi(1,roundi(AudioServer.get_mix_rate()/16000.0))
				var out_n=buf.size()/step
				if out_n>0:
					var pcm=PackedByteArray()
					pcm.resize(out_n*2)
					var peak=0.0
					for k in out_n:
						var v=(buf[k*step].x+buf[k*step].y)*.5
						peak=maxf(peak,absf(v))
						pcm.encode_s16(k*2,clampi(int(v*32767.0),-32768,32767))
					if peak>0.012:
						speaking_name=player_name
						speaking_timer=0.4
						ws_peer.send_text(JSON.stringify({"type":"relay","kind":"voice","name":player_name,"rate":int(AudioServer.get_mix_rate()/step),"pcm":Marshalls.raw_to_base64(pcm)}))
	if online_room>=0 and mode in ["play","pause","shop"]:
		for rslot in remote_targets:
			var ru=units[int(rslot)]
			if ru.hp>0 and ru.b.visible:
				var rt=remote_targets[rslot]
				var dist=ru.b.position.distance_to(rt.pos)
				ru.b.position=ru.b.position.lerp(rt.pos,minf(1.0,d*18.0))
				ru.b.rotation.y=lerp_angle(ru.b.rotation.y,rt.ry,minf(1.0,d*18.0))
				var spd=clampf(dist*14.0,0.0,1.0)
				for j in 2: ru.legs[j].rotation.x=(1-2*j)*sin(Time.get_ticks_msec()*.012)*.58*spd
				ru.step_cd-=d
				if spd>.25 and not bool(rt.get("silent",false)) and ru.step_cd<=0.0:
					ru.step_cd=.38
					ru.step_a.stream=step_sound
					ru.step_a.volume_db=-8
					ru.step_a.pitch_scale=randf_range(.9,1.1)
					ru.step_a.play()
		if room_start_ms>0:
			var srv_elapsed=maxf(0.0,(Time.get_unix_time_from_system()*1000.0+server_offset_ms-room_start_ms)/1000.0)
			warmup=maxf(0.0,10.0-srv_elapsed)
			remaining=maxf(0.0,match_duration-maxf(0.0,srv_elapsed-10.0))
			elapsed=match_duration-remaining
		if ws_peer.get_ready_state()==WebSocketPeer.STATE_OPEN:
			ping_timer+=d
			if ping_timer>=2.0:
				ping_timer=0.0
				ws_peer.send_text(JSON.stringify({"type":"ping","t":Time.get_ticks_msec()}))
			relay_timer+=d
			if relay_timer>=0.033:
				relay_timer=0.0
				var pb=units[0].b
				var is_sil=Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_CTRL)
				ws_peer.send_text(JSON.stringify({"type":"relay","kind":"state","name":player_name,"team":my_team,"x":pb.position.x,"y":pb.position.y,"z":pb.position.z,"ry":pb.rotation.y,"w":weapon,"hp":units[0].hp,"dead":units[0].dead,"silent":is_sil,"ping":my_ping_ms}))
	if mode=="loading":
		load_timer=maxf(0.0,load_timer-d)
		var prog=1.0-(load_timer/10.0)
		var ang=prog*TAU*0.75
		$Vista.position=Vector3(cos(ang)*29.0,15.5,sin(ang)*29.0)
		$Vista.look_at(Vector3(0,2,0))
		load_bar.size.x=1280.0*prog
		load_lbl.text="%d sn  •  HARİTA HAZIRLANIYOR..."%ceili(load_timer)
		tip_lbl.text=TIPS[int((10.0-load_timer)/3.4)%TIPS.size()]
		if load_timer<=0.0:
			cam.make_current()
			shop()
		return
	if mode=="splash":
		splash_progress=minf(1.0,splash_progress+d*.32)
		var pct=int(splash_progress*100)
		var msg="ANTI-CHEAT KORUMASI BAŞLATILIYOR..." if pct<35 else ("OYUN DOSYALARI DOĞRULANIYOR..." if pct<70 else "YÜKLENİYOR...")
		splash_status.text="%s   %d%%"%[msg,pct]
		splash_bar.size.x=1280.0*splash_progress
		if splash_progress>=1.0: finish_splash()
		return
	if mode=="menu":
		$Vista.position=Vector3(-15+sin(Time.get_ticks_msec()*.00025)*7,14,35) if not selected else Vector3(-12+sin(Time.get_ticks_msec()*.00025)*7,15,20)
		$Vista.look_at(Vector3(4,2,3))
	if mode=="br_match" and br_room_id>=9000:
		br_poll_timer+=d
		if br_poll_timer>=1.5:
			br_poll_timer=0.0
			if is_instance_valid(br_req) and br_req.get_http_client_status()==HTTPClient.STATUS_DISCONNECTED:
				br_req.request("%s/api/br/status/%d"%[server_url,br_room_id])
	if not (mode in ["play","pause","shop"]): return
	if warmup>0:
		if online_room<0: warmup=maxf(0.0,warmup-d)
		if mode=="play": update_ui()
		return
	if online_room<0:
		remaining=maxf(0,remaining-d)
		elapsed=match_duration-remaining
	if not logged_user.is_empty(): acc_playtime+=d
	hit-=d
	if buy_timer>0.0: buy_timer=maxf(0.0,buy_timer-d)
	hurt-=d
	if blind_time>0: blind_time=maxf(0.0,blind_time-d)
	kick=maxf(0,kick-d*.88)
	feed_time-=d
	for gi in range(grenades.size()-1,-1,-1):
		var g=grenades[gi]
		g.t-=d
		g.vel.y-=18.0*d
		var np=g.n.position+g.vel*d
		var gr=ray(units[0].b,g.n.position,np)
		if not gr.is_empty():
			g.vel=g.vel.bounce(gr.normal)*.42
		else:
			g.n.position=np
		if g.vel.length()>.5:
			g.n.rotate_x(d*8.5)
			g.n.rotate_z(d*5.5)
		if g.type==0 and g.t>0.0:
			for tj in 10:
				var tv=units[tj]
				if tv.hp<=0 or tv.shield>0: continue
				if (g.mine and tv.team!=units[0].team) or (not g.mine and tj==0):
					if tv.b.position.distance_to(g.n.position)<2.2:
						g.t=0.0
						break
		if g.t<=0.0:
			var gp=g.n.position
			g.n.queue_free()
			grenades.remove_at(gi)
			if g.type==0:
				spawn_fx(gp,0)
				units[0].sound.stream=boom_sound
				units[0].sound.volume_db=-2
				units[0].sound.play()
				if g.mine:
					for tj in 10:
						var tv=units[tj]
						if tv.team==units[0].team or tv.hp<=0 or tv.shield>0: continue
						var dist=tv.b.position.distance_to(gp)
						if dist<7.5:
							var gdmg=120 if dist<3.2 else roundi(95.0*(1.0-dist/7.5))
							tv.hp-=gdmg
							hit=.16
							if online_room>=0 and ws_peer.get_ready_state()==WebSocketPeer.STATE_OPEN:
								for rk in remote_players:
									if int(remote_players[rk])==tj:
										ws_peer.send_text(JSON.stringify({"type":"relay","kind":"hit","target":rk,"dmg":gdmg,"hs":false,"w":-2,"from_name":player_name}))
										break
							if tv.hp<=0:
								tv.hp=0; tv.dead=3.; tv.kill_lock=2.5; tv.b.hide(); tv.b.collision_layer=0
								tv.deaths+=1; units[0].kills+=1; scores[units[0].team]+=1
								feed=NAMES[0]+"   /   El Bombası   /   "+NAMES[tj]
								feed_time=3.0
								history.push_front({"t":elapsed+4.0,"killer":NAMES[0],"kt":units[0].team,"w":-2,"victim":NAMES[tj],"vt":tv.team,"hs":false})
								if history.size()>3: history.pop_back()
								funds+=400; streak+=1; best_streak=maxi(best_streak,streak)
								if not logged_user.is_empty(): acc_kills+=1; acc_xp+=25
			elif g.type==1:
				spawn_smoke(gp)
			elif g.type==2:
				spawn_fx(gp,2)
				var dcam=cam.global_position.distance_to(gp)
				if dcam<18.0:
					var to_g=(gp-cam.global_position).normalized()
					if dcam<6.5 or (-cam.global_basis.z).dot(to_g)>0.1:
						blind_time=3.5
						if is_instance_valid(ring_player): ring_player.play()
	for si in range(smokes.size()-1,-1,-1):
		smokes[si].t-=d
		if smokes[si].t<=0.0:
			smokes[si].n.queue_free()
			smokes.remove_at(si)
	if br_mode and warmup<=0:
		br_zone_radius=maxf(25.0,br_zone_radius-d*1.8)
		if is_instance_valid(br_zone_wall):
			br_zone_wall.scale=Vector3(br_zone_radius,1,br_zone_radius)
		br_zone_dmg_cd-=d
		if br_zone_dmg_cd<=0.0:
			br_zone_dmg_cd=1.0
			for zi in br_active_count:
				var zu=units[zi]
				if zu.hp>0 and Vector2(zu.b.position.x,zu.b.position.z).distance_to(br_zone_center)>br_zone_radius:
					zu.hp-=6
					if zi==0: hurt=.25
					if zu.hp<=0:
						zu.hp=0; zu.dead=99999.0; zu.b.hide(); zu.b.collision_layer=0; zu.deaths+=1
	for i in br_active_count:
		var u=units[i]
		u.cd-=d
		u.flash-=d
		u.shield-=d
		if u.kill_lock>0.0: u.kill_lock=maxf(0.0,u.kill_lock-d)
		if u.dead>0:
			u.dead-=d
			if not br_mode and u.dead<=0 and (online_room<0 or i==0): spawn(i)
		elif i and (online_room<0 or (br_mode and not (i in remote_players.values()))):
			bot(i,d)
		elif i==0:
			if mode=="play" and not chat_open: player(d)
			else:
				u.b.velocity=Vector3(0,u.b.velocity.y-20*d,0)
				u.b.move_and_slide()
		if br_mode:
			var br_alive=0
			for bi in br_active_count:
				if units[bi].hp>0: br_alive+=1
			if units[0].hp<=0 or br_alive<=1 or remaining<=0:
				finish_br()
				return
		elif scores.max()>=match_limit or remaining<=0:
			finish()
			return
	if mode=="play": update_ui()


func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode=="play" and is_node_ready():
		pause_menu()

func scope_draw():
	var center=Vector2(640,360)
	var scope=hud.scope
	scope.draw_arc(center,537,0,TAU,128,Color("020811ba"),493,true)
	scope.draw_arc(center,293,0,TAU,128,Color("0b1018"),8,true)
	for v in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		scope.draw_line(center+v*19,center+v*293,Color.BLACK,2)
		for i in range(1,6):
			var p=center+v*i*39
			scope.draw_line(p-v.orthogonal()*5,p+v.orthogonal()*5,Color.BLACK,2)
