# encoding: UTF-8
require 'json'
module CJLivePath
  DICT='CJLivePath.Axis.v1' unless const_defined?(:DICT)
  def self.axis_data(g)
    g.get_attribute(DICT,'data') || g.definition.get_attribute(DICT,'data')
  end
  def self.axis?(g)
    g.is_a?(Sketchup::Group) && g.valid? && axis_data(g).is_a?(String)
  end
  def self.scale_of(t)
    x,y,z=[X_AXIS,Y_AXIS,Z_AXIS].map{|v| v.transform(t)}; s=x.length.to_f
    raise 'Редактирование оси с неравномерным масштабом не поддерживается.' unless s>1e-9 && [y,z].all?{|v|(v.length/s-1).abs<1e-6} && [[x,y],[y,z],[z,x]].all?{|a,b| a.normalize.dot(b.normalize).abs<1e-6}
    s
  end
  def self.reopen(g)
    m=Sketchup.active_model; raise 'Выберите незаблокированную ось в текущем контексте.' unless axis?(g) && !g.locked? && m.active_entities.include?(g)
    tool=Tool.new; tool.restore_axis(g); m.select_tool(tool); tool
  end
  class Tool
    def restore_axis(g)
      tr=Sketchup.active_model.edit_transform*g.transformation; s=CJLivePath.scale_of(tr)
      data=JSON.parse(CJLivePath.axis_data(g)); @p=data.fetch('nodes').map{|xyz| Geom::Point3d.new(xyz).transform(tr)}; @r=data.fetch('radii').map{|n|n*s}; @edit=true; @axis_group=g
      @road_width=data.fetch('width',0)*s; @basis=tr.to_a; @context=Sketchup.active_model.active_path
      @missing_cells=data.fetch('missing_cells',[]); @missing_key=[@road_width,@p.map(&:to_a),@r.dup]
    end
    def store_axis
      return if @p.size<2
      rows=current_report[:rows]; m=Sketchup.active_model; g=@axis_group
      if g
        raise 'Ось или её положение изменилось. Отмените правку.' unless CJLivePath.axis?(g) && !g.locked? && @context==m.active_path && m.active_entities.include?(g) && @basis==(m.edit_transform*g.transformation).to_a
        raise 'В группе есть сторонняя геометрия; перестроение отменено.' unless g.entities.all?{|e| (e.is_a?(Sketchup::Edge) && e.get_attribute(DICT,'owned')==true) || CJLivePath.road_group?(e)}
      end
      m.start_operation(g ? 'Изменить ось' : 'Создать ось',true)
      begin
        if g
          g.make_unique; g.entities.erase_entities(g.entities.to_a) unless g.entities.length==0
        else
          g=m.active_entities.add_group
        end
        g.name='Ось трассы' if g.name.empty? || g.name=='Живая 3D-линия'
        tr=m.edit_transform*g.transformation; s=CJLivePath.scale_of(tr); inv=tr.inverse
        edges=g.entities.add_curve(corners.flatten.map{|p|p.transform(inv)}); raise 'Не удалось построить ось.' if edges.empty?
        edges.each{|e|e.set_attribute(DICT,'owned',true)}
        missing=create_road(g,rows,inv,current_report[:tris]) || []; payload=JSON.generate({'missing_cells'=>missing,'width'=>@road_width.to_f/s,'nodes'=>@p.map{|p|p.transform(inv).to_a.map(&:to_f)},'radii'=>@r.map{|r|r.to_f/s}}); g.set_attribute(DICT,'data',payload); g.definition.set_attribute(DICT,'data',payload); m.commit_operation
      rescue StandardError
        m.abort_operation; raise
      end
      @axis_group=nil; initialize; m.select_tool(nil); m.active_view.invalidate; g
    end
  end
  def self.add_axis_menu(menu,selection)
    return unless selection.length==1 && axis?(selection.first)
    group=selection.first; menu.add_item('Редактировать ось') do
      begin
        reopen(group)
      rescue StandardError => e
        UI.messagebox(e.message)
      end
    end
  end
  unless @axis_handler
    @axis_handler=UI.add_context_menu_handler{|menu| add_axis_menu(menu,Sketchup.active_model.selection)}; @axis_handler=true
  end
end
