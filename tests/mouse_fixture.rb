require 'json'
out=ENV.fetch('CJ_MOUSE_TEST'); UI.start_timer(1,false) do
 begin
  m=Sketchup.active_model; raise 'target' unless Process.pid!=37988 && File.identical?(m.path,File.join(out,'seed.skp')); load File.expand_path('../cj_live_path.rb',__dir__)
  pts=[[0,0,350],[100,0,350],[100,100,350]].map{|p|Geom::Point3d.new(p)}; t=CJLivePath::Tool.new; m.select_tool(t); t.instance_variable_set(:@p,pts); t.instance_variable_set(:@r,[0,0,0]); v=m.active_view; v.camera=Sketchup::Camera.new([50,50,620],[50,50,350],Y_AXIS); t.onKeyDown(9,1,0,v); screen=lambda{|p| s=v.screen_coords(p); [s.x,s.y]}; click=lambda{|x,y|t.onLButtonDown(0,x,y,v);t.onLButtonUp(0,x,y,v)}
  x,y=screen.call([35,0,350]); t.onMouseMove(0,x,y,v); n=Y_AXIS; gap=v.pixels_to_model(26,pts[0]); x,y=screen.call(Geom::Point3d.new(35,gap,350)); raise 'ghost' unless t.hit(x,y,v).first==:width; t.onLButtonDown(0,x,y,v); x,y=screen.call([35,gap+9,350]); t.onMouseMove(0,x,y,v); t.onLButtonUp(0,x,y,v); w=t.instance_variable_get(:@road_width);raise "width #{w}" unless (w-18).abs<v.pixels_to_model(3,pts[1])
  x,y=screen.call([35,-9,350]);raise 'real edge' unless t.hit(x,y,v).first==:width;t.onLButtonDown(0,x,y,v);x,y=screen.call([35,-12,350]);t.onLButtonUp(0,x,y,v);raise 'second side' unless (t.instance_variable_get(:@road_width)-24).abs<v.pixels_to_model(3,pts[1])
  x,y=screen.call([35,0,350]);click.call(x,y);raise 'split' unless pts.size==4; a,b,ww,hh=t.rect(v,1,:delete);click.call(a+ww/2,b+hh/2);raise 'delete' unless pts.size==3 && pts[1]==Geom::Point3d.new(100,0,350)
  a,b,ww,hh=t.rect(v,1,:radius);click.call(a+ww/2,b+hh/2);t.onUserText('2540mm',v);raise t.tag(1) unless t.tag(1)=='2,540 → 1,245';v.invalidate;v.refresh;v.refresh;v.write_image(filename:File.join(out,'handles.png'),source: :framebuffer); pts[0]=Geom::Point3d.new(-200,0,350);pts[2]=Geom::Point3d.new(100,300,350);raise 'recover' unless t.tag(1)=='2,540';g=t.store_axis; t=CJLivePath.reopen(g);raise 'persist' unless t.tag(1)=='2,540' && (t.instance_variable_get(:@road_width)-24).abs<v.pixels_to_model(3,pts[1]); result={ok:true,pid:Process.pid}
 rescue => e
 result={error:e.message,trace:e.backtrace.first(4)}
 ensure
 File.write(File.join(out,'report.json'),result.to_json)
 end
end
