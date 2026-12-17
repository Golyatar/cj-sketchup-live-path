# encoding: UTF-8
module CJLivePath
  module SegmentEdit
    def initialize
      super; @seg=@seg_press=nil
    end
    def onLButtonDown(flags,x,y,v)
      if @edit && !@move3 && !@gesture && !@width_drag && !@drag && !gizmo_hit(v,x,y)
        h=hit(x,y,v)
        if h && h.first==:split
          _,i,q=h; @seg=i; @seg_press={index:i,xy:[x,y],q:q,a:@p[i-1],b:@p[i],moved:false}; @node_sel=@width_entry=@selected=nil;@hot=h; v.invalidate;return
        end
      end
      @seg=@seg_press=nil;super
    end
    def onMouseMove(flags,x,y,v)
      a=@seg_press; return super unless a
      x0,y0=a[:xy]; return if !a[:moved] && Math.hypot(x-x0,y-y0)<4
      plane=[a[:q],Z_AXIS]; r0=v.pickray(x0,y0); r=v.pickray(x,y); return if [r0,r].any?{|ray|ray[1].normalize.dot(Z_AXIS).abs<0.025}
      u=Geom.intersect_line_plane(r0,plane);w=Geom.intersect_line_plane(r,plane);return unless u && w
      a[:moved]=true; d=Geom::Vector3d.new(w.x-u.x,w.y-u.y,0);i=a[:index];@p[i-1]=a[:a]+d;@p[i]=a[:b]+d; v.invalidate
    end
    def onLButtonUp(flags,x,y,v)
      if @seg_press then onMouseMove(flags,x,y,v); @seg_press=nil;v.invalidate;return end;super
    end
    def onLButtonDoubleClick(flags,x,y,v)
      return unless @edit && !@move3 && !@gesture && !@width_drag; h=hit(x,y,v);return unless h && h.first==:split
      _,i,q=h; cs=corners; return if [cs[i-1].last,cs[i].first].any?{|p|p.distance(q)<0.2.mm}; @p.insert(i,q);@r.insert(i,0);@node_sel=i;@seg=@seg_press=@guide=@hot=@drag=@selected=nil;v.invalidate
    end
    def onKeyDown(key,repeat,f,v); @seg=@seg_press=nil if key==9; super; end
    def suspend(v); @seg_press=nil;v.invalidate;end
    def draw(v)
      super;return unless @edit; hover=(@hot && @hot[0]==:split && !@move3 && !@drag && !@node_sel) ? @hot[1] : nil; cs=corners
      if @seg_press && @seg_press[:moved] then v.line_stipple='-';v.line_width=1;v.drawing_color='DimGray';v.draw(GL_LINES,[@seg_press[:a],@seg_press[:b]]);v.line_stipple='' end
      [hover,@seg].compact.uniq.each do |i|
        next unless i>0 && i<@p.size; pts=[cs[i-1].last,cs[i].first].map{|p|s=v.screen_coords(p);[s.x,s.y]};v.line_width=i==@seg ? 6 : 4;v.drawing_color='White';v.draw2d(GL_LINES,pts);v.line_width=i==@seg ? 4 : 2;v.drawing_color=i==@seg ? 'DarkCyan' : 'DeepSkyBlue';v.draw2d(GL_LINES,pts)
        if i==@seg then v.draw_points([@p[i-1],@p[i]],9,2,'DarkCyan') end
      end
    end
  end
  Tool.prepend(SegmentEdit) unless Tool.ancestors.include?(SegmentEdit)
end
