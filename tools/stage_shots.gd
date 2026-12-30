# Dàn cảnh trong game thật (không nối mạng) rồi chụp ảnh cho màn hình chào và README.
# OUT=<thư mục> SHOTS=menu godot --path . --rendering-driver opengl3 --script tools/stage_shots.gd
# Chạy lại với SHOTS=readme. Sau đó: uv run tools/build_shots.py <thư mục>
extends SceneTree
var s; var gd; var ui; var room; var out=OS.get_environment("OUT"); var want=OS.get_environment("SHOTS").split(",")
var items=[]; var n=0
func add(id,gx,gy,flip=false,layer="floor",par="",elev=0.0,tog=false):
	n+=1; var it={"uid":"t%d"%n,"catalogId":id,"gx":gx,"gy":gy,"rotation":0,"flipped":flip,"layer":layer,"elevationPx":elev,"toggled":tog}
	if par!="": it["parentSurfaceUid"]=par
	items.append(it); return it
func on(p,id,dx,dy,flip=false): return add(id,p["gx"]+dx,p["gy"]+dy,flip,"surface",p["uid"],44)
func person(name,skin,gx,gy,facing,act="idle",it=null,slot="",status=""):
	var p=s.local_player.duplicate(true); p["id"]="p_"+name; p["name"]=name; p["outfit"]=skin; p["gx"]=float(gx); p["gy"]=float(gy); p["facing"]=facing; p["activity"]=act
	p["seatedOnItemUid"]=it["uid"] if it else ""; p["seatSlotId"]=slot; p["statusText"]=status
	s.players[p["id"]]=p; return p
func seat(name,skin,it,idx=0):
	var c=gd.get_catalog_item(it["catalogId"]); var sl=c["seatSlots"][idx]; var fl=it["flipped"]
	var m=gd.get_footprint_screen_metrics(c,float(it["gx"]),float(it["gy"]),fl)
	return person(name,skin,float(m["centroidGx"])+float(sl.get("offsetGy" if fl else "offsetGx",0)),float(m["centroidGy"])+float(sl.get("offsetGx" if fl else "offsetGy",0)),gd.mirror_facing_direction(sl["facing"]) if fl else sl["facing"],sl["activity"],it,sl["id"])
func snap(n2):
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png"%[out,n2]); print("SHOT ",n2)
func cam(z,px,py):
	room._cam_touched=true; room.cam_zoom=z; room.cam_pan=Vector2(px,py); room._update_camera_transform()
