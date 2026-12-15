import bpy, math, os, random
from mathutils import Vector
from math import sin,cos,pi
random.seed(3)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene
scene.render.engine='BLENDER_EEVEE_NEXT'
scene.eevee.taa_render_samples=8
scene.render.resolution_x=640;scene.render.resolution_y=360;scene.render.resolution_percentage=100
scene.render.fps=16
scene.view_settings.view_transform='AgX'
scene.render.image_settings.file_format='PNG'
scene.render.film_transparent=False
scene.world.color=(.18,.18,.18)
scene.render.threads_mode='FIXED';scene.render.threads=8
# Color values are converted from designer sRGB hex to scene linear.
def lin(v):return v/12.92 if v<.04045 else ((v+.055)/1.055)**2.4
def mat(n,h,rough=.48):
 c=tuple(lin(int(h[i:i+2],16)/255) for i in (0,2,4))
 m=bpy.data.materials.new(n);m.diffuse_color=(*c,1);m.use_nodes=True
 bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(*c,1);bs.inputs['Roughness'].default_value=rough
 return m
M={}
for k,h in {'cream':'fff0cd','teal':'127b83','deep':'175359','mint':'5bcbb4','coral':'ff7356','peach':'ffc59c','gold':'ffc345','wood':'b67a42','woodlight':'d9a660','navy':'244c74','blue':'3f8be5','white':'fff8ef','skin1':'eda66d','skin2':'f8bd8c','skin3':'c9885e','skin4':'f6b07b','hair1':'643b26','hair2':'492e2c','hair3':'5b3726','hair4':'855133','eye':'302331','mouth':'692c38','pink':'f37e86','plant':'2c945f','plant2':'78b94a','window':'b7ecf5','glass':'b5e4f8','brick':'e48a5b','dark':'123b43','lavender':'bda7ed','orange':'f89835'}.items():M[k]=mat(k,h)
def material(o,m):o.data.materials.append(M[m] if isinstance(m,str) else m);return o
def smooth(o):
 for p in o.data.polygons:p.use_smooth=True
 return o
def box(n,loc,dim,m,bevel=.06,parent=None):
 bpy.ops.mesh.primitive_cube_add(size=1,location=(0,0,0));o=bpy.context.object;o.name=n;o.dimensions=dim
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if bevel:
  b=o.modifiers.new('Rounded edges','BEVEL');b.width=bevel;b.segments=3
  o.modifiers.new('Weighted normals','WEIGHTED_NORMAL')
 o.parent=parent;o.location=loc;material(o,m);return o
def ell(n,loc,sc,m,parent=None):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,radius=1,location=(0,0,0));o=bpy.context.object;o.name=n;o.parent=parent;o.location=loc;o.scale=sc;material(o,m);smooth(o);return o
def empty(n,loc=(0,0,0),parent=None):
 o=bpy.data.objects.new(n,None);scene.collection.objects.link(o);o.parent=parent;o.location=loc;return o
def cyl(n,loc,rad,depth,m,parent=None):
 bpy.ops.mesh.primitive_cylinder_add(vertices=24,radius=rad,depth=depth,location=(0,0,0));o=bpy.context.object;o.name=n;o.parent=parent;o.location=loc;material(o,m);smooth(o)
 b=o.modifiers.new('Soft edges','BEVEL');b.width=min(rad*.2,.025);b.segments=2
 return o
def path(n,pts,r,m,parent=None):
 cu=bpy.data.curves.new(n,'CURVE');cu.dimensions='3D';cu.bevel_depth=r;cu.bevel_resolution=3
 sp=cu.splines.new('POLY');sp.points.add(len(pts)-1)
 for p,co in zip(sp.points,pts):p.co=(*co,1)
 o=bpy.data.objects.new(n,cu);scene.collection.objects.link(o);o.parent=parent;cu.materials.append(M[m]);return o
# Room: colorful, small, thoughtfully detailed. Open foreground for figures.
box('honey wood floor',(0,1,-.12),(14,10,.24),'woodlight',.03)
for i in range(12):
 z=0.012; y=-3.5+i*.78
 box('plank seams',(0,y,z),(13,.024,.01),'wood',.001)
