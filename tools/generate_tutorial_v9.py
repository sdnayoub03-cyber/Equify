"""Rebuild the narrated Equify introduction using the original visual templates,
the bundled narration, and procedurally synthesized original interface sounds."""
import json, math, subprocess, wave
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from generate_tutorial import W,H,ROOT,BG,GREEN,DARK,MUTE,SOFT,WHITE,BORDER,GOLD,rr,t,multiline,row,action,circle_icon,icon,badge

ROOT=Path(__file__).resolve().parent.parent
ASSET=ROOT/'assets/tutorial/equify_tutorial_fr.mp4'
NARR=ROOT/'tools/media/narration_fr.mp3'
TIMELINE=json.loads((ROOT/'tools/media/narration_timeline.json').read_text())
FPS=24; SR=48000; LEAD=.32; TAIL=1.0
END=LEAD+TIMELINE[-1]['start']+TIMELINE[-1]['duration']+TAIL
starts=[0]+[LEAD+x['start'] for x in TIMELINE[1:]]
def base(idx,tag,title,sub,cap):
    im=Image.new('RGBA',(W,H),BG);d=ImageDraw.Draw(im)
    circle_icon(d,76,57,'scale',24)
    t(d,(113,58),'equify.',33,DARK,True,'lm');t(d,(668,58),'Guide rapide',21,MUTE,False,'rm')
    for j in range(5):
        x=52+j*124
        rr(d,(x,108,x+111,115),4,GREEN if j<=idx else '#D2DED6')
    badge(d,52,150,tag)
    y=multiline(d,52,216,title,616,53,DARK,True,5)
    multiline(d,52,y+10,sub,616,28,MUTE,False,6)
    rr(d,(52,1020,668,1200),24,DARK)
    # Embedded readable captions closely match each spoken segment.
    multiline(d,76,1041,cap,568,27,WHITE,False,6)
    t(d,(52,1237),'Chacun sa part.',21,MUTE,True)
    t(d,(668,1237),'equify.',21,GREEN,True,'ra')
    return im

def scene(i):
    if i==0:
        im=base(i,'BIENVENUE','Chacun sa part.','Partager les tâches, ensemble.','Equify partage les corvées équitablement et t’aide à suivre tes prêts.')
        p=Image.new('RGBA',(W,H));d=ImageDraw.Draw(p)
        rr(d,(52,398,668,643),30,GREEN)
        d.ellipse((300,420,420,540),fill='#E7F1E9');icon(d,360,480,'scale',1.9)
        t(d,(360,588),'Équilibre et équité',37,WHITE,True,'mm')
        row(d,672,'Corvées du foyer','Planning, tâches et points','calendar')
        row(d,817,'Prêts et emprunts','Argent, objets et suivi','wallet')
        return im,p,(360,725)
    if i==1:
        im=base(i,'TON FOYER','Une équipe, quatre comptes.','Crée ton foyer ou rejoins-en un.','Invite trois personnes ou plus : chacun crée son compte et utilise son propre code.')
        p=Image.new('RGBA',(W,H));d=ImageDraw.Draw(p)
        rr(d,(52,407,668,510),22,WHITE,BORDER,2)
        circle_icon(d,105,458,'house',31)
        t(d,(154,432),'Mon foyer',29,DARK,True);t(d,(154,473),'Administrateur',23,MUTE)
        for k,n in enumerate(['Toi','Membre 2','Membre 3','Membre 4']):
            x=126+k*156;circle_icon(d,x,596,'person',38);t(d,(x,654),n,20,DARK,True,'mm')
        action(d,710,'Inviter 3 personnes')
        rr(d,(52,830,668,928),22,WHITE,GREEN,2)
        t(d,(360,879),'Rejoindre avec un code',29,GREEN,True,'mm')
        return im,p,(360,754)
    if i==2:
        im=base(i,'PLANNING','Une répartition plus juste.','Catalogue puis planning de la semaine.','Ajoute les corvées : Equify les répartit selon la charge et les disponibilités.')
        p=Image.new('RGBA',(W,H));d=ImageDraw.Draw(p)
        rr(d,(52,400,668,475),20,SOFT);rr(d,(365,405,663,470),17,GREEN)
        t(d,(195,438),'Semaine',26,GREEN,True,'mm');t(d,(515,438),'Catalogue',26,WHITE,True,'mm')
        drows=[('Vaisselle','Quotidienne','10 pts'),('Aspirateur','Hebdomadaire','20 pts'),('Grand ménage','Hebdomadaire','30 pts')]
        for k,(title,desc,pts) in enumerate(drows): row(d,495+126*k,title,desc,'check',pts)
        action(d,882,'Répartir cette semaine')
        return im,p,(360,925)
    if i==3:
        im=base(i,'CORVÉES','Valide et gagne des points.','Les tâches restent flexibles.','Valide une corvée, ajoute une photo si tu veux, gagne des points ou propose un échange ou un report.')
        p=Image.new('RGBA',(W,H));d=ImageDraw.Draw(p)
        rr(d,(52,399,668,545),26,GREEN);t(d,(84,428),'+ 20 pts',59,WHITE,True);t(d,(84,500),'Corvée terminée',24,'#DEEEE6',True)
        circle_icon(d,611,470,'check',36,bg='#D9EAE1')
        row(d,565,'Preuve photo','Facultative','camera')
        row(d,699,'Échanger / reporter','Proposer une modification','swap')
        action(d,882,'Marquer comme faite')
        return im,p,(360,926)
    im=base(i,'PRÊTS & ALERTES','Garde le contrôle.','Tes outils dans un seul endroit.','Suis les alertes et tes prêts d’argent ou d’objets. À toi de jouer !')
    p=Image.new('RGBA',(W,H));d=ImageDraw.Draw(p)
    rr(d,(52,394,668,580),28,WHITE,BORDER,2);circle_icon(d,108,452,'bell',31)
    t(d,(157,432),'Alertes',32,DARK,True)
    multiline(d,80,500,'Attributions, échanges et réponses.',550,25,MUTE)
    rr(d,(52,600,668,816),28,WHITE,BORDER,2);circle_icon(d,108,657,'wallet',31)
    t(d,(157,639),'Mes prêts et emprunts',30,DARK,True)
    multiline(d,80,710,'Argent, objets, échéances et rappels. Carnet local.',550,25,MUTE)
    action(d,872,'Commencer avec Equify')
    return im,p,(360,916)
