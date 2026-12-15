"""Generate the original Equify motion-graphics tutorial from deterministic scenes.
Requires Pillow and ffmpeg. No third-party footage or account data.
"""
import math, os, subprocess
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

W,H,FPS=720,1280,16
ROOT=Path(__file__).resolve().parent.parent
OUT=ROOT/'assets/tutorial/equify_tutorial_fr.mp4'
REG_FONT=os.environ.get('EQUIFY_FONT_REGULAR','/usr/share/fonts/truetype/artifacts/inter/Inter_400Regular.ttf')
BOLD_FONT=os.environ.get('EQUIFY_FONT_BOLD','/usr/share/fonts/truetype/artifacts/inter/Inter_700Bold.ttf')
fonts={}
def f(size,bold=False):
    key=(size,bold)
    if key not in fonts: fonts[key]=ImageFont.truetype(BOLD_FONT if bold else REG_FONT,size)
    return fonts[key]
BG='#F2F6F2'; GREEN='#176B59'; DARK='#15382F'; MUTE='#536C63'; SOFT='#D9EAE1'; WHITE='#FFFFFF'; BORDER='#DDE8E1'; GOLD='#E1AD55'
def rr(d,box,r,fill,outline=None,width=1): d.rounded_rectangle(box,r,fill=fill,outline=outline,width=width)
def t(d,xy,s,size=28,color=DARK,b=False,anchor=None): d.text(xy,s,font=f(size,b),fill=color,anchor=anchor)
def wrap(d,s,maxw,size,b=False):
    out=[]
    for para in s.split('\n'):
        line=''
        for word in para.split():
            new=(line+' '+word).strip()
            if line and d.textlength(new,font=f(size,b))>maxw: out.append(line);line=word
            else: line=new
        out.append(line)
    return out
def multiline(d,x,y,s,maxw,size=28,color=DARK,b=False,line_gap=8):
    for line in wrap(d,s,maxw,size,b):
        t(d,(x,y),line,size,color,b)
        y+=size+line_gap
    return y
def icon(d,cx,cy,kind,scale=1,col=GREEN):
    v=lambda a:a*scale
    def ln(points,w=4): d.line([(cx+v(a),cy+v(b)) for a,b in points],fill=col,width=max(2,int(w*scale)),joint='curve')
    def ell(x1,y1,x2,y2,w=3): d.ellipse((cx+v(x1),cy+v(y1),cx+v(x2),cy+v(y2)),outline=col,width=max(2,int(w*scale)))
    if kind=='house':
        ln([(-22,-4),(0,-23),(22,-4)]);ln([(-17,-7),(-17,20),(17,20),(17,-7)]);ln([(-4,20),(-4,5),(5,5),(5,20)])
    elif kind=='person': ell(-8,-19,8,-3);ln([(-18,20),(-18,13),(-12,5),(12,5),(18,13),(18,20)])
    elif kind=='check': ln([(-17,0),(-5,12),(20,-15)],5)
    elif kind=='calendar':
        rr(d,(cx-v(22),cy-v(19),cx+v(22),cy+v(20)),v(4),None,col,max(2,int(3*scale)));ln([(-22,-7),(22,-7)]);ln([(-11,-24),(-11,-13)]);ln([(11,-24),(11,-13)])
        for x,y in [(-10,3),(0,3),(10,3),(-10,12),(0,12)]: ell(x-1,y-1,x+1,y+1,2)
    elif kind=='camera':
        rr(d,(cx-v(23),cy-v(12),cx+v(23),cy+v(17)),v(5),None,col,max(2,int(3*scale)));ell(-8,-6,8,10);ln([(-12,-12),(-8,-20),(8,-20),(12,-12)])
    elif kind=='swap': ln([(-20,-8),(19,-8),(10,-17)]);ln([(19,-8),(10,1)]);ln([(20,10),(-19,10),(-10,1)]);ln([(-19,10),(-10,19)])
    elif kind=='wallet':
        rr(d,(cx-v(23),cy-v(17),cx+v(23),cy+v(17)),v(5),None,col,max(2,int(3*scale)));ln([(8,-5),(24,-5),(24,8),(8,8),(8,-5)]);ell(12,-1,15,2,2)
    elif kind=='bell':
        ln([(-19,12),(-13,4),(-13,-7),(-10,-15),(0,-20),(10,-15),(13,-7),(13,4),(19,12),(-19,12)]);ln([(-5,20),(5,20)])
    elif kind=='scale':
        ln([(0,-22),(0,22),(-13,22)]);ln([(0,22),(13,22)]);ln([(-24,-12),(24,-12)]);ln([(-19,-12),(-30,10),(-8,10),(-19,-12)]);ln([(19,-12),(8,10),(30,10),(19,-12)])
    elif kind=='key':
        ell(-22,-10,-2,10);ln([(-2,0),(22,0),(22,9)]);ln([(13,0),(13,6)])
    elif kind=='star':
        pts=[(cx+v(20)*math.sin(i*math.pi/5)*(1 if i%2==0 else .45),cy-v(20)*math.cos(i*math.pi/5)*(1 if i%2==0 else .45)) for i in range(10)]
        d.line(pts+[pts[0]],fill=col,width=max(2,int(3*scale)),joint='curve')
    else: ell(-20,-20,20,20)