box('teal wall',(0,3.45,2.8),(13,.18,5.6),'teal',.025)
box('right wall',(6,0,2.8),(.18,7,5.6),'cream',.025)
box('baseboard',(0,3.3,.17),(12,.14,.25),'deep',.025)
# Large bright window and warm curtains
box('window frame',(-2.25,3.23,3.48),(3.55,.18,2.75),'woodlight',.09)
box('blue sky',(-2.25,3.105,3.48),(3.26,.065,2.46),'window',.025)
for i in range(4):
 ell('treetop',(-3.5+i*.84,3.055,2.66+.13*sin(i)),(.62,.04,.54),'plant2')
box('window cross vertical',(-2.25,3.00,3.48),(.12,.12,2.48),'cream',.018)
box('window cross horiz',(-2.25,3.0,3.48),(3.26,.12,.10),'cream',.015)
box('window ledge',(-2.25,2.99,2.14),(3.7,.44,.14),'woodlight',.04)
for side in (-1,1):
 cx=-2.25+side*1.92
 for j in range(5):
  box('curtain folds',(cx+(j-2)*.18,2.9+.035*cos(j),3.47),(.24,.24,2.85),'coral',.10)
 ell('curtain tie',(cx,2.71,3.02),(.42,.11,.07),'gold')
# Couch at back
for x in (-2.0,2.0):
 for yy in (1.36,2.33):box('sofa leg',(x,yy,.22),(.17,.17,.43),'wood',.03)
box('sofa base',(0,1.86,.62),(4.5,1.55,.76),'deep',.25)
box('sofa back',(0,2.40,1.32),(4.45,.65,1.30),'mint',.25)
for i in (-1,0,1):
 box('seat cushion',(i*1.32,1.59,.99),(1.29,1.20,.31),'mint',.13)
for x in (-2.18,2.18):box('rolled sofa arm',(x,1.85,1.18),(.54,1.53,.71),'teal',.24)
for x,z,r,m in [(-1.4,1.52,-.21,'coral'),(.02,1.49,.23,'gold'),(1.35,1.50,-.25,'cream')]:
 o=box('scatter cushion',(x,2.03,z),(.75,.38,.75),m,.19);o.rotation_euler[1]=r
# Round rug, warm layered tones
o=cyl('rug',(0,-.55,.025),3.88,.055,'cream');o.scale.y=.56
o=cyl('rug inlay',(0,-.55,.058),3.65,.016,'coral');o.scale.y=.54
o=cyl('rug center',(0,-.55,.071),3.38,.014,'peach');o.scale.y=.52
# Decorative wall art
for x,z,c in [(1.87,3.71,'cream'),(3.16,3.30,'gold')]:
 box('print frame',(x,3.28,z),(1.05,.13,1.30),'woodlight',.035)
 box('print paper',(x,3.19,z),(.89,.045,1.13),c,.018)
 ell('art sun',(x+.15,3.14,z+.20),(.23,.035,.24),'coral')
 ell('art leaf',(x-.10,3.14,z-.22),(.28,.035,.35),'teal')
# Floating bookshelf and books
box('shelf',(3.56,2.38,1.28),(2.0,1.1,2.56),'wood',.07)
for z in (.48,1.22,1.98):
 box('shelf front',(3.56,1.78,z),(1.82,.12,.10),'woodlight',.025)
 box('shelf dark inset',(3.56,1.85,z+.34),(1.80,.09,.58),'deep',.02)
 for j,m in enumerate(['gold','cream','coral','mint']):
  book=box('book',(2.99+j*.22,1.76,z+.24),(.18,.18,.42+(.07*(j%2))),m,.025);book.rotation_euler[1]=.07*(j%3-1)
