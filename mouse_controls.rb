# encoding: UTF-8
module CJLivePath
  module MouseControls
    def initialize
      super; @node_sel=@guide=@width_drag=@width_tip=nil
    end
    def fmt_m(v); format('%.3f',v.to_f*0.0254).tr('.',','); end
    def conflict?(i); @r[i]-effective(i)>0.000001; end
    def tag(i); conflict?(i) ? "#{fmt_m(@r[i])} → #{fmt_m(effective(i))}" : fmt_m(effective(i)); end
    def rect(v,i,kind)
      s=v.screen_coords(@p[i]); kind==:delete ? [s.x-36,s.y-38,28,28] : [s.x+12,s.y-37,tag(i).size*13+18,30]
    end
    def inside?(x,y,r); a,b,w,h=r; x.between?(a,a+w) && y.between?(b,b+h); end
    def badge(v,r,label,color)
      x,y,w,h=r; v.drawing_color=color; v.draw2d(GL_QUADS,[[x,y],[x+w,y],[x+w,y+h],[x,y+h]]); v.draw_text([x+5,y+2],label,size:14,bold:true,color:'White')
    end
    def dist2d(v,x,y,a,b)
      p,q=[a,b].map{|z|v.screen_coords(z)}; dx=q.x-p.x; dy=q.y-p.y; len=dx*dx+dy*dy; return [1e9,0] if len<0.01
      t=[0,[1,((x-p.x)*dx+(y-p.y)*dy)/len].min].max; [Math.hypot(x-p.x-t*dx,y-p.y-t*dy),t]
    end
    def width_hit(v,x,y)
      ps=corners.flatten; return if ps.size<2
      if @road_width.to_f>0
        rows=current_report[:rows]; candidates=[]
        rows.each_cons(2).with_index{|(a,b),i| 2.times{|side| d,t=dist2d(v,x,y,a[side],b[side]); candidates<<[d,i,side,t] if d<=9}}; target=candidates.min; return unless target
        _,i,side,t=target; anchor=Geom.linear_combination(1-t,ps[i],t,ps[i+1]); a,b=ps[i,2]
      else
        nearest=ps.each_cons(2).with_index.map{|(a,b),i| [dist2d(v,x,y,a,b)[0],i]}.min; @guide=nearest[1] if nearest && nearest[0]<12
        return unless @guide && @guide+1<ps.size; a,b=ps[@guide,2]; mid=Geom.linear_combination(0.5,a,0.5,b); normal=Geom::Vector3d.new(a.y-b.y,b.x-a.x,0); return unless normal.valid?
        gap=v.pixels_to_model(26,mid); ga=a.offset(normal,gap); gb=b.offset(normal,gap); d,t=dist2d(v,x,y,ga,gb); return unless d<=9; anchor=Geom.linear_combination(1-t,a,t,b); side=0
      end
      normal=Geom::Vector3d.new(a.y-b.y,b.x-a.x,0); return unless normal.valid?; normal.normalize!; normal.reverse! if side==1
      [:width,anchor,normal]
    rescue ArgumentError
      nil
    end
    def hit(x,y,v)
      return [:delete,@node_sel] if @node_sel && @p.size>2 && inside?(x,y,rect(v,@node_sel,:delete))
      @p.each_index{|i|return [:radius,i] if i>0 && i<@p.size-1 && factor(i) && inside?(x,y,rect(v,i,:radius))}
      h=super; return h if h && [:radius,:node].include?(h.first); width_hit(v,x,y) || h
    end
    def onMouseMove(f,x,y,v)
      return super unless @width_drag
      anchor,n,initial,s0=@width_drag; ray=v.pickray(x,y); return if n.parallel?(ray[1]); q=Geom.closest_points([anchor,n],ray).first; new_w=[0,initial+2*((q-anchor).dot(n)-s0)].max
      begin
        set_road_width(new_w); @width_tip="Ширина: #{fmt_m(new_w)} м"
      rescue ArgumentError => e
        @width_tip=e.message
      end; @cursor=[x,y]; v.invalidate
    end
    def onLButtonDown(f,x,y,v)
      if @edit && !@gesture && !@drag
        h=hit(x,y,v)
        if h && h.first==:delete
          @p.delete_at(h[1]); @r.delete_at(h[1]); @hot=@selected=@node_sel=@guide=nil; v.invalidate; return
        elsif h && h.first==:width
          _,a,n=h; ray=v.pickray(x,y); return if n.parallel?(ray[1]); q=Geom.closest_points([a,n],ray).first; @width_drag=[a,n,@road_width.to_f,(q-a).dot(n)]; @width_tip="Ширина: #{fmt_m(@road_width)} м"; @cursor=[x,y]; @hot=@node_sel=@selected=nil; v.invalidate; return
        end
        @node_sel=(h && [:node,:split].include?(h.first)) ? h[1] : nil
      end; super
    end
    def onLButtonUp(f,x,y,v)
      if @width_drag then onMouseMove(f,x,y,v); @width_drag=@width_tip=nil; v.invalidate; return end; super
    end
    def draw(v)
      super; return unless @edit
      if @guide && @road_width.to_f==0
        p=corners.flatten; if @guide+1<p.size
          a,b=p[@guide,2]; n=Geom::Vector3d.new(a.y-b.y,b.x-a.x,0); if n.valid?
            gap=v.pixels_to_model(26,Geom.linear_combination(0.5,a,0.5,b)); v.line_stipple='-'; v.line_width=3; v.drawing_color='DarkGreen'; v.draw(GL_LINES,[a.offset(n,gap),b.offset(n,gap)]); v.line_stipple=''
          end
        end
      end
      (1...@p.size-1).each{|i|next unless factor(i); color=conflict?(i) ? 'Crimson' : (i==@selected ? 'SteelBlue' : 'DarkSlateGray'); badge(v,rect(v,i,:radius),tag(i),color); if conflict?(i) && corners[i].size>1 then v.drawing_color=color; v.line_width=4; v.draw2d(GL_LINE_STRIP,corners[i].map{|pt|s=v.screen_coords(pt); [s.x,s.y]}) end}
      badge(v,rect(v,@node_sel,:delete),'×','DarkSlateGray') if @node_sel && @p.size>2
      if @width_tip then x,y=@cursor; badge(v,[x+15,y+12,18+@width_tip.size*13,30],@width_tip,'DarkGreen') end
    end
  end
  Tool.prepend(MouseControls) unless Tool.ancestors.include?(MouseControls)
end