func _init():
	await process_frame
	var scene=load("res://node_2d.tscn").instantiate(); root.add_child(scene); current_scene=scene
	await process_frame
	root.mode=Window.MODE_WINDOWED; root.size=Vector2i(1920,1080)
	s=root.get_node("GameStore"); gd=root.get_node("GameData"); ui=root.find_child("UILayer",true,false); room=root.find_child("IsometricRoom",true,false)
	s.has_customized_character=true; s.show_profile_modal=false; s.local_player["name"]="Minh"; s.join_room("STUDY"); s.set_screen("game"); s.show_focus_panel=false; s.update_available=false
	s.set_process(false); s.server_awake=true; s._socket_connected=true
	var L=s.layout; L["floorMap"]=["WWWWWWWWW","WWWWWWWWW","WWCCCCCWW","WWCCCCCWW","WWCCCCCWW","WWWWWWWWW","WWWWWWWWW"]; L["walls"]=null; L.erase("walls"); L["wallTheme"]=OS.get_environment("WALL") if OS.has_environment("WALL") else "cream"; L["lightingMode"]="night"; L["rainEnabled"]=false
	var d1=add("double_desk",0,1); var d2=add("double_desk",0,3)
	on(d1,"desk_lamp",.35,.25); on(d1,"laptops",.55,.6); on(d1,"monitors",.45,1.45); on(d2,"laptops",.55,.5); on(d2,"book_stack",.35,1.1); on(d2,"desk_lamp",.35,1.75); on(d2,"coffee_mug",.7,1.45)
	var ch=[]
	for y in [1,2,3,4]: ch.append(add("chair_front",1,y))
	add("window_curtains",0,1,true,"wall","",65); add("wire_grid",0,3,true,"wall","",70); add("pegboard",0,4,true,"wall","",70)
	var so=add("sofa_iso",2.5,0); var so2=add("sofa_straight",5,0)
	add("hanging_decor",2,0,false,"wall","",120); add("window_curtains",5,0,false,"wall","",65); add("sunburst_clock",4,0,false,"wall","",100)
	add("metal_shelf",7,0); add("cabinet_tall",8,0)
	var t=add("table_glass_round_1",3,2); on(t,"coffee_mug",.4,.35); on(t,"prop_bunny_heart",.6,.65)
	var t2=add("table_glass_round_2",5,3); on(t2,"laptops",.5,.4); on(t2,"open_book",.6,.75)
	var m1=add("watermelon_mat",4,4); var m2=add("watermelon_mat",6,4)
	add("floor_clutter",7,6); add("prop_gift_box",8,2)
	L["items"]=items
	s.players.clear(); s.my_player_id="p_Minh"
	seat("Minh","c1",ch[0]); s.local_player=s.players["p_Minh"]
	seat("Linh","c4",ch[1]); seat("Kaito","c7",ch[3])
	seat("Vy","c5",so,0); seat("Khoa","c2",so,1); seat("Sora","c9",so2,1)
	seat("Hân","c11",m1); person("Leo","c3",6.5,4.5,"sw","sit_floor",m2,"mat_1"); person("Miu","c6",2.6,5.2,"se"); person("Na","c10",7.4,2.9,"sw")
	s.layout_changed.emit(); s.players_changed.emit(); s.state_changed.emit()
	await create_timer(.4).timeout
	if "readme" in want:
		for i in 12:
			root.get_node("AvatarRenderer").get_texture(root.get_node("AvatarRenderer").config_of({"outfit":"c%d"%(i+1)}),"idle_se").get_image().save_png("%s/cast_%d.png"%[out,i])
	if "readme" in want: # đổi cỡ cửa sổ, nên chạy riêng với "menu"
		ui.visible=false; room._avatar_ui_layer.visible=false
		cam(1.05,-30,60)
		for m in ["day","sunset","night"]:
			L["lightingMode"]=m; s.layout_changed.emit(); await snap("light_"+m)
		ui.visible=true; room._avatar_ui_layer.visible=true; s.connected=true
		for i3 in 1: 
			s.toast_message=""; s.is_host=true; L["lightingMode"]="sunset"; L["rainEnabled"]=false
			s.pomodoro["isRunning"]=true; s.pomodoro["remainingSec"]=1122
			s.todos=[]; s.add_todo("Ôn chương 3 giải tích"); s.add_todo("Viết dàn ý bài luận"); s.add_todo("Đọc 20 trang tiếng Anh")
			s.set_show_focus_panel(true); s.layout_changed.emit(); s.state_changed.emit()
		cam(1.05,-190,70); s.toast_message=""; s.state_changed.emit(); await snap("shot_focus")
		s.show_focus_panel=false; cam(1.05,-60,70); var t9=s.now_ms()
		for q in [["p_Linh","Còn 5 phút nữa nghỉ nhé!"],["p_Sora","Ai uống trà không?"],["p_Leo","Có mình!"]]:
			s.players[q[0]]["chatBubble"]={"text":q[1],"expiresAt":t9+60000}
		s.state_changed.emit(); await snap("shot_chat")
		for q in ["p_Linh","p_Sora","p_Leo"]: s.players[q].erase("chatBubble")
		s.build_mode=true; s.set_build_tab("living_room"); cam(.8,-40,-20); await snap("shot_build")
		s.build_mode=false; s.set_show_profile_modal(true); await snap("shot_avatar"); s.set_show_profile_modal(false)
		root.size=Vector2i(720,720); s.mini_mode=true; s.state_changed.emit()
		for i3 in 20: await process_frame
		cam(1.05,-40,90); await snap("shot_mini"); s.mini_mode=false
	if "menu" in want:
		ui.visible=false; room._avatar_ui_layer.visible=false
		# phòng chung: ngồi rải ở các khu, cứ ba ghế thì một người
		L=gd.create_default_room_layout("GENERAL","k"); s.layout=L; s.players.clear()
		var names=["Minh","Linh","Kaito","Vy","Khoa","Sora","Hân","Leo","Miu","Na","Bảo","An"]; var k=0; var c=0
		for it in L["items"]:
			if not (gd.get_catalog_item(it["catalogId"]).get("seatSlots",[]) as Array).is_empty():
				if k%3==0: seat(names[c%12]+str(c),"c%d"%(c%12+1),it); c+=1
				k+=1
		person("Minh","c1",19.5,22.5,"se"); person("Na","c10",17.5,17.4,"ne")
		s.layout_changed.emit(); s.players_changed.emit(); await create_timer(.4).timeout
		var at=func(z,gx,gy,h,px,py): cam(z,px-gd.grid_to_screen(gx,gy).x*z,py+root.get_visible_rect().size.y*.28-(gd.grid_to_screen(gx,gy).y-h)*z)
		at.call(.62,17.5,13.5,135,300,20)
		for m in ["day","sunset","night"]:
			L["lightingMode"]=m; s.layout_changed.emit(); await snap("menu_"+m)
		at.call(.5,17,15,100,0,0); L["lightingMode"]="day"; s.layout_changed.emit(); await snap("library")
		L["lightingMode"]="sunset"; s.layout_changed.emit(); root.size=Vector2i(1200,560)
		for i2 in 3: await process_frame
		at.call(1.0,17,12,135,0,-20); await snap("card_shared")
		for shop in [["STARTUP-OFFICE","card_office",9.6,5.4,60,20],["BIG-CORP","card_corp",13.0,5.0,60,20]]:
			s.layout=gd.create_default_room_layout(shop[0],"k"); s.layout["lightingMode"]="sunset"; s.players.clear(); k=0; c=0
			for it in s.layout["items"]:
				if not (gd.get_catalog_item(it["catalogId"]).get("seatSlots",[]) as Array).is_empty():
					if k%2==0: seat(names[c%12]+str(c),"c%d"%(c%12+1),it); c+=1
					k+=1
			s.layout_changed.emit(); s.players_changed.emit(); await create_timer(.3).timeout
			at.call(1.0,shop[2],shop[3],shop[4],0,shop[5]); await snap(shop[1])
		var pl=gd.create_personal_room_layout("ROOM_X","k","Minh"); s.layout=pl; pl["lightingMode"]="sunset"; pl["wallTheme"]="cream"
		s.players.clear(); var me=null
		for it in pl["items"]:
			if it["catalogId"]=="chair_front": me=it
		seat("Minh","c1",me); s.layout_changed.emit(); s.players_changed.emit(); await create_timer(.3).timeout
		cam(1.2,-60,-240); await snap("card_personal")
	quit()