def plant(x,y,z,sc):
 o=cyl('pot',(x,y,z+.23*sc),.30*sc,.46*sc,'brick')
 cyl('pot lip',(x,y,z+.46*sc),.34*sc,.09*sc,'coral')
 for i in range(7):
  a=i*2*pi/7
  end=Vector((x+cos(a)*.39*sc,y+sin(a)*.22*sc,z+(.93+.17*(i%3))*sc))
  path('plant stem',[(x,y,z+.4*sc),tuple(end)],.023*sc,'plant')
  l=ell('plant leaf',end,(.15*sc,.10*sc,.36*sc),'plant2' if i%2 else 'plant');l.rotation_euler=(.28*sin(a),.52*cos(a),a)
plant(-4.50,2.15,.0,1.55);plant(3.61,2.38,2.58,.85)
box('toy basket',(.0,.54,.35),(1.02,.64,.58),'gold',.15)
box('basket opening',(0,.54,.65),(.78,.44,.04),'wood',.035)
for x,y,m in [(-.2,.51,'blue'),(.18,.57,'coral'),(.1,.39,'mint')]:
 o=box('toy block',(x,y,.76),(.27,.25,.24),m,.05);o.rotation_euler[2]=x
# Small stacking toy, and a floor lamp
for k,(rr,m) in enumerate([(.27,'blue'),(.22,'coral'),(.17,'gold'),(.11,'mint')]):
 cyl('stacking rings',(-3.28,-.33,.12+k*.115),rr,.13,m)
cyl('lamp foot',(4.58,1.45,.10),.39,.17,'deep')
cyl('lamp stand',(4.58,1.45,1.45),.055,2.65,'gold')
bpy.ops.mesh.primitive_cone_add(vertices=32,radius1=.58,radius2=.32,depth=.55,location=(4.58,1.45,2.78));material(bpy.context.object,'cream')
# Soft shadows and warm airy lighting.
def light(n,kind,loc,energy,color,size,target=(0,0,1)):
 d=bpy.data.lights.new(n,kind);d.energy=energy;d.color=color
 if kind=='AREA':d.shape='DISK';d.size=size
 o=bpy.data.objects.new(n,d);scene.collection.objects.link(o);o.location=loc;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler();return o
light('warm key','AREA',(-3.8,-4.5,7),1150,(1,.79,.55),5)
light('soft fill','AREA',(4.5,-3,4.5),900,(.68,.87,1),5)
light('gold window','AREA',(-2.2,2.85,4.2),650,(1,.77,.39),3,(.0,-1,1))
light('top softbox','AREA',(0,.3,7.5),800,(1,.95,.82),4)
# Kinematic articulated character. Limbs are independent bones, with actual elbow and knee positions.
def unit_segment(n,r,m,parent):
 o=ell(n,(0,0,0),(r,r,.5),m,parent);return o
def seg(o,a,b,r):
 a,b=Vector(a),Vector(b);v=b-a;o.location=(a+b)/2
 o.rotation_mode='QUATERNION';o.rotation_quaternion=v.to_track_quat('Z','Y')
 o.scale=(r,r,v.length/2+r*.60)
def key(o,frame,fields=('location','rotation_quaternion','scale')):
 for field in fields:o.keyframe_insert(data_path=field,frame=frame)
