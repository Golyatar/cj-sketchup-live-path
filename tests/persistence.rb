# encoding: UTF-8
require 'json'
out=ENV.fetch('CJ_AXIS_TEST_DIR'); phase=ENV.fetch('CJ_AXIS_PHASE'); report=File.join(out,"#{phase}.json")
UI.start_timer(1,false) do
 begin
  m=Sketchup.active_model; expected=File.join(out,phase=='create' ? 'seed.skp' : 'roundtrip.skp'); raise 'target' unless Process.pid!=ENV.fetch('CJ_WORK_PID').to_i && File.identical?(m.path,expected)
  load File.expand_path('../cj_live_path.rb',__dir__); d=CJLivePath::DICT
  if phase=='create'
    t=CJLivePath::Tool.new; m.select_tool(t); t.instance_variable_set(:@p,[[10,20,3],[110,20,3],[110,120,30]].map{|p|Geom::Point3d.new(p)}); t.instance_variable_set(:@r,[0,12,0]); g=t.store_axis; raise 'missing model state' unless CJLivePath.axis?(g); raise 'save' unless m.save(File.join(out,'roundtrip.skp')); File.write(report,{pid:Process.pid,id:g.persistent_id}.to_json)
  else
    id=JSON.parse(File.read(File.join(out,'create.json')))['id']; g=m.find_entity_by_persistent_id(id); data=g.get_attribute(d,'data'); count=m.entities.length
    open_axis=lambda{|obj| t=CJLivePath.reopen(obj); raise 'mode' unless t.instance_variable_get(:@edit); t}; t=open_axis.call(g); raise 'reload data' unless t.instance_variable_get(:@p)[2]==Geom::Point3d.new(110,120,30) && t.instance_variable_get(:@r)[1]==12
    t.instance_variable_get(:@r)[1]=7; t.onCancel(0,m.active_view); raise 'cancel' unless g.get_attribute(d,'data')==data && m.entities.length==count
    t=open_axis.call(g); t.instance_variable_get(:@r)[1]=9; t.onReturn(m.active_view); raise 'in place' unless g.valid? && g.persistent_id==id && m.entities.length==count && JSON.parse(g.get_attribute(d,'data'))['radii'][1]==9
    original=g.get_attribute(d,'data'); edge_shape=lambda{|obj| obj.entities.grep(Sketchup::Edge).map{|e|[e.start.position.to_a,e.end.position.to_a]}}; original_geom=edge_shape.call(g); copy=g.copy; copy.transform!(Geom::Transformation.translation([500,0,0])); t=open_axis.call(copy); raise 'copy transform' unless t.instance_variable_get(:@p)[0]==Geom::Point3d.new(510,20,3); t.instance_variable_get(:@r)[1]=5; t.store_axis; raise 'copy independence' unless g.get_attribute(d,'data')==original && edge_shape.call(g)==original_geom && edge_shape.call(copy)!=original_geom
    cid=copy.persistent_id; m.start_operation('Explode fixture axis',true); pieces=copy.explode; m.commit_operation; raise 'explode' unless !copy.valid? && pieces.any?{|e|e.is_a?(Sketchup::Edge)} && !pieces.any?{|e|CJLivePath.axis?(e)}; Sketchup.undo
    UI.start_timer(0.7,false) do
      begin
        restored=m.find_entity_by_persistent_id(cid); t=open_axis.call(restored); raise 'undo radius' unless t.instance_variable_get(:@r)[1]==5; File.write(report,{ok:true,pid:Process.pid,id:id,copy_id:cid,edges:original_geom.length}.to_json)
      rescue => e
        File.write(report,{error:e.message,trace:e.backtrace.first(4)}.to_json)
      end
    end
  end
 rescue => e
  File.write(report,{error:e.message,trace:e.backtrace.first(4)}.to_json)
 end
end
