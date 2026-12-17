# encoding: UTF-8
# Call only in an independently identified disposable SKP; loading is inert.
module CJAxisEntryFixture
  extend self
  def target(pid,path)
    m=Sketchup.active_model
    raise 'wrong sandbox' unless Process.pid==pid && m && !m.path.empty? && File.identical?(m.path,path)
    m
  end

  def prepare(pid,path,nested=false)
    m=target(pid,path)
    raise 'need root/native Select' unless m.active_path.nil? && m.tools.active_tool_id==21022
    raise 'fixture still present' if @group && @group.valid?
    load File.expand_path('../cj_live_path.rb',__dir__)
    @parent=[]
    if nested
      m.start_operation('Axis entry fixture container',true)
      box=m.entities.add_group; box.entities.add_line([0,0,0],[0,0,1]); m.commit_operation
      @parent=[box]; m.active_path=@parent
    end
    t=CJLivePath::Tool.new
    t.instance_variable_set(:@p,[[0,0,320],[80,0,320]].map{|p|Geom::Point3d.new(p)})
    t.instance_variable_set(:@r,[0,0]); @group=t.store_axis
    raise 'new default name' unless @group.name=='Ось трассы'
    @payload=CJLivePath.axis_data(@group)
    @group.persistent_id
  end

  # Programmatic entry; for the native trial double-click @group instead.
  def enter(pid,path)
    m=target(pid,path); raise 'context' unless Array(m.active_path)==@parent
    m.active_path=@parent+[@group]; :wait_for_ui
  end

  def check(pid,path)
    m=target(pid,path); t=m.tools.active_tool
    raise 'wrong editor/context' unless Array(m.active_path)==@parent && t.is_a?(CJLivePath::Tool) && t.instance_variable_get(:@axis_group)==@group
    t.onCancel(0,m.active_view)
    raise 'Esc changed axis/context' unless CJLivePath.axis_data(@group)==@payload && Array(m.active_path)==@parent
    [['Живая 3D-линия','Ось трассы'],['Custom test axis','Custom test axis']].each do |before,after|
      m.start_operation('Fixture name',true); @group.name=before; m.commit_operation
      id=@group.persistent_id; CJLivePath.reopen(@group).store_axis
      raise 'rebuild identity/name/context' unless @group.persistent_id==id && @group.name==after && Array(m.active_path)==@parent
    end
    :passed
  end

  def cleanup(pid,path)
    m=target(pid,path); raise 'unrelated context' unless Array(m.active_path)==@parent
    m.select_tool(nil) if m.tools.active_tool.is_a?(CJLivePath::Tool) && m.tools.active_tool.instance_variable_get(:@axis_group)==@group
    m.close_active unless @parent.empty?
    m.start_operation('Remove entry fixture',true); (@parent.first || @group).erase!; m.commit_operation
    @group=nil; @parent=nil; :removed
  end
end