class Person:
 def __init__(self,name,x,y,s,skin,hair,shirt,pants,style):
  self.name=name;self.x=x;self.y=y;self.s=s;self.style=style;self.skin=skin;self.hair=hair;self.shirt=shirt;self.pants=pants
  self.root=empty(name,(x,y,.09));self.root.scale=(s,s,s)
  self.torso=empty(name+' torso',parent=self.root)
  self.body=ell(name+' shirt',(0,0,.95),(.32,.21,.43),shirt,self.torso)
  ell(name+' shirt hem',(0,0,.69),(.29,.195,.12),shirt,self.torso)
  ell(name+' neck',(0,0,1.31),(.115,.11,.16),skin,self.torso)
  self.head=empty(name+' head',(0,0,1.60),self.torso)
  ell('face',(0,-.025,0),(.35,.275,.37),skin,self.head)
  # Hair cap and sculpted locks.
  ell('hair cap',(0,.07,.15),(.38,.28,.31),hair,self.head)
  for j in range(5):
   b=ell('hair tuft',(-.24+.115*j,-.115,.25+.055*sin(j)),(.115,.19,.135),hair,self.head)
   b.rotation_euler[1]=-.30+.13*j
  if style in ['mother','girl']:
   for side in [-1,1]:
    ell('side hair',(side*.31,.08,-.04),(.115,.19,.31),hair,self.head)
   if style=='girl':
    for side in [-1,1]:
     ell('ponytail',(side*.34,.16,-.15),(.18,.16,.24),hair,self.head)
     ell('hair band',(side*.34,.12,.005),(.14,.11,.07),'pink',self.head)
   else:ell('hair bun',(0,.28,.24),(.24,.21,.23),hair,self.head)
  for side in [-1,1]:
   ell('ear',(side*.329,-.005,-.015),(.075,.075,.105),skin,self.head)
   ell('eye white',(side*.131,-.262,.035),(.074,.037,.088),'white',self.head)
   ell('pupil',(side*.131,-.294,.027),(.038,.022,.052),'eye',self.head)
   ell('eye glint',(side*.131-.012,-.312,.055),(.014,.008,.017),'white',self.head)
   path('brow',[(side*.065,-.27,.143),(side*.13,-.29,.17),(side*.20,-.27,.145)],.019,hair,self.head)
   ell('cheek',(side*.204,-.243,-.097),(.062,.018,.037),'pink',self.head)
  ell('nose',(0,-.294,-.039),(.055,.057,.053),skin,self.head)
  ell('happy open smile',(0,-.269,-.145),(.124,.027,.075),'mouth',self.head)
  box('smile teeth',(0,-.296,-.123),(.163,.018,.037),'white',.014,self.head)
  ell('tongue',(0,-.296,-.18),(.051,.014,.021),'pink',self.head)
  # Clothing details.
  if style in ['boy','father']:
   for z in (.94,1.05):ell('button',(0,-.207,z),(.025,.012,.025),'cream',self.torso)
  if style=='girl':
   # A rounded flared dress, with a lightweight underskirt.
   bpy.ops.mesh.primitive_cone_add(vertices=32,radius1=.40,radius2=.27,depth=.43,location=(0,0,0))
   skirt=bpy.context.object;skirt.parent=self.torso;skirt.location=(0,0,.69);material(skirt,shirt);smooth(skirt)
  self.arms=[];self.legs=[]
  for side in [-1,1]:
   self.arms.append([unit_segment('upper sleeve',.105,shirt,self.root),unit_segment('forearm',.084,skin,self.root),ell('palm',(0,0,0),(.10,.075,.12),skin,self.root),ell('elbow',(0,0,0),(.083,.083,.083),skin,self.root)])
   self.legs.append([unit_segment('thigh',.116,pants,self.root),unit_segment('shin',.10,pants,self.root),ell('shoe',(0,0,0),(.13,.225,.085),'white',self.root),ell('shoe upper',(0,0,0),(.112,.18,.085),shirt,self.root)])
  self.head.rotation_mode='XYZ';self.torso.rotation_mode='XYZ'
 def pose(self,t,frame):
  phase=2*pi*t;b=sin(phase*2);s=self.style
  # Kids approach each other for a high-five, then step apart; adults clap and wave.
  meet=(.5-.5*cos(phase))**1.4
  shift=(.43*meet if s=='boy' else -.43*meet if s=='girl' else 0)
  self.root.location=(self.x+shift,self.y+.045*sin(phase*2),.09)
  self.root.rotation_euler[2]=(.13 if s=='boy' else -.13 if s=='girl' else 0)*meet
  hop=(.065*(.5+.5*cos(phase*4)) if s in ('boy','girl') else .023*(1+sin(phase*2)))
  self.torso.location=(0,0,hop)
  self.torso.rotation_euler=(.035*sin(phase*2),.055*sin(phase+(0.8 if s=='girl' else 0)),0)
  self.head.rotation_euler=(.06*cos(phase*2),.10*sin(phase),(-.15 if s=='boy' else .15 if s=='girl' else .10*sin(phase))*meet)
  for o,fields in [(self.root,('location','rotation_euler')),(self.torso,('location','rotation_euler')),(self.head,('rotation_euler',))]:key(o,frame,fields)
  for i,side in enumerate([-1,1]):
   # Alternate lifted feet and bent knees; hips follow body.
   step=sin(phase*2+(0 if side==-1 else pi))
   activity=.12 if s in ('boy','girl') else .045
   hip=(side*.145,0,.70+hop)
   knee=(side*(.16+.04*meet),-.055-activity*max(0,step),.38+hop*.6+.06*max(0,step))
   ankle=(side*(.18+.06*meet),-.018-activity*step,.13+.10*max(0,step) if s in ('boy','girl') else .13+.025*max(0,step))
   thigh,shin,shoe,upper=self.legs[i]
   seg(thigh,hip,knee,.115);seg(shin,knee,ankle,.095)
   shoe.location=(ankle[0],ankle[1]-.075,ankle[2]-.058)
   upper.location=(ankle[0],ankle[1]-.065,ankle[2]-.015)
   for o in (thigh,shin):key(o,frame)
   for o in (shoe,upper):key(o,frame,('location',))
   # Articulated shoulder -> elbow -> wrist.
   shoulder=(side*.285,0,1.19+hop)
   if s=='father':
    clap=(.5-.5*cos(phase*4))
    elbow=(side*.34,-.23,1.02+hop)
    hand=(side*(.32-.275*clap),-.45,1.15+hop+.04*sin(phase*4))
   elif s=='mother':
    if side==-1:
     elbow=(-.41,-.12,1.44+hop)
     hand=(-.48-.12*sin(phase*3),-.22,1.87+hop+.07*cos(phase*3))
    else:
     elbow=(.42,-.16,.99+hop);hand=(.26,-.30,.83+hop)
   else:
    inner=(side==1 if s=='boy' else side==-1)
    if inner:
     elbow=(side*(.36+.09*meet),-.15,1.03+hop+.36*meet)
     hand=(side*(.36+.28*meet),-.21,1.02+hop+.78*meet)
    else:
     elbow=(side*.37,-.1,1.06+hop+.17*sin(phase))
     hand=(side*(.39+.08*sin(phase)), -.22,1.00+hop+.25*cos(phase))
   u,l,h,e=self.arms[i];seg(u,shoulder,elbow,.107);seg(l,elbow,hand,.083)
   h.location=hand;h.rotation_mode='QUATERNION';h.rotation_quaternion=(Vector(hand)-Vector(elbow)).to_track_quat('Z','Y');e.location=elbow
   for o in (u,l,h):key(o,frame)
   key(e,frame,('location',))
