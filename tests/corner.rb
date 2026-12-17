raise 'Missing CJLivePath' unless defined?(CJLivePath)
a,b,c=[[0,0,0],[100,0,0],[100,0,100]].map{|p| Geom::Point3d.new(p)}
arc=CJLivePath.corner(a,b,c,20)
raise 'tangency' unless arc.first.distance([80,0,0])<0.001 && arc.last.distance([100,0,20])<0.001
raise 'circle' unless arc.all?{|p| (p.distance([80,0,20])-20).abs<0.001}
true
