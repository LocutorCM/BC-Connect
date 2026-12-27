extends Control
signal changed(value: Vector2)
var finger := -1
var value := Vector2.ZERO
func _ready():
 custom_minimum_size=Vector2(156,156)
 mouse_filter=Control.MOUSE_FILTER_STOP
 queue_redraw()
func _gui_input(e):
 if e is InputEventScreenTouch:
  if e.pressed and finger==-1:
   finger=e.index
   _move(e.position)
  elif not e.pressed and e.index==finger:
   finger=-1
   value=Vector2.ZERO
   changed.emit(value)
   queue_redraw()
 elif e is InputEventScreenDrag and e.index==finger:
  _move(e.position)
func _move(p):
 value=((p-size*0.5)/62.0).limit_length(1.0)
 changed.emit(value)
 queue_redraw()
func _draw():
 var c=size*0.5
 draw_circle(c,66,Color(0.02,0.06,0.1,0.62))
 draw_arc(c,66,0,TAU,64,Color(0.2,0.7,0.9,0.8),3)
 draw_circle(c+value*62,27,Color(0.08,0.48,0.68,0.95))
 draw_arc(c+value*62,27,0,TAU,48,Color(0.75,0.94,1),2)
