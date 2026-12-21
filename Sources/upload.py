# [INPUT]: 本地音频、FFmpeg、Music 自动化接口
# [OUTPUT]: 每行一条任务进度，退出码标记结果
# [POS]: 串行队列的单曲执行器，保留源文件和导入副本
# [PROTOCOL]: Update this header on change, then check AGENTS.md
import json, os, subprocess, sys, time, uuid
from pathlib import Path

os.environ['PATH'] = '/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin'
def run(*args):
    p = subprocess.run(args, capture_output=True, text=True, timeout=300)
    if p.returncode:
        raise ValueError(p.stderr.strip()[-400:] or '命令执行失败')
    return p.stdout.strip()

def music(code, *args):
    return run('osascript', '-e', 'on run argv\ntell application "Music"\n' + code +
               '\nend tell\nend run', *args)

def probe(path):
    data = json.loads(run('ffprobe','-v','error','-show_streams','-show_format','-of','json',path))
    audio = [s for s in data['streams'] if s['codec_type']=='audio']
    if len(audio)!=1:
        raise ValueError('需要恰好一条音轨')
    cover = next((s for s in data['streams'] if s['disposition']['attached_pic']),None)
    return data['format'],audio[0],cover

def candidates(title, artist, duration):
    js = '''function run(a){
    const list=Application("Music").libraryPlaylists[0].tracks.whose({name:{_contains:a[0]}})()
    return JSON.stringify(list.filter(t=>Math.abs(t.duration()-Number(a[2]))<2 &&
        (!a[1] || !t.artist() || t.artist()===a[1])).map(t=>t.cloudStatus()))
    }'''
    return json.loads(run('osascript','-l','JavaScript','-e',js,title,artist,str(duration)))

def upload(src, test=False):
    fmt,a,pic=probe(src)
    tags={k.lower():v for k,v in fmt.get('tags',{}).items()}
    title=tags.get('title') or src.stem
    album=tags.get('album','')
    artist=tags.get('artist','')
    duration=float(a.get('duration') or fmt['duration'])
    rate=int(a.get('bit_rate',0))//1000
    codec='copy' if a['codec_name']=='alac' or (a['codec_name']=='aac' and rate>96) else 'alac'
    if a['codec_name']=='mp3' and rate>96:
        codec='direct'
    info=f"{a['codec_name'].upper()} · {rate or '未知'} kbps"
    print(info,'· 正在检查')
    def existing():
        states=candidates(title,artist,duration)
        if any(s not in ['error','ineligible','duplicate','removed'] for s in states):
            print('发现相似版本，已暂停导入 ·',', '.join(states))
            return True
        return False
    if not test and existing():
        return
    for retry in range(2):
        out=src
        if codec!='direct':
            root=Path.cwd() if test else Path.home()/'Music'/'Apple Music Uploader'
            folder=root/uuid.uuid4().hex
            folder.mkdir(parents=True)
            out=folder/'track.m4a'
            suffix=' (Upload '+folder.name[:6]+')' if retry else ''
            print(info,'·', '无损换封装' if codec=='copy' else '转换为 ALAC')
            art=['-map','0:'+str(pic['index']),'-c:v','copy' if pic['codec_name'] in ('png','mjpeg') else 'mjpeg','-disposition:v','attached_pic'] if pic else []
            run('ffmpeg','-nostdin','-v','error','-n','-i',src,'-map','0:a:0',*art,
                '-map_metadata','0','-c:a',codec,'-metadata','title='+title+suffix,
                '-metadata','album='+album+suffix,out)
            f,b,c=probe(out)
            if abs(float(f['duration'])-duration)>1 or (pic and not c) or any(
                f.get('tags',{}).get(k,'')!=v for k,v in [('title',title+suffix),('album',album+suffix),('artist',artist)]):
                raise ValueError('输出时长、标签或封面校验失败')
        if out.stat().st_size>200000000:
            raise ValueError('文件超过 200 MB')
        if test:
            print(out)
            return
        print('正在导入音乐资料库')
        pid=music('set p to my POSIX file (item 1 of argv)\nset tr to add p to library playlist 1\nreturn persistent ID of tr',str(out))
        lookup='set trackID to item 1 of argv\nset tr to first track of library playlist 1 whose persistent ID is trackID\n'
        print('已导入',pid)
        try:
            run('osascript','-e','''tell application "System Events" to tell process "Music"
            repeat with labels in {{"文件","资料库","更新云端资料库"},{"File","Library","Update Cloud Library"}}
              try
                click menu item (item 3 of labels) of menu 1 of menu item (item 2 of labels) of menu 1 of menu bar item (item 1 of labels) of menu bar 1
                return
              end try
            end repeat
            error "请手动更新云端资料库"
            end tell''')
        except (ValueError,subprocess.TimeoutExpired):
            print('请手动更新云端资料库，并检查辅助功能权限')
        status=lambda: music(lookup+'return cloud status of tr',pid)
        for n in range(19):
            if n:
                time.sleep(10)
            state=status()
            if state not in ('unknown','waiting'):
                break
            print(f'等待云端确认 · {n*10} 秒 · {pid}')
        if state=='uploaded' and retry:
            print('已上传，正在恢复标签',pid)
            music(lookup+'''if cloud status of tr is not uploaded then error "状态改变"
set name of tr to item 2 of argv
set album of tr to item 3 of argv
if (name of tr is not (item 2 of argv)) or (album of tr is not (item 3 of argv)) then error "标签恢复失败"''',pid,title,album)
            state=status()
        if state in ('uploaded','matched'):
            print(('已上传' if state=='uploaded' else '已匹配，未确认原音频上传')+' · '+info+' · '+pid)
            return
        if not retry and state=='duplicate' and not existing():
            print('重复 · 临时改名重试一次')
            codec='alac' if codec=='direct' else codec
            continue
        raise ValueError('云端状态 '+state+' · '+pid+'，请在音乐中核对')
if __name__=='__main__':
    try:
        upload(Path(sys.argv[1]).resolve(),sys.argv[2:]==['--test'])
    except Exception as e:
        print('未完成 ·',e)
        sys.exit(1)
