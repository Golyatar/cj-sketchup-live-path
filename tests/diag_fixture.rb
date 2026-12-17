require 'json'
out=ENV.fetch('CJ_DIAG_TEST'); UI.start_timer(1,false) do
 begin
 m=Sketchup.active_model;raise 'target' unless Process.pid!=37988 && File.identical?(m.path,File.join(out,'seed.skp')); load File.expand_path('../cj_live_path.rb',__dir__); pts=lambda{|a|a.map{|p|Geom::Point3d.new(p)}};report=lambda{|a,w|CJLivePath.road_report(pts.call(a),w)[:issues]};red=lambda{|h|h.values.any?{|a|a[0]==:red}}
 raise 'slope' unless report.call([[0,0,0],[100,0,52],[200,0,104]],25).empty?;raise 'vertical' unless red.call(report.call([[0,0,0],[0,0,50]],20));raise 'sharp' unless red.call(report.call([[0,0,0],[100,0,0],[5,3,0]],25));raise 'short' unless red.call(report.call([[0,0,0],[100,0,0],[100,5,0],[0,5,0]],30))
 cross=[[0,0,0],[100,100,0],[0,100,0],[100,0,0]];h=report.call(cross,10);raise "overlap #{h}" unless [0,2].all?{|i|h[i] && h[i][0]==:red};cross[2][2]=cross[3][2]=80;raise 'overpass' if red.call(report.call(cross,10)); t=CJLivePath::Tool.new; m.select_tool(t); nodes=pts.call([[0,0,350],[120,0,350],[120,120,350]]);t.instance_variable_set(:@p,nodes);t.instance_variable_set(:@r,[0,30,0]);t.set_road_width(22);g=t.store_axis;t=CJLivePath.reopen(g);old=CJLivePath.axis_data(g);v=m.active_view;v.camera=Sketchup::Camera.new([60,60,620],[60,60,350],Y_AXIS);t.set_road_width(55);raise 'amber' unless t.current_report[:issues].values.any?{|a|a[0]==:amber} && !red.call(t.current_report[:issues]);t.onReturn(v);raise 'amber commit' unless CJLivePath.axis_data(g)!=old;t=CJLivePath.reopen(g);old=CJLivePath.axis_data(g);t.set_road_width(68);raise 'fold' unless red.call(t.current_report[:issues]);t.onReturn(v);raise 'unsafe commit' unless CJLivePath.axis_data(g)==old && t.instance_variable_get(:@axis_group)==g;v.invalidate;v.refresh;v.refresh;v.write_image(filename:File.join(out,'diagnosis.png'),source: :framebuffer);t.onCancel(0,v);raise 'cancel' unless CJLivePath.axis_data(g)==old;t=CJLivePath.reopen(g);t.set_road_width(68);t.set_road_width(24);raise 'stale' unless t.current_report[:issues].empty?;t.onReturn(v);t=CJLivePath.reopen(g);raise 'restore' unless t.instance_variable_get(:@road_width)==24;result={ok:true,pid:Process.pid}
 rescue => e
 result={error:e.message,trace:e.backtrace.first(5)}
 ensure
 File.write(File.join(out,'report.json'),result.to_json)
 end
end
