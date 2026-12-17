# encoding: UTF-8
require 'sketchup.rb'
module CJLivePath
  def self.corner(a,b,c,r)
    u=b.vector_to(a); v=b.vector_to(c)
    return [b] unless u.valid? && v.valid? && r>0
    angle=u.angle_between(v); n=v.cross(u)
    return [b] if !n.valid? || angle<0.001 || angle>Math::PI-0.001
    k=Math.tan(angle/2); d=[r/k,u.length,v.length].min
    p=b.offset(u,d); center=b.offset(u.normalize+v.normalize,d/Math.cos(angle/2))
    (0..24).map{|i| p.transform(Geom::Transformation.rotation(center,n,(Math::PI-angle)*i/24.0))}
  end
  class Tool
    def corners
      @p.each_index.map{|i| i>0 && i<@p.size-1 ? CJLivePath.corner(@p[i-1],@p[i],@p[i+1],effective(i)) : [@p[i]]}
    end
    def enableVCB?; true; end
    def getExtents; b=Geom::BoundingBox.new; @p.each{|p| b.add(p)}; b; end
    def onCancel(reason,v); @axis_group=nil; initialize; Sketchup.active_model.select_tool(nil); v.invalidate; end
    def getMenu(menu); menu.add_item('Ширина дорожки…'){ask_width}; menu.add_item('Завершить линию'){finish}; end
    def finish
      store_axis
    rescue StandardError => e
      UI.messagebox(e.message); nil
    end
  end
  unless file_loaded?(__FILE__)
    UI.menu('Plugins').add_item('CJ — Живая 3D-линия'){Sketchup.active_model.select_tool(Tool.new)}
    file_loaded(__FILE__)
  end
end
load File.join(__dir__, 'interaction.rb')
load File.join(__dir__, 'axis_store.rb')
load File.join(__dir__, 'road_width.rb')
load File.join(__dir__, 'mouse_controls.rb')
load File.join(__dir__, 'gizmo.rb')
load File.join(__dir__, 'diagnostics.rb')
load File.join(__dir__, 'segment_edit.rb')
load File.join(__dir__, 'axis_entry.rb')
