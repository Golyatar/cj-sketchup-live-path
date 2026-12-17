require 'json'
out=ENV.fetch('CJ_GIZMO_TEST'); UI.start_timer(1,false) do
 begin
  m=Sketchup.active_model; raise 'target' unless Process.pid!=37988 && File.identical?(m.path,File.join(out,'seed.skp')); load File.expand_path('../cj_live_path.rb',__dir__); v=m.active_view; v.camera=Sketchup::Camera.new([240,-300,600],[50,50,350],Z_AXIS); t=CJLivePath::Tool.new; m.select_tool(t); pts=[[0,0,350],[100,0,350],[100,100,350]].map{|p|Geom::Point3d.new(p)}; t.instance_variable_set(:@p,pts); t.instance_variable_set(:@r,[0,15,0]); screen=lambda{|p|s=v.screen_coords(p);[s.x,s.y]}; click=lambda{|x,y|t.onLButtonDown(0,x,y,v);t.onLButtonUp(0,x,y,v)}; t.onKeyDown(9,1,0,v);click.call(*screen.call(pts[1])); [:x,:y,:z,:xy].each do |k|
   x,y,dx,dy=t.gizmo_handles(v).fetch(k); before=pts[1]; t.onLButtonDown(0,x,y,v); xx=x+(dx||1)*25; yy=y+(dy||1)*25;t.onMouseMove(0,xx,yy,v);t.onLButtonUp(0,xx,yy,v); d=pts[1]-before;raise "axis #{k}" unless d.length>0.01 && (k==:xy ? d.z.abs<1e-6 : d.parallel?(CJLivePath::Gizmo::AXES[k]))
  end
  x,y=screen.call(pts[1]); origin=pts[1]; t.onLButtonDown(COPY_MODIFIER_MASK,x,y,v); t.onLButtonUp(0,x,y,v);t.onMouseMove(0,x,y-40,v);click.call(x,y-40);raise 'edit elevator' unless pts[1].x==origin.x && pts[1].y==origin.y && pts[1].z>origin.z
  v.invalidate;v.refresh;v.refresh;v.write_image(filename:File.join(out,'gizmo.png'),source: :framebuffer);t.onKeyDown(9,1,0,v); x,y=screen.call([170,100,0]);t.onKeyDown(COPY_MODIFIER_KEY,1,0,v);click.call(x,y);t.onKeyUp(COPY_MODIFIER_KEY,1,0,v); p=pts.last;t.onUserText('0,5',v);raise 'new elevator' unless pts.size==4 && pts.last.x==p.x && pts.last.y==p.y && (pts.last.z-p.z-0.5.m).abs<0.00001
  t.onKeyDown(9,1,0,v);t.set_road_width(12); rows=CJLivePath.road_rows(t.corners.flatten,12); edge=Geom.linear_combination(0.5,rows[0][0],0.5,rows[1][0]); x,y=screen.call(edge);click.call(x,y);raise 'width target not selected' unless t.instance_variable_get(:@width_entry); t.onUserText('1,250',v);raise 'tight rejected' unless (t.instance_variable_get(:@road_width)-12).abs<v.pixels_to_model(2,pts.first);t.onUserText('0,350',v);raise 'width' unless (t.instance_variable_get(:@road_width)-0.35.m).abs<0.001; g=t.store_axis;t=CJLivePath.reopen(g);raise 'saved' unless (t.instance_variable_get(:@road_width)-0.35.m).abs<0.001;result={ok:true,pid:Process.pid}
 rescue => e
  result={error:e.message,trace:e.backtrace.first(5)}
 ensure
  File.write(File.join(out,'report.json'),result.to_json)
 end
end