actors=[Person('Papa',-2.36,.05,1.23,'skin3','hair1','blue','navy','father'),
 Person('Garçon',-1.02,-.78,.91,'skin1','hair3','gold','navy','boy'),
 Person('Fille',1.02,-.78,.88,'skin2','hair4','mint','lavender','girl'),
 Person('Maman',2.36,.05,1.20,'skin4','hair2','coral','navy','mother')]
# Camera centered on the scene, with heads and feet visible at compact mobile ratios.
bpy.ops.object.camera_add(location=(0,-10.6,4.7));cam=bpy.context.object;cam.rotation_euler=(Vector((0,.6,1.75))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=8.8;scene.camera=cam
# 6 seconds at 16 fps; last frame matches first when looping.
scene.frame_start=1;scene.frame_end=96
for fr in range(1,97,2):
 t=(fr-1)/96
 for a in actors:a.pose(t,fr)
for a in actors:a.pose(1,97)
# Choose linear interpolation on the dense kinematic samples.
for o in bpy.data.objects:
 if o.animation_data and o.animation_data.action:
  for f in o.animation_data.action.fcurves:
   for p in f.keyframe_points:p.interpolation='LINEAR'
scene.frame_set(49)
output=os.environ.get('EQUIFY_OUTPUT','/tmp/equify_v14')
os.makedirs(output,exist_ok=True)
scene.render.filepath=output+'/preview.png'
bpy.ops.wm.save_as_mainfile(filepath=output+'/Equify_Family_3D.blend')
bpy.ops.render.render(write_still=True)