def badge(d,x,y,label,bg=SOFT,fg=GREEN):
    width=int(d.textlength(label,font=f(22,True)))+32
    rr(d,(x,y,x+width,y+42),21,bg);t(d,(x+16,y+9),label,22,fg,True)
def circle_icon(d,x,y,kind,r=34,bg=SOFT):
    d.ellipse((x-r,y-r,x+r,y+r),fill=bg);icon(d,x,y,kind,.9)
def row(d,y,title,desc,kind='check',status=None):
    rr(d,(52,y,668,y+122),24,WHITE,BORDER,2)
    circle_icon(d,105,y+60,kind,32)
    t(d,(157,y+24),title,29,DARK,True)
    t(d,(157,y+66),desc,23,MUTE)
    if status:
        sw=int(d.textlength(status,font=f(22,True)))+26
        rr(d,(650-sw,y+30,650,y+77),20,SOFT)
        t(d,(650-sw/2,y+54),status,22,GREEN,True,'mm')
def action(d,y,txt,fill=GREEN):
    rr(d,(52,y,668,y+88),22,fill)
    t(d,(360,y+44),txt,29,WHITE,True,'mm')
def draw_progress(d,idx):
    for j in range(8):
        x=52+j*78;rr(d,(x,111,x+68,118),4,GREEN if j<=idx else '#D2DED6')
def base(idx,title,sub,tag):
    im=Image.new('RGBA',(W,H),BG);d=ImageDraw.Draw(im)
    circle_icon(d,76,58,'scale',24)
    t(d,(113,58),'equify.',33,DARK,True,'lm');t(d,(667,58),'Guide de démarrage',20,MUTE,False,'rm')
    draw_progress(d,idx)
    badge(d,52,158,tag)
    y=multiline(d,52,223,title,616,53,DARK,True,5)
    multiline(d,52,y+12,sub,616,28,MUTE,False,6)
    rr(d,(52,1108,668,1209),22,SOFT)
    return im
def note(im,txt):
    d=ImageDraw.Draw(im);multiline(d,76,1126,txt,570,25,DARK,True,6)
    t(d,(52,1240),'Chacun sa part.',20,MUTE,True)
    t(d,(668,1240),'equify.',20,GREEN,True,'ra')
