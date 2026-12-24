# adds the Japanese font replacements to wine.inf(.in): jp.py FILE
import sys
f=sys.argv[1]; s=open(f,encoding='utf-8-sig').read()
P,M,S='BIZ UDPGothic','BIZ UDGothic','Noto Serif CJK JP'
r=[(k,P) for k in ('MS UI Gothic','MS PGothic','ＭＳ Ｐゴシック','Meiryo','メイリオ','Meiryo UI','Yu Gothic','游ゴシック','Yu Gothic UI')]+[(k,M) for k in ('MS Gothic','ＭＳ ゴシック')]+[(k,S) for k in ('MS Mincho','ＭＳ 明朝','MS PMincho','ＭＳ Ｐ明朝','Yu Mincho','游明朝')]
a='    Fonts,\\\n'; assert a in s; s=s.replace(a,a+'    JapaneseFonts,\\\n')
a='[Fonts]\n'; assert s.count(a)==1
s=s.replace(a,'''[JapaneseFonts]
; the fonts of Japanese Windows, replaced by free ones; only used when those are installed and the real ones are not
'''+''.join(f'HKCU,Software\\Wine\\Fonts\\Replacements,"{k}",2,"{v}"\n' for k,v in r)+'; Notepad would use System, whose Japanese bitmaps have no kanji; this is its font in Japanese Windows\nHKCU,Software\\Microsoft\\Notepad,"lfFaceName",2,"MS Gothic"\n'+'\n'+a)
open(f,'w',encoding='utf-8-sig').write(s)
