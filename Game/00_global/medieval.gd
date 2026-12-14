extends RefCounted
const GOLD=Color("eac183")
const EDGE=Color("9b7047")
static func frame(c:CanvasItem,r:Rect2=Rect2(8,6,464,258)):
	c.draw_rect(r,EDGE,false,1)
	var inner=r.grow(-4)
	c.draw_rect(inner,Color(EDGE,.45),false,1)
	for sx in [-1,1]:
		for sy in [-1,1]:
			var p=inner.get_center()-inner.size*Vector2(sx,sy)*.5
			var x=Vector2(sx,0)
			var y=Vector2(0,sy)
			c.draw_polyline(PackedVector2Array([p+x*34,p,p+y*27]),GOLD,1)
			c.draw_polyline(PackedVector2Array([p+x*20,p+(x+y)*6,p+y*20]),GOLD,1)
static func title(c:CanvasItem,at:Vector2,gap:float,length:float):
	for side in [-1,1]:
		var p=at+Vector2(gap*side,0)
		c.draw_line(p,p+Vector2(length*side,0),EDGE,1)
		c.draw_colored_polygon(PackedVector2Array([p+Vector2(-5,0),p+Vector2(0,-3),p+Vector2(5,0),p+Vector2(0,3)]),GOLD)
