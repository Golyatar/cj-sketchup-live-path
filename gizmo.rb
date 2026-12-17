# encoding: UTF-8
module CJLivePath
  module Gizmo
    AXES={x:X_AXIS,y:Y_AXIS,z:Z_AXIS}.freeze unless const_defined?(:AXES,false)
    COLORS={x:'FireBrick',y:'ForestGreen',z:'RoyalBlue'}.freeze unless const_defined?(:COLORS,false)
    def initialize
      super; @move3=@width_entry=@ctrl_held=nil
    end
    def gizmo_handles(v)
      return {} unless @edit && @node_sel && (p=@p[@node_sel]); o=v.screen_coords(p); h={}; step=v.pixels_to_model(100,p)
      AXES.each do |k,n|
        s=v.screen_coords(p.offset(n,step)); dx=s.x-o.x; dy=s.y-o.y; len=Math.hypot(dx,dy)
        if len<5 then dx,dy=(k==:z ? [0,-1] : [1,0]); len=1 end
        h[k]=[o.x+dx/len*78,o.y+dy/len*78,dx/len,dy/len]
      end
      poly=plane_handle(v); unless poly.empty? then h[:xy]=[poly.sum{|a|a[0]}/4.0,poly.sum{|a|a[1]}/4.0] end; h
    end
    def plane_handle(v)
      return [] unless @edit && @node_sel && (p=@p[@node_sel]); scale=v.pixels_to_model(1,p)
      poly=[[12,12],[47,12],[47,47],[12,47]].map{|x,y|s=v.screen_coords(Geom::Point3d.new(p.x+x*scale,p.y+y*scale,p.z)); [s.x,s.y]}
      # Almost edge-on the plane is ambiguous; keep the independent axis arrows.
      area=(1..2).sum{|i|a,b,c=poly[0],poly[i],poly[i+1]; ((b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])).abs/2}; area>100 ? poly : []
    end
    def rect(v,i,kind)
      r=super; if @edit && i==@node_sel then s=v.screen_coords(@p[i]); r[0]=kind==:delete ? s.x-120 : s.x+92 end; r
    end
    def gizmo_hit(v,x,y)
      h=gizmo_handles(v); return nil if h.empty?; poly=plane_handle(v)
      unless poly.empty?
        crosses=poly.each_index.map{|i|a,b=poly[i],poly[(i+1)%4]; (b[0]-a[0])*(y-a[1])-(b[1]-a[1])*(x-a[0])}; return :xy if crosses.all?{|z|z>=-0.01} || crosses.all?{|z|z<=0.01}
      end
      o=v.screen_coords(@p[@node_sel]); nearest=AXES.keys.map{|k|tx,ty,dx,dy=h[k]; dist=(x-o.x)*dx+(y-o.y)*dy; d=Math.hypot(x-o.x-dist*dx,y-o.y-dist*dy); [dist.between?(20,83) ? d : Math.hypot(x-tx,y-ty),k]}.min_by(&:first);nearest[0]<=9 ? nearest[1] : nil
    end
    def begin_move(i,k,x,y,v,modal,newpoint=false)
      p=@p.fetch(i); @move3={i:i,k:k,orig:p,x:x,y:y,modal:modal,newpoint:newpoint}; @node_sel=i; @width_entry=@drag=@hot=@selected=@gesture=nil; @ip.clear
      Sketchup.vcb_label=k==:z ? 'ΔZ (м)' : 'Смещение'; v.invalidate
    end
    def update_move(x,y,v)
      a=@move3; p=a[:orig]; k=a[:k]; r0=v.pickray(a[:x],a[:y]); r=v.pickray(x,y)
      if k==:xy
        u=Geom.intersect_line_plane(r0,[p,Z_AXIS]); w=Geom.intersect_line_plane(r,[p,Z_AXIS]); return unless u && w; pos=Geom::Point3d.new(p.x+w.x-u.x,p.y+w.y-u.y,p.z)
      else
        n=AXES.fetch(k); s=v.screen_coords(p); b=v.screen_coords(p.offset(n,v.pixels_to_model(100,p))); near=Math.hypot(b.x-s.x,b.y-s.y)<12
        if near || n.parallel?(r0[1]) || n.parallel?(r[1]); delta=(a[:y]-y)*v.pixels_to_model(1,p)
        else; u=Geom.closest_points([p,n],r0).first; w=Geom.closest_points([p,n],r).first; delta=(w-u).dot(n); end
        pos=Geom::Point3d.new(p.x+n.x*delta,p.y+n.y*delta,p.z+n.z*delta)
      end
      @p[a[:i]]=pos; @move_tip=k==:xy ? 'XY' : "Δ#{k.to_s.upcase}: #{fmt_m((pos-p).dot(AXES[k]))} м"; @move_cursor=[x,y]; v.invalidate
    end
    def end_move(v); @move3=@move_tip=nil; Sketchup.vcb_label=''; v.invalidate; end
    def onKeyDown(key,repeat,flags,v)
      @ctrl_held=true if key==COPY_MODIFIER_KEY
      return true if @move3 && key==9
      @width_entry=nil if key==9; super
    end
    def onKeyUp(key,repeat,flags,v); @ctrl_held=false if key==COPY_MODIFIER_KEY; false; end
    def onMouseMove(f,x,y,v)
      if @move3 then update_move(x,y,v); return end
      @hover_handle=(@edit && !@drag && !@gesture && !@width_drag) ? gizmo_hit(v,x,y) : nil; super
    end
    def onLButtonDown(f,x,y,v)
      if @move3
        if @move3[:modal] then update_move(x,y,v); end_move(v) end; return
      end
      ctrl=@ctrl_held || (f & COPY_MODIFIER_MASK)!=0
      if ctrl && !@width_drag && !@gesture
        if !@edit
          @p.last ? @ip.pick(v,x,y,Sketchup::InputPoint.new(@p.last)) : @ip.pick(v,x,y); return unless @ip.valid?
          @p<<@ip.position; @r<<0; begin_move(@p.size-1,:z,x,y,v,true,true); return
        else
          i=@p.each_index.min_by{|j|s=v.screen_coords(@p[j]); Math.hypot(s.x-x,s.y-y)}; if i then s=v.screen_coords(@p[i]); if Math.hypot(s.x-x,s.y-y)<10 then begin_move(i,:z,x,y,v,true); return end end
        end
      end
      if @edit && !@gesture && !@width_drag && (k=gizmo_hit(v,x,y)); begin_move(@node_sel,k,x,y,v,false); return end
      @width_entry=nil; super
      if @width_drag then @width_entry=true; Sketchup.vcb_label='Полная ширина (м)'; Sketchup.vcb_value=fmt_m(@road_width) end
    end
    def onLButtonUp(f,x,y,v)
      if @move3 then unless @move3[:modal] then update_move(x,y,v); end_move(v) end; return end; super
    end
    def onUserText(text,v)
      return super unless @width_entry || @move3
      str=text.strip; num=str.match?(/\A[+-]?(?:\d+(?:[.,]\d*)?|[.,]\d+)\z/) ? str.tr(',','.').to_f.m : Sketchup.parse_length(str); raise ArgumentError,'Введите длину.' unless num
      if @move3
        a=@move3; return if a[:k]==:xy; p=a[:orig]; n=AXES[a[:k]]; @p[a[:i]]=Geom::Point3d.new(p.x+n.x*num,p.y+n.y*num,p.z+n.z*num); end_move(v)
      else
        set_road_width(num); @width_tip=@width_drag=nil; Sketchup.vcb_value=fmt_m(num)
      end
    rescue ArgumentError => e
      Sketchup.status_text=e.message; UI.beep
    end
    def onCancel(reason,v)
      if @move3 && reason==0
        a=@move3; if a[:newpoint] then @p.pop; @r.pop; @node_sel=nil else @p[a[:i]]=a[:orig] end; end_move(v); return
      end; super
    end
    def draw(v)
      super; h=gizmo_handles(v); unless h.empty?
        p=v.screen_coords(@p[@node_sel]); focus=@move3 ? @move3[:k] : @hover_handle; poly=plane_handle(v)
        unless poly.empty?
          v.drawing_color=focus==:xy ? Sketchup::Color.new(255,197,55,225) : Sketchup::Color.new(69,204,183,175); v.draw2d(GL_QUADS,poly); v.line_width=2;v.drawing_color=focus==:xy ? 'DarkGoldenrod' : 'DarkSlateGray';v.draw2d(GL_LINE_LOOP,poly)
        end
        AXES.each_key do |k|
          x,y,dx,dy=h[k]; color=focus==k ? 'Gold' : {x:'Crimson',y:'ForestGreen',z:'RoyalBlue'}[k]; shaft=[[p.x+6*dx,p.y+6*dy],[x-7*dx,y-7*dy]]; head=[[x+6*dx,y+6*dy],[x-10*dx-6*dy,y-10*dy+6*dx],[x-10*dx+6*dy,y-10*dy-6*dx]]
          v.drawing_color='White';v.line_width=5;v.draw2d(GL_LINES,shaft);v.line_width=3;v.draw2d(GL_LINE_LOOP,head);v.drawing_color=color;v.line_width=3;v.draw2d(GL_LINES,shaft);v.draw2d(GL_TRIANGLES,head)
        end
        ring=(0...16).map{|j|a=j*Math::PI/8; [p.x+4*Math.cos(a),p.y+4*Math.sin(a)]};v.drawing_color='White';v.draw2d(GL_POLYGON,ring);v.drawing_color='DarkSlateGray';v.line_width=1;v.draw2d(GL_LINE_LOOP,ring)
        v.tooltip='XY — перемещение без изменения высоты' if focus==:xy && !@move3
      end
      if @move3 && @move_tip && @move_cursor then x,y=@move_cursor; badge(v,[x+16,y+16,@move_tip.size*13+12,30],@move_tip,'MidnightBlue') end
    end
  end
  Tool.prepend(Gizmo) unless Tool.ancestors.include?(Gizmo)
end