def scene(i):
    if i==0:
        im=base(i,'Chacun sa part.','Equify rend la vie en foyer plus équitable et plus simple.','BIENVENUE')
        p=Image.new('RGBA',(W,H));d=ImageDraw.Draw(p)
        rr(d,(52,418,668,678),34,GREEN)
        d.ellipse((282,446,438,602),fill='#E7F1E9');icon(d,360,524,'scale',2.4)
        t(d,(360,640),'Équilibre et équité',33,WHITE,True,'mm')
        row(d,705,'Corvées du foyer','Organiser et partager les tâches','calendar')
        row(d,847,'Prêts et emprunts','Suivre ce que tu prêtes ou empruntes','wallet')
        note(im,'Découvre les étapes essentielles avant de commencer.')
    elif i==1:
        im=base(i,'Ton foyer, ton équipe.','Après la connexion, choisis comment rejoindre ton groupe.','FOYER')
        p=Image.new('RGBA',(W,H));d=ImageDraw.Draw(p)
        rr(d,(52,430,668,712),30,WHITE,BORDER,2);circle_icon(d,360,505,'house',53)
        t(d,(360,598),'Créer un foyer',34,DARK,True,'mm')
        t(d,(360,653),'Tu deviens administrateur.',24,MUTE,False,'mm')
        action(d,742,'Créer un foyer')
        rr(d,(52,850,668,950),22,WHITE,GREEN,3)
        t(d,(360,900),'Rejoindre avec un code',29,GREEN,True,'mm')
        note(im,'Un foyer regroupe plusieurs comptes personnels.')
    elif i==2:
        im=base(i,'Invite ton équipe.','Dans Foyer, ouvre « Inviter 3 personnes ».','INVITATIONS')
        p=Image.new('RGBA',(W,H));d=ImageDraw.Draw(p)
        action(d,408,'Inviter 3 personnes')
        for k,(n,c) in enumerate([('Invité 1','Code 1'),('Invité 2','Code 2'),('Invité 3','Code 3')]):
            row(d,521+k*135,n,'Un code individuel à partager','person',c)
        t(d,(52,950),'7 jours • un seul usage par code',25,MUTE,True)
        note(im,'Chaque personne crée son compte, puis utilise son propre code.')
    elif i==3:
        im=base(i,'Planifie les corvées.','L’administrateur ajoute les tâches dans Planning → Catalogue.','PLANNING')
        p=Image.new('RGBA',(W,H));d=ImageDraw.Draw(p)
        rr(d,(52,425,668,500),20,SOFT)
        rr(d,(365,430,663,495),17,GREEN)
        t(d,(195,462),'Semaine',27,GREEN,True,'mm');t(d,(516,462),'Catalogue',27,WHITE,True,'mm')
        row(d,523,'Vaisselle','Tous les jours','check','10 pts')
        row(d,654,'Aspirateur','Chaque semaine','check','20 pts')
        row(d,785,'Grand ménage','Chaque semaine','check','30 pts')
        action(d,937,'Répartir cette semaine')
        note(im,'Active la répartition automatique dans Foyer si tu le souhaites.')
    elif i==4:
        im=base(i,'Fais ta part.','Dans Aujourd’hui, consulte puis valide tes corvées terminées.','CORVÉES')
        p=Image.new('RGBA',(W,H));d=ImageDraw.Draw(p)
        rr(d,(52,430,668,609),28,GREEN)
        t(d,(86,467),'20 pts',63,WHITE,True)
        t(d,(86,557),'Cette semaine',26,'#D9EAE1')
        row(d,634,'Vaisselle','À faire aujourd’hui','check','10 pts')
        row(d,768,'Preuve photo','Facultative, après validation','camera')
        action(d,920,'Marquer comme faite')
        note(im,'Gagne des points selon la difficulté et suis le classement du foyer.')
    elif i==5:
        im=base(i,'Reste équitable.','Si tu es indisponible, organise les changements avec les autres membres.','ÉCHANGES')
        p=Image.new('RGBA',(W,H));d=ImageDraw.Draw(p)
        row(d,433,'Échanger une corvée','Proposer un échange à un membre','swap')
        row(d,572,'Demander un report','Choisir une nouvelle échéance','calendar')
        row(d,711,'Déclarer une absence','Indiquer ta disponibilité','person')
        rr(d,(52,875,668,995),24,GREEN)
        t(d,(360,923),'Les demandes sont suivies',28,WHITE,True,'mm')
        t(d,(360,961),'et soumises à accord.',24,'#D9EAE1',False,'mm')
        note(im,'Les membres concernés peuvent accepter ou refuser une demande.')
    elif i==6:
        im=base(i,'Garde tout en vue.','Deux autres outils t’aident au quotidien.','ALERTES & PRÊTS')
        p=Image.new('RGBA',(W,H));d=ImageDraw.Draw(p)
        rr(d,(52,426,668,662),28,WHITE,BORDER,2);circle_icon(d,112,487,'bell',34)
        t(d,(165,465),'Alertes',32,DARK,True);multiline(d,82,548,'Attributions, demandes et réponses. Active les notifications système dans Réglages.',560,25,MUTE)
        rr(d,(52,690,668,956),28,WHITE,BORDER,2);circle_icon(d,112,752,'wallet',34)
        t(d,(165,732),'Mes prêts et emprunts',30,DARK,True)
        multiline(d,82,814,'Note tes prêts d’argent et d’objets. Le carnet est local sur cet appareil.',560,26,MUTE)
        note(im,'Tu peux retrouver ces outils dans Alertes et Réglages.')
    else:
        im=base(i,'À toi de jouer !','Tu es prêt à mieux partager les responsabilités.','C’EST PARTI')
        p=Image.new('RGBA',(W,H));d=ImageDraw.Draw(p)
        rr(d,(52,433,668,845),34,GREEN)
        d.ellipse((270,475,450,655),fill='#E6F2E9');icon(d,360,565,'check',2.65)
        t(d,(360,719),'Un compte. Un foyer.',35,WHITE,True,'mm')
        t(d,(360,765),'Une répartition plus juste.',28,'#D9EAE1',False,'mm')
        action(d,920,'Commencer')
        note(im,'Retrouve cette vidéo à tout moment dans Réglages.')
    return im,p
