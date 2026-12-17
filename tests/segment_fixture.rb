require 'json'
out=ENV.fetch('CJ_SEG_TEST');UI.start_timer(1,false) do
 begin
 m=Sketchup.active_model;raise 'target' unless Process.pid!=37988 && File.identical?(m.path,File.join(out,'seed.skp')); load File.expand_path('../cj_live_path.rb',__dir__);v=m.active_view;v.camera=Sketchup::Camera.new([85,50,680],[85,50,350],Y_AXIS);t=CJLivePath::Tool.new;m.select_tool(t);ps=[[0,80,350],[40,30,360],[130,45,370],[165,95,355]].map{|p|Geom::Point3d.new(p)};t.instance_variable_set(:@p,ps);t.instance_variable_set(:@r,[0,12,14,0]);t.set_road_width(12);t.onKeyDown(9,1,0,v);mid=lambda{c=t.corners;s=v.screen_coords(Geom.linear_combination(0.5,c[1].last,0.5,c[2].first));[s.x,s.y]};x,y=mid.call;click=lambda{|xx,yy|t.onLButtonDown(0,xx,yy,v);t.onLButtonUp(0,xx,yy,v)};before=ps.dup;click.call(x,y);raise 'single inserted or moved' unless ps==before && t.instance_variable_get(:@seg)==2;t.onLButtonDown(0,x,y,v);t.onMouseMove(0,x+45,y+25,v);v.invalidate;v.refresh;v.refresh;v.write_image(filename:File.join(out,'drag.png'),source: :framebuffer);t.onLButtonUp(0,x+45,y+25,v);d=ps[1]-before[1];raise "scope #{[ps.size,ps.map{|p|p.to_a.map(&:to_f)},before.map{|p|p.to_a.map(&:to_f)},d.to_a.map(&:to_f),t.instance_variable_get(:@road_width)].inspect}" unless ps.size==4 && ps.first==before.first && ps.last==before.last && d.length>0.01 && d.z==0 && (0..2).all?{|j|((ps[2][j].to_f-before[2][j].to_f)-d[j].to_f).abs<1e-8} && t.instance_variable_get(:@road_width)==12
 c=t.corners.map(&:dup);x,y=mid.call;click.call(x,y);t.onLButtonDown(0,x,y,v);t.onLButtonDoubleClick(0,x,y,v);t.onLButtonUp(0,x,y,v);raise 'double count' unless ps.size==5 && t.instance_variable_get(:@node_sel)==2;nc=t.corners;raise 'changed shape' unless [nc[0],nc[1],nc[3],nc[4]]==c && nc[2].size==1 && nc[2].first.distance_to_line([c[1].last,c[2].first]).to_f.abs<0.00001;g=t.store_axis;raise 'save' unless CJLivePath.axis?(g);tt=CJLivePath.reopen(g);raise 'reopen' unless tt.instance_variable_get(:@p)==ps;result={ok:true,pid:Process.pid}
 rescue => e
 result={error:e.message,trace:e.backtrace.first(5)}
 ensure
 File.write(File.join(out,'report.json'),result.to_json)
 end
end
