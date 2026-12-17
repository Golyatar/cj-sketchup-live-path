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
  s=v.screen_coords(pts[1]); x=s.x+16; y=s.y-16; t.onLButtonDown(0,x,y,v); t.onMouseMove(0,x+24,y,v); t.onLButtonUp(0,x+24,y,v); raise 'drag radius' unless t.corners[1].size>2
  a,b=t.corners[0].last,t.corners[1].first; mid=Geom.linear_combination(0.5,a,0.5,b); s=v.screen_coords(mid); click.call(s.x,s.y); raise 'split' unless pts.size==4
  click.call((w*0.72).to_i,(h*0.48).to_i); raise 'continue' unless pts.size==5
  v.invalidate; v.refresh; v.refresh; v.write_image(filename: File.join(out, 'preview.png'),source: :framebuffer)
  before=m.entities.length; t.finish; raise 'commit' unless m.entities.length==before+1 && m.entities.grep(Sketchup::Group).any?{|g| g.name=='Ось трассы' && g.entities.grep(Sketchup::Edge).size>5}
  result={ok:true,pid:Process.pid,points:pts.size}
 rescue => e
  result={error:e.message,backtrace:e.backtrace.first(5)}
 ensure
  File.write(File.join(out, 'report.json'),result.to_json)
 end
end
