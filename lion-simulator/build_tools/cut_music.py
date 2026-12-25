"""Cuts and levels the four Pixabay tracks (recordings/web) into the game's music. Needs ffmpeg. python3 build_tools/cut_music.py"""
import os,glob,subprocess,re
from concurrent.futures import ThreadPoolExecutor
H=os.path.dirname(os.path.abspath(__file__))
# name, recording, from, to, fade in, fade out, loudness (LUFS). The first drums begin where they hit, after the slow build.
CUTS=[('calm1','music_unlimited-the-soul',0,151,2.5,3,-20),('calm2','atlasaudio-kalimba',0,128.5,.3,3,-20),('hunt1','alec_koff',18.62,64.2,.02,.6,-16),('hunt2','stereo_color',0,130.6,.02,.6,-16)]
def loud(f,af): return float(re.findall(r'I:\s+(-?[\d.]+) LUFS',subprocess.run(['ffmpeg','-hide_banner','-nostats','-i',f,'-af',af+',ebur128','-f','null','-'],capture_output=True,text=True).stderr)[-1])
def cut(c):
    n,r,a,b,fi,fo,to=c; f=glob.glob(f'{H}/recordings/web/{r}*')[0]; trim=f'atrim={a}:{b},asetpts=PTS-STARTPTS'; g=to-loud(f,trim); o=f'{H}/../audio/music_{n}.mp3'
    subprocess.run(['ffmpeg','-v','error','-y','-i',f,'-map','0:a','-map_metadata','-1','-af',f'{trim},volume={g}dB,alimiter=limit=0.84:level=0,afade=in:d={fi},afade=out:st={b-a-fo}:d={fo}','-c:a','libmp3lame','-b:a','192k',o],check=True); return f'{n}: gain {g:+.1f} dB, now {loud(o,"anull"):.1f} LUFS, {b-a:.0f} s, {os.path.getsize(o)//1024} KB'
print('\n'.join(ThreadPoolExecutor(4).map(cut,CUTS)))
