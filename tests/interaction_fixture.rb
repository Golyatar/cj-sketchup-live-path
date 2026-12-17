require 'json'
out = ENV.fetch('CJ_LIVE_PATH_TEST')
UI.start_timer(1,false) do
 begin
  m=Sketchup.active_model; raise 'wrong model' unless File.basename(m.path)=='live_path_test.skp' && Process.pid!=Integer(ENV.fetch('CJ_WORK_PID'))
  load File.expand_path('../cj_live_path.rb', __dir__); load File.join(__dir__, 'corner.rb')
  v=m.active_view; t=CJLivePath::Tool.new; m.select_tool(t)
  w=v.vpwidth; h=v.vpheight; click=lambda{|x,y| t.onLButtonDown(0,x,y,v); t.onLButtonUp(0,x,y,v)}
  [[0.25,0.55],[0.45,0.55],[0.52,0.34]].each{|x,y| click.call((x*w).to_i,(y*h).to_i)}
  pts=t.instance_variable_get(:@p); raise 'three points' unless pts.size==3
  raise 'slope' unless [[3,4,1,'+20.0%'],[3,4,-1,'-20.0%'],[3,4,0,'0.0%'],[0,0,1,'вертикаль']].all?{|x,y,z,s| CJLivePath.grade(ORIGIN,Geom::Point3d.new(x,y,z))==s}
  t.onKeyDown(9,1,0,v); click.call(20,20); raise 'edit appended' unless pts.size==3
  s=v.screen_coords(pts[1]); x=s.x+16; y=s.y-16; dx,dy=t.axis(1,v); click.call(x,y); t.onMouseMove(0,x+24*dx,y+24*dy,v); click.call(x+24*dx,y+24*dy); raise 'latched radius' unless t.effective(1)>0
  t.onLButtonDown(0,x,y,v); r=t.effective(1); t.onMouseMove(0,x+12*dx,y+12*dy,v); t.onLButtonUp(0,x+12*dx,y+12*dy,v); raise 'drag' unless t.effective(1)>r
  t.onUserText('100mm',v); raise 'numeric' unless (t.effective(1)-100.mm).abs<0.001
  a,b=t.corners[0].last,t.corners[1].first; mid=Geom.linear_combination(0.5,a,0.5,b); s=v.screen_coords(mid); click.call(s.x,s.y); raise 'split' unless pts.size==4
  t.onKeyDown(9,1,0,v); click.call((w*0.72).to_i,(h*0.48).to_i); raise 'continue' unless pts.size==5
  t.onKeyDown(9,1,0,v); v.invalidate; v.refresh; v.refresh; v.write_image(filename: File.join(out, 'edit2.png'),source: :framebuffer)
  before=m.entities.length; t.onReturn(v); raise 'commit' unless m.entities.length==before+1 && m.entities.grep(Sketchup::Group).any?{|g| g.name=='Ось трассы' && g.entities.grep(Sketchup::Edge).size>5}
  result={ok:true,pid:Process.pid,points:pts.size}
 rescue => e
  result={error:e.message,backtrace:e.backtrace.first(5)}
 ensure
  File.write(File.join(out, 'report2.json'),result.to_json)
 end
end