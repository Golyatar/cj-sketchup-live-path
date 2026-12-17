require 'json'
out=ENV.fetch('CJ_GIZMO_TEST'); UI.start_timer(1,false) do
 begin
  m=Sketchup.active_model; raise 'target' unless Process.pid!=37988 && File.identical?(m.path,File.join(out,'seed.skp')); load File.expand_path('../cj_live_path.rb',__dir__); v=m.active_view; v.camera=Sketchup::Camera.new([240,-300,600],[50,50,350],Z_AXIS); t=CJLivePath::Tool.new; m.select_tool(t); pts=[[0,0,350],[100,0,350],[100,100,350]].map{|p|Geom::Point3d.new(p)}; t.instance_variable_set(:@p,pts); t.instance_variable_set(:@r,[0,15,0]); screen=lambda{|p|s=v.screen_coords(p);[s.x,s.y]}; click=lambda{|x,y|t.onLButtonDown(0,x,y,v);t.onLButtonUp(0,x,y,v)}; t.onKeyDown(9,1,0,v);click.call(*screen.call(pts[1])); [:x,:y,:z,:xy].each do |k|
   x,y,dx,dy=t.gizmo_handles(v).fetch(k); before=pts[1]; t.onLButtonDown(0,x,y,v); xx=x+(dx||1)*25; yy=y+(dy||1)*25;t.onMouseMove(0,xx,yy,v);t.onLButtonUp(0,xx,yy,v); d=pts[1]-before;raise "axis #{k}" unless d.length>0.01 && (k==:xy ? d.z.abs<1e-6 : d.parallel?(CJLivePath::Gizmo::AXES[k]))
  end
  x,y,dx,dy=t.gizmo_handles(v)[:x];raise 'shaft' unless t.gizmo_hit(v,x-24*dx,y-24*dy)==:x
  poly=t.plane_handle(v);cen=t.gizmo_handles(v)[:xy];x=(cen[0]+poly[0][0])/2;y=(cen[1]+poly[0][1])/2;t.onMouseMove(0,x,y,v);raise 'face hit' unless t.gizmo_hit(v,x,y)==:xy; v.invalidate;v.refresh;v.refresh;v.write_image(filename:File.join(out,'face.png'),source: :framebuffer);z=pts[1].z;t.onLButtonDown(0,x,y,v);t.onMouseMove(0,x+45,y-20,v);t.onLButtonUp(0,x+45,y-20,v);raise 'height' unless pts[1].z==z
  result={ok:true,pid:Process.pid,center:cen}
 rescue => e
  result={error:e.message,trace:e.backtrace.first(5)}
 ensure
  File.write(File.join(out,'report.json'),result.to_json)
 end
end