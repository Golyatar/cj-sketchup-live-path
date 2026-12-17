# encoding: UTF-8
module CJLivePath
  def self.grade(a,b)
    run=Math.hypot(b.x-a.x,b.y-a.y); dz=(b.z-a.z).to_f
    return dz.abs<1e-8 ? '—' : 'вертикаль' if run<1e-8
    val=(100*dz/run).round(1); val.zero? ? '0.0%' : format('%+.1f%%',val)
  end
  class Tool
    def initialize
      @road_width=0; @p=[]; @r=[]; @ip=Sketchup::InputPoint.new; @edit=false; @hot=@drag=@selected=@gesture=nil
    end
    def activate
      Sketchup.status_text=(@edit ? 'Правка: нажмите на R или дугу; двойной щелчок по участку добавляет узел.' : 'Рисование: щёлкните для следующей точки.')+' Tab — сменить режим; Enter — завершить.'
    end
    def onKeyDown(key,repeat,flags,v)
      return false unless key==9
      if repeat<=1
        @edit=!@edit; @drag=@hot=@gesture=@selected=nil; @ip.clear; activate; v.invalidate
      end
      true
    end
    def onReturn(v); finish; end
    def factor(i)
      a=@p[i-1]-@p[i]; b=@p[i+1]-@p[i]; return nil unless a.valid? && b.valid? && !a.parallel?(b)
      Math.tan(a.angle_between(b)/2)
    end
    # Distances from a corner to its points of tangency, in model space.
    def tangent_budget
      key=[@p.map{|p|p.to_a.map(&:to_f)},@r.map(&:to_f)]; return @budget if key==@budget_key
      spans=@p.each_cons(2).map{|a,b|[0,a.distance(b).to_f-0.1.mm].max}; ks=Array.new(@p.size,0.0); used=ks.dup
      (1...@p.size-1).each{|j| k=factor(j);next unless k && k>0;ks[j]=k;used[j]=[@r[j].to_f/k,spans[j-1],spans[j]].min}
      # A node move can make two previously valid requests conflict. Keep the
      # requests and shorten only their displayed tangencies until they fit.
      spans.each_with_index{|s,j| sum=used[j]+used[j+1];if sum>s && sum>0 then ratio=s/sum;used[j]*=ratio;used[j+1]*=ratio end}
      @budget_key=key; @budget=[spans,ks,used]
    end
    def limit(i)
      spans,ks,used=tangent_budget;return 0 unless i>0 && i<@p.size-1; ks[i]*[0,[spans[i-1]-used[i-1],spans[i]-used[i+1]].min].max
    end
    def effective(i); _,ks,used=tangent_budget; ks[i]*used[i]; end
    def tag(i); 'R '+Sketchup.format_length(effective(i)); end
    def hit(x,y,v)
      cs=corners
      (1...@p.size-1).each do |i|
        next unless factor(i); s=v.screen_coords(@p[i]); return [:radius,i] if x.between?(s.x+8,s.x+12+tag(i).size*9) && y.between?(s.y-27,s.y-6)
        cs[i].each_cons(2) do |p,q|
          a,b=[p,q].map{|z| v.screen_coords(z)}; dx=b.x-a.x; dy=b.y-a.y; l=dx*dx+dy*dy; next if l<0.001
          f=[0,[1,((x-a.x)*dx+(y-a.y)*dy)/l].min].max; return [:radius,i] if Math.hypot(x-a.x-f*dx,y-a.y-f*dy)<6
        end
      end
      @p.each_with_index{|p,i| s=v.screen_coords(p); return [:node,i] if Math.hypot(x-s.x,y-s.y)<8}
      (1...cs.size).each do |i|
        a,b=cs[i-1].last,cs[i].first; next if a==b; ray=v.pickray(x,y); next if ray[1].parallel?(b-a)
        q=Geom.closest_points(ray,[a,b-a])[1]; next unless (q-a).dot(b-q)>0
        s=v.screen_coords(q); return [:split,i,q] if Math.hypot(x-s.x,y-s.y)<8
      end; nil
    end
    def axis(i,v)
      p=@p[i]; dir=(@p[i-1]-p).normalize+(@p[i+1]-p).normalize; a=v.screen_coords(p); b=v.screen_coords(p.offset(dir,v.pixels_to_model(32,p))); x=b.x-a.x; y=b.y-a.y; n=Math.hypot(x,y); n<0.1 ? [1,0] : [x/n,y/n]
    end
    def onMouseMove(f,x,y,v)
      if @gesture
        i=@selected; dx,dy=@axis; d=(x-@x)*dx+(y-@y)*dy
        @moved=true if d.abs>3
        if @moved
          cap=limit(i); gain=[v.pixels_to_model(1,@p[i]).to_f*0.4,cap/300.0].min
          delta=d-(@radius_cursor || 0); @radius_cursor=d
          @r[i]=[cap,[0,effective(i)+delta*gain].max].min
        end
      elsif @drag || !@edit
        ref=@drag ? @origin : @p.last; ref ? @ip.pick(v,x,y,Sketchup::InputPoint.new(ref)) : @ip.pick(v,x,y)
        @p[@drag]=@ip.position if @drag && @ip.valid? && Math.hypot(x-@x,y-@y)>3
      else
        @hot=hit(x,y,v)
      end; v.invalidate
    end
    def onLButtonDown(f,x,y,v)
      onMouseMove(f,x,y,v)
      if @gesture==:latched
        @gesture=nil
      elsif !@edit
        if @ip.valid? && @ip.position!=@p.last then @p<<@ip.position; @r<<0 end
      elsif @hot
        t,i,q=@hot; @x=x; @y=y
        if t==:radius
          @selected=i; @axis=axis(i,v); @radius_cursor=0.0; @gesture=:pressed; @moved=false
        else
          if t==:split then @p.insert(i,q); @r.insert(i,0) end
          @selected=nil; @drag=i; @origin=@p[i]
        end
      end; v.invalidate
    end
    def onLButtonUp(f,x,y,v)
      if @gesture==:pressed then onMouseMove(f,x,y,v); @gesture=@moved ? nil : :latched end
      @drag=nil; v.invalidate
    end
    def onUserText(text,v)
      r=Sketchup.parse_length(text); return unless @edit && @selected && r && r>=0
      @r[@selected]=[r,limit(@selected)].min; @gesture=nil; v.invalidate
    end
    def slope(v,a,b)
      return if a==b
      pt=v.screen_coords(Geom.linear_combination(0.5,a,0.5,b)); label=CJLivePath.grade(a,b)
      width=label.size*16+20; x=[[pt.x+8,v.vpwidth-width-2].min,2].max; y=[[pt.y+9,v.vpheight-36].min,2].max
      box=[[x,y],[x+width,y],[x+width,y+33],[x,y+33]]
      v.drawing_color='MidnightBlue'; v.draw2d(GL_QUADS,box)
      v.draw_text([x+8,y+2],label,font:'Arial',size:16,bold:true,color:'White')
    end
    def draw(v)
      road_preview(v); cs=corners; pts=cs.flatten; v.drawing_color='DodgerBlue'; v.line_width=3; v.draw(GL_LINE_STRIP,pts) if pts.size>1
      v.draw_points(@p,7,2,'DodgerBlue') unless @p.empty?
      cs.each_cons(2){|a,b| slope(v,a.last,b.first)}
      if !@edit && @ip.valid? && !@p.empty? && @ip.position!=@p.last
        v.line_width=1; v.draw(GL_LINES,[@p.last,@ip.position]); slope(v,@p.last,@ip.position); @ip.draw(v)
      end
      if @edit
        (1...@p.size-1).each do |i|
          next unless factor(i); sel=i==@selected; color='SteelBlue'
          if sel && cs[i].size>1 then v.drawing_color=color; v.line_width=4; v.draw(GL_LINE_STRIP,cs[i]) end
        end

      end
    end
  end
end
