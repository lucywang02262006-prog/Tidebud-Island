import wave,glob,numpy as np
for n,src in zip(['music','sea','rain','step','plant','pick','coin'],['music-60s*','music-20s*','music-15s*','step','plant','pick','coin']):
 with wave.open(glob.glob('.build/audio_source/'+src+'.wav')[0]) as f:
  a=np.frombuffer(f.readframes(f.getnframes()),'<i2').reshape(-1,2).astype(float)
  if len(a)<96000:
   idx=np.where(np.abs(a).max(1)>np.max(np.abs(a))*.065)[0]
   a=a[max(0,idx[0]-600):idx[-1]+1800]
  else:
   k=24000
   t=np.linspace(0,1,k)[:,None]
   a[-k:]=a[-k:]*(1-t)+a[:k]*t
   a=a[k:]
  with wave.open('game/audio/'+n+'.wav','wb') as out:
   out.setparams((2,2,48000,0,'NONE','NONE'))
   out.writeframes((a*26000/max(1,np.abs(a).max())).astype('<i2').tobytes())
  print(n,len(a)/48000)

