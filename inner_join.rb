# encoding: UTF-8
module CJLivePath
  # Clip only a local loop on one rail, never merge distant parts of the road.
  def self.trim_inner_loops(rows,points,dirs,width)
    fixes=[]
    [0,1].each do |side|
      folds=(0...dirs.size).select{|i| dirs[i] && (rows[i+1][side]-rows[i][side]).dot(dirs[i])<=0.001}
      folds.slice_when{|a,b|b!=a+1}.each do |run|
        lo=run.first; hi=run.last; next if lo==0 || hi>=dirs.size-1
        hit=nil
        (lo-1).downto([lo-26,0].max) do |i|
          ((hi+1)..[hi+26,dirs.size-1].min).each do |j|
            a,b,c,d=[i,i+1,j,j+1].map{|k|rows[k][side]}; u=b-a; v=d-c; ul=Math.hypot(u.x,u.y); vl=Math.hypot(v.x,v.y); next if [ul,vl].min<0.01
            det=u.x*v.y-u.y*v.x; next unless (side==0 ? det : -det)>ul*vl*0.02 && (u.x*v.x+u.y*v.y)/(ul*vl)>-0.94
            e=c-a; s=(e.x*v.y-e.y*v.x)/det; t=(e.x*u.y-e.y*u.x)/det; next unless s.between?(0,1) && t.between?(0,1)
            # Limit the replacement to the neighbourhood of the cusp.
            reach=[(1-s)*ul,t*vl].max; next if reach>3*width || (i+1..j).any?{|k|Math.hypot(points[k].x-points[lo].x,points[k].y-points[lo].y)>4*width}
            cut=[reach*0.65,width*0.33,s*ul*0.35,(1-t)*vl*0.35].min; next if cut<0.002
            hit=[i,j,a,b,c,d,s,t,ul,vl,cut];break
          end;break if hit
        end
        next unless hit; i,j,a,b,c,d,s,t,ul,vl,cut=hit; u=b-a;v=d-c
        start=Geom.linear_combination(1-s+cut/ul,a,s-cut/ul,b); stop=Geom.linear_combination(1-t-cut/vl,c,t+cut/vl,d); cross=Geom.linear_combination(1-s,a,s,b)
        cum=[0.0]; (i+1...j).each{|k|cum<<cum.last+points[k].distance(points[k+1]).to_f};next if cum.last<0.001
        dz=stop.z-start.z; slopes=[2*cut*u.z/ul,2*cut*v.z/vl].map{|m| m*dz<=0 ? 0 : (dz<0 ? -1 : 1)*[m.abs,1.5*dz.abs].min}
        repl=cum.map{|s0| f=s0/cum.last; h=1-f; z=start.z+(3*f*f-2*f*f*f)*dz+h*h*f*slopes[0]-f*f*h*slopes[1]; Geom::Point3d.new(start.x+2*h*f*(cross.x-start.x)+f*f*(stop.x-start.x),start.y+2*h*f*(cross.y-start.y)+f*f*(stop.y-start.y),z)}
        next unless (i..j).all?{|k| dirs[k] && ((k==j ? d : repl[k-i])-(k==i ? a : repl[k-i-1])).dot(dirs[k])>0.001}
        repl.each_with_index{|p,n| rows[i+1+n][side]=p}; fixes<<[i,j,side]
      end
    end; fixes
  end
end
