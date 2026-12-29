extends Control
var game
var walls=[]
var full=false
func setup(g,large=false):
    game=g
    full=large
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    size=Vector2(290,151) if full else Vector2(214,112)
    for n in g.get_node("Port/Collision").get_children():
        var s=n.shape.size
        if n.position.y+s.y/2<.15 or n.position.y-s.y/2>2:continue
        var footprint=Vector2(s.x,s.z)*size.x/96.
        walls.append(Rect2(map_pos(n.position)-footprint*.5,footprint))
    clip_contents=true
func map_pos(p):
    return size*.5+Vector2(p.x,p.z)*size.x/96.
func _draw():
    draw_rect(Rect2(Vector2.ZERO,size),Color("06111cd8" if full else "0a1825ed"))
    for i in 9:
        draw_line(Vector2(size.x*i/8,0),Vector2(size.x*i/8,size.y),Color("1c2e3d" if full else "243644"))
    for i in 5:
        draw_line(Vector2(0,size.y*i/4),Vector2(size.x,size.y*i/4),Color("1c2e3d" if full else "243644"))
    for w in walls:draw_rect(w,Color("6e8192" if full else "617485"))
    for i in 2:
        var p=map_pos(Vector3(0,0,-15 if i==0 else 16))
        draw_string(ThemeDB.fallback_font,p+Vector2(-4,5),"A" if i==0 else "B",0,-1,13,Color("f5a623" if full else "ffc04c"))
    for i in 10:
        var u=game.units[i]
        var pos=map_pos(u.b.position)
        if full:
            draw_circle(pos,3.5,Color("38bdf8" if u.team==0 else "ef4444"))
        elif u.hp>0:
            if i==0:
                var f=-u.b.basis.z
                var dir=Vector2(f.x,f.z)
                var side=dir.orthogonal()
                draw_colored_polygon(PackedVector2Array([pos+dir*8,pos-dir*5+side*5,pos-dir*3,pos-dir*5-side*5]),Color.WHITE)
            elif u.team==game.units[0].team or u.flash>-.65:
                draw_circle(pos,3,Color("50d8ff" if u.team==0 else "ff5945"))
    draw_rect(Rect2(Vector2.ZERO,size),Color("ffffff2c" if full else "728595"),false,1)
    if full:
        var cc=Color("38bdf8")
        var cl=14.0
        for pt in [[Vector2.ZERO,Vector2(1,1)],[Vector2(size.x,0),Vector2(-1,1)],[Vector2(0,size.y),Vector2(1,-1)],[size,Vector2(-1,-1)]]:
            draw_line(pt[0],pt[0]+Vector2(pt[1].x*cl,0),cc,2.2)
            draw_line(pt[0],pt[0]+Vector2(0,pt[1].y*cl),cc,2.2)
