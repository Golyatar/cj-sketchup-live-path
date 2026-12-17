require 'json'
out=ENV.fetch('CJ_WIDTH_TEST'); UI.start_timer(1,false) do
 begin
  m=Sketchup.active_model; raise 'target' unless Process.pid!=37988 && File.identical?(m.path,File.join(out,'seed.skp')); load File.expand_path('../cj_live_path.rb',__dir__)
  pts=[[0,0,0],[150,0,0],[230,110,25]].map{|a|Geom::Point3d.new(a)}; t=CJLivePath::Tool.new; m.select_tool(t); t.instance_variable_set(:@p,pts); t.instance_variable_set(:@r,[0,35,0]); t.set_road_width(30); rows=CJLivePath.road_rows(t.corners.flatten,30); raise 'width' unless (rows.first.first.distance(rows.first.last)-30).abs<0.001 && rows.last.all?{|p|(p.z-25).abs<0.001}; begin; t.set_road_width(500); raise 'tight bend accepted'; rescue ArgumentError; end
  g=t.store_axis; road=lambda{|obj|obj.entities.grep(Sketchup::Group).select{|x|CJLivePath.road_group?(x)}}; raise 'mesh' unless road.call(g).size==1 && road.call(g).first.entities.grep(Sketchup::Face).length>=4
  t=CJLivePath.reopen(g); raise 'restored width' unless t.instance_variable_get(:@road_width)==30; t.set_road_width(20); t.onCancel(0,m.active_view); t=CJLivePath.reopen(g); raise 'cancel width' unless t.instance_variable_get(:@road_width)==30; t.set_road_width(15); t.store_axis; raise 'duplicate' unless road.call(g).size==1
  v=m.active_view; v.camera=Sketchup::Camera.new([120,-200,420],[120,40,0],Y_AXIS); v.zoom(g); v.refresh; v.refresh; v.write_image(filename:File.join(out,'road.png'),source: :framebuffer); t=CJLivePath.reopen(g); t.set_road_width(0); t.store_axis; raise 'zero' unless road.call(g).empty? && CJLivePath.axis?(g); result={ok:true,pid:Process.pid,sections:rows.length}
 rescue => e
  result={error:e.message,trace:e.backtrace.first(4)}
 ensure
  File.write(File.join(out,'report.json'),result.to_json)
 end
end
