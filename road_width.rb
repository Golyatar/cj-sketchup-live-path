# encoding: UTF-8
module CJLivePath
  def self.road_rows(points,width)
    return [] unless width.to_f>0 && points.size>=2
    dirs=points.each_cons(2).map do |a,b|
      d=Geom::Vector3d.new(b.x-a.x,b.y-a.y,0); raise ArgumentError,'На вертикальном участке нельзя определить ширину в плане.' if d.length<0.001; d.normalize
    end
    rows=points.each_with_index.map do |p,i|
      a=dirs[[i-1,0].max]; b=dirs[[i,dirs.size-1].min]; n=Geom::Vector3d.new(-a.y-b.y,a.x+b.x,0); raise ArgumentError,'Разворот оси слишком резкий.' unless n.valid?; n.normalize!; k=n.dot(Geom::Vector3d.new(-a.y,a.x,0)); raise ArgumentError,'Разворот оси слишком резкий.' if k<0.05
      d=width.to_f/(2*k); [p.offset(n,d),p.offset(n.reverse,d)]
    end
    rows.each_cons(2).with_index{|(a,b),i| raise ArgumentError,'Ширина слишком велика для внутреннего поворота.' unless [0,1].all?{|j|(b[j]-a[j]).dot(dirs[i])>0.001}}
    rows
  end
  def self.road_group?(g)
    g.is_a?(Sketchup::Group) && g.get_attribute(DICT,'road')==true && g.entities.all?{|e| (e.is_a?(Sketchup::Face)||e.is_a?(Sketchup::Edge)) && e.get_attribute(DICT,'mesh')==true}
  end
  class Tool
    def set_road_width(w)
      raise ArgumentError,'Ширина не может быть отрицательной.' unless w.to_f>=0
      CJLivePath.road_rows(corners.flatten,w); @road_width=w.to_f; Sketchup.active_model.active_view.invalidate
    end
    def ask_width
      a=UI.inputbox(['Полная ширина (0 — только ось):'],[(@road_width || 0).to_l],'Ширина дорожки'); set_road_width(a.first) if a
    rescue ArgumentError => e
      UI.messagebox(e.message)
    end
    def road_preview(v)
      return unless @road_width.to_f>0
      rows=CJLivePath.road_rows(corners.flatten,@road_width); return if rows.empty?
      tri=rows.each_cons(2).flat_map{|a,b|[a[0],a[1],b[1],a[0],b[1],b[0]]}; v.drawing_color=Sketchup::Color.new(158,201,178,150); v.draw(GL_TRIANGLES,tri); v.drawing_color='DarkGreen'; v.line_width=2; [0,1].each{|j|v.draw(GL_LINE_STRIP,rows.map{|r|r[j]})}
    rescue ArgumentError => e
      v.draw_text([20,30],e.message,color:'Crimson',bold:true)
    end
    def create_road(g,rows,inv,mesh=nil)
      return if rows.empty?; sub=g.entities.add_group; sub.name='Поверхность дорожки'; sub.set_attribute(DICT,'road',true); es=sub.entities; missing=[]
      (mesh || rows.each_cons(2).map{|a,b|[[a[0],a[1],b[1]],[a[0],b[1],b[0]]]}).each_with_index{|cell,i| cell.each{|tri| pts=tri.map{|pt|pt.transform(inv)}; begin; f=pts.uniq.length==3 && es.add_face(pts); rescue ArgumentError; f=nil; end; unless f then missing<<i; next end; f.material=Sketchup::Color.new(185,185,185); f.back_material=f.material}}
      es.each{|e|e.set_attribute(DICT,'mesh',true); if e.is_a?(Sketchup::Edge) && e.faces.size==2 then e.soft=true; e.smooth=true end}; missing.uniq
    end
  end
end
