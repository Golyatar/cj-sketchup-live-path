# encoding: UTF-8
load File.join(__dir__,'inner_join.rb')
module CJLivePath
  def self.cross2(a,b,c); (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]); end
  # Intersect projected triangles, then compare their elevations over the shared polygon.
  def self.mesh_contact?(a,b)
    aa=cross2(*a); bb=cross2(*b); return false if aa.abs<1e-7 || bb.abs<1e-7
    poly=a.map{|p|p[0,2]}; b.each_index do |i|
      u=b[i]; w=b[(i+1)%3]; out=[]; poly.each_index do |j|
        p=poly[j-1]; q=poly[j]; h=cross2(u,w,p)*(bb<0 ? -1 : 1); k=cross2(u,w,q)*(bb<0 ? -1 : 1)
        if (h>=0)!=(k>=0) then t=h/(h-k); out<<[p[0]+t*(q[0]-p[0]),p[1]+t*(q[1]-p[1])] end; out<<q if k>=0
      end; poly=out; return false if poly.size<3
    end
    return false if (1...poly.size-1).sum{|i|cross2(poly[0],poly[i],poly[i+1]).abs}<1e-6
    z=lambda{|tri,area,p| tri[0][2]+(tri[1][2]-tri[0][2])*cross2(tri[0],p,tri[2])/area+(tri[2][2]-tri[0][2])*cross2(tri[0],tri[1],p)/area}; dz=poly.map{|p|z.call(a,aa,p)-z.call(b,bb,p)}; return false unless dz.min<=0.001 && dz.max>=-0.001; poly.map{|p|[p[0],p[1],z.call(a,aa,p)]}
  end
  def self.road_report(points,width)
    rows=[]; issues={}; tris=[]; result={rows:rows,issues:issues,tris:tris,contacts:{}}; return result if width.to_f<=0 || points.size<2
    mark=lambda{|i,level,reason,side=nil|old=issues[i]; issues[i]=[level,reason,side] unless old && (old[0]==:red || level==:amber)}
    dirs=points.each_cons(2).with_index.map{|(a,b),i| n=Geom::Vector3d.new(b.x-a.x,b.y-a.y,0); if n.length<0.001 then mark.call(i,:red,'Вертикальный или нулевой участок'); nil else n.normalize end}
    points.each_with_index do |p,i|
      a=dirs[[0,i-1].max]; b=dirs[[i,dirs.size-1].min]; a||=b||X_AXIS; b||=a; n=Geom::Vector3d.new(-a.y-b.y,a.x+b.x,0); n=Geom::Vector3d.new(-a.y,a.x,0) unless n.valid?; n.normalize!; k=n.dot(Geom::Vector3d.new(-a.y,a.x,0)); if k<0.05 then mark.call([0,i-1].max,:red,'Резкий разворот');k=0.05 end
      d=width.to_f/(2*k);rows<<[p.offset(n,d),p.offset(n.reverse,d)]
    end
    repairs=trim_inner_loops(rows,points,dirs,width); result[:repairs]=repairs; boxes=[]; origin=points.first
    rows.each_cons(2).with_index do |(a,b),i|
      if dirs[i]
        run=(points[i+1]-points[i]).dot(dirs[i]); [0,1].each{|j|span=(b[j]-a[j]).dot(dirs[i]); if span<=0.001 then mark.call(i,:red,'Складка кромки',j) elsif span<run*0.15 then mark.call(i,:amber,'Кромка сжимается',j) end}
      end
      pair=if repairs.empty? then [[a[0],a[1],b[1]],[a[0],b[1],b[0]]] else p,q=points[i,2]; [[a[0],p,q],[a[0],q,b[0]],[p,a[1],b[1]],[p,b[1],q]] end; tris<<pair; local=pair.map{|tr|tr.map{|p|[p.x-origin.x,p.y-origin.y,p.z-origin.z].map(&:to_f)}};mark.call(i,:red,'Грань выродилась или перевернулась') if local.any?{|tr|cross2(*tr)<=1e-7}; pts=local.flatten(1); xs,ys,zs=pts.transpose;boxes<<[xs.min,xs.max,ys.min,ys.max,zs.min,zs.max,i,local]
    end
    sorted=boxes.sort_by(&:first); sorted.each_with_index do |a,j|
      k=j+1; while k<sorted.size
        b=sorted[k];break if b[0]>=a[1];k+=1;next if (a[6]-b[6]).abs<=1 || b[2]>=a[3] || b[3]<=a[2] || b[4]>a[5]+0.001 || b[5]<a[4]-0.001
        a[7].each{|t|b[7].each{|u|poly=mesh_contact?(t,u);next unless poly; world=poly.map{|x,y,z|Geom::Point3d.new(origin.x+x,origin.y+y,origin.z+z)}; [a,b].each{|s|mark.call(s[6],:red,'Наложение полос'); (result[:contacts][s[6]]||=[])<<world}}}
      end
    end; result
  end
  def self.road_rows(points,width)
    r=road_report(points,width); problem=r[:issues].values.find{|v|v.first==:red};raise ArgumentError,problem[1] if problem; r[:rows]
  end
  module RoadDiagnostics
    def current_report
      ps=corners.flatten; key=[:trim_join_v1,@road_width,ps.map{|p|p.to_a.map(&:to_f)}]; if @report_key!=key then @report=CJLivePath.road_report(ps,@road_width); if @missing_key==[@road_width,@p.map(&:to_a),@r] then Array(@missing_cells).each{|i|@report[:issues][i]=[:red,'Нет грани',nil]} end; @report_key=key end; @report
    end
    def set_road_width(w)
      raise ArgumentError,'Ширина не может быть отрицательной.' if w.to_f<0; @road_width=w.to_f; Sketchup.active_model.active_view.invalidate
    end
    def finish
      super
    end
    def road_preview(v)
      r=current_report; return if r[:rows].empty?; bad=r[:issues]; regular=[]; r[:tris].each_with_index{|tr,i| regular.concat(tr.flatten)}; v.drawing_color=Sketchup::Color.new(158,201,178,150);v.draw(GL_TRIANGLES,regular) unless regular.empty?; v.drawing_color='DarkGreen';v.line_width=2; [0,1].each{|j|v.draw(GL_LINE_STRIP,r[:rows].map{|row|row[j]})}
      return unless @edit
      labels=[]; captions=[]; bad.sort_by{|_,a|[a[0]==:red ? 0 : 1,a[2] ? 0 : 1]}.each do |i,(level,msg,side)|
        pix=lambda{|p|s=v.screen_coords(p);[s.x,s.y]}; tr=r[:tris][i];next unless tr; color=level==:red ? 'Crimson' : 'DarkOrange'; v.drawing_color=level==:red ? Sketchup::Color.new(220,35,55,105) : Sketchup::Color.new(250,160,0,100); a,b=r[:rows][i,2]; polys=if msg.start_with?('Наложение') then r[:contacts].fetch(i,[]) elsif side then [[a[side],b[side],Geom.linear_combination(0.90,b[side],0.10,b[1-side]),Geom.linear_combination(0.90,a[side],0.10,a[1-side])]] else tr end; polys.each{|poly| pts=poly.map(&pix);v.draw2d(GL_TRIANGLE_FAN,pts)};v.drawing_color=color;v.line_width=3; polys.each{|poly| v.draw2d(GL_LINE_LOOP,poly.map(&pix))}; x,y=pix.call(polys.first.first);next unless x.between?(0,v.vpwidth) && y.between?(0,v.vpheight);next if labels.any?{|xx,yy| (xx-x).abs<520 && (yy-y).abs<75}; labels<<[x,y]; captions<<[[[[x+12,v.vpwidth-msg.size*12-12].min,0].max,[[y+10,v.vpheight-32].min,0].max,msg.size*12+12,30],msg,color]
      end; captions.each{|rect,msg,color|badge(v,rect,msg,color)}
    end
  end
  Tool.prepend(RoadDiagnostics) unless Tool.ancestors.include?(RoadDiagnostics)
end