def pulse(draw,x,y,age):
    if not 0<=age<=.60: return
    r=22+age*62; alpha=int(180*(1-age/.60))
    draw.ellipse((x-r,y-r,x+r,y+r),outline=(32,140,100,alpha),width=5)
def write_audio(path,video_duration):
    data=subprocess.check_output(['ffmpeg','-loglevel','error','-i',str(NARR),'-f','f32le','-ac','1','-ar',str(SR),'-'])
    voice=np.frombuffer(data,dtype=np.float32)
    out=np.zeros((math.ceil(video_duration*SR),2),dtype=np.float64)
    st=round(LEAD*SR)
    n=min(len(voice),len(out)-st);out[st:st+n,:]=voice[:n,None]*.88
    rng=np.random.default_rng(42)
    def add(at,s,amp=.08):
        start=round(at*SR);n=min(len(s),len(out)-start)
        if n>0 and start>=0:out[start:start+n,:]+=s[:n,None]*amp
    def ping(freq=700,dt=.18):
        t=np.arange(round(dt*SR))/SR
        return (np.sin(2*np.pi*freq*t)+.26*np.sin(2*np.pi*freq*2*t))*np.exp(-t*25)*(1-np.exp(-t*140))
    def swoosh():
        t=np.arange(round(.22*SR))/SR
        noise=rng.normal(0,1,len(t));noise=np.convolve(noise,np.ones(8)/8,'same')
        return noise*np.sin(np.pi*t/.22)**2
    for i,s in enumerate(starts):
        add(s+.04,swoosh(),.095)
        add(s+.96,ping(710+i*55),.07)
    # A short, quiet confirmation chime at the end.
    add(END-.64,ping(620,.35),.10);add(END-.47,ping(830,.38),.095)
    peak=np.max(np.abs(out));out*=min(1,.96/max(peak,.001))
    with wave.open(str(path),'wb') as w:
        w.setnchannels(2);w.setsampwidth(2);w.setframerate(SR);w.writeframes((out*32767).astype('<i2').tobytes())
def main():
    scenes=[scene(i) for i in range(5)]
    tmp=ASSET.with_name('tutorial_video_only.mp4');audio=ASSET.with_name('tutorial_mix.wav')
    poster=scenes[0][0].copy();poster.alpha_composite(scenes[0][1]);poster.convert('RGB').save(ASSET.with_name('equify_tutorial_poster.jpg'),quality=90)
    count=math.ceil(END*FPS);video_duration=count/FPS
    proc=subprocess.Popen(['ffmpeg','-hide_banner','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-an','-c:v','libx264','-preset','fast','-crf','21','-pix_fmt','yuv420p',str(tmp)],stdin=subprocess.PIPE)
    for n in range(count):
        tm=n/FPS;i=max(k for k,s in enumerate(starts) if s<=tm)
        age=tm-starts[i];background,panel,target=scenes[i]
        e=1-(1-min(1,age/.33))**3;frame=background.copy()
        if e<1:
            fg=panel.copy();fg.putalpha(panel.getchannel('A').point(lambda a:round(a*e)))
            frame.alpha_composite(fg,(0,round((1-e)*40)))
        else:frame.alpha_composite(panel)
        overlay=Image.new('RGBA',(W,H));d=ImageDraw.Draw(overlay);pulse(d,*target,age-.96)
        frame.alpha_composite(overlay)
        proc.stdin.write(frame.convert('RGB').tobytes())
    proc.stdin.close()
    if proc.wait()!=0:raise SystemExit('encoder failed')
    write_audio(audio,video_duration)
    subprocess.run(['ffmpeg','-v','error','-y','-i',str(tmp),'-i',str(audio),'-map','0:v:0','-map','1:a:0','-c:v','copy','-c:a','aac','-b:a','128k','-movflags','+faststart','-shortest',str(ASSET)],check=True)
    tmp.unlink();audio.unlink();print(f'Video: {video_duration:.2f} s, H.264/AAC',flush=True)
if __name__=='__main__':main()