DUR=[6,8,9,9,8,8,9,5]
def main():
    OUT.parent.mkdir(parents=True,exist_ok=True)
    scenes=[scene(i) for i in range(8)]
    poster=scenes[0][0].copy();poster.alpha_composite(scenes[0][1]);poster.convert('RGB').save(OUT.with_name('equify_tutorial_poster.jpg'),quality=90)
    proc=subprocess.Popen(['ffmpeg','-hide_banner','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-an','-c:v','libx264','-preset','fast','-crf','22','-pix_fmt','yuv420p','-movflags','+faststart',str(OUT)],stdin=subprocess.PIPE)
    for idx,(background,panel) in enumerate(scenes):
        for n in range(DUR[idx]*FPS):
            progress=min(1,n/(FPS*.42));ease=1-(1-progress)**3
            frame=background.copy()
            if progress < 1:
                fg=panel.copy();fg.putalpha(panel.getchannel('A').point(lambda a:round(a*ease)))
                frame.alpha_composite(fg,(0,round((1-ease)*42)))
            else: frame.alpha_composite(panel)
            # Animated scene-progress line only: the copy remains still and readable.
            dd=ImageDraw.Draw(frame)
            rr(dd,(52,1082,668,1090),4,'#D5E0D9')
            end=52+round(616*(n+1)/(DUR[idx]*FPS))
            rr(dd,(52,1082,max(60,end),1090),4,GREEN)
            proc.stdin.write(frame.convert('RGB').tobytes())
        print('Scène',idx+1,'/',len(scenes),flush=True)
    proc.stdin.close()
    if proc.wait()!=0: raise SystemExit('ffmpeg failed')
    print(OUT,flush=True)
if __name__=='__main__':main()
