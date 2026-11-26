#!/usr/bin/env python3
# 修改 .miproject: 把 sound 资源指向短视频音频(用于缩短导出时间轴), 并设置 marker
# 用法: python3 -I patch_project_audio.py <project.miproject> [short.mp3]
# 配合: ffmpeg -y -f lavfi -i "sine=frequency=440:duration=1.0" -codec:a libmp3lame -q:a 9 short.mp3
import json, sys, os, shutil

proj = sys.argv[1]
audio = sys.argv[2] if len(sys.argv) > 2 else 'short.mp3'
bak = proj + '.bak_audio'
if not os.path.exists(proj):
    sys.exit(f'not found: {proj}')
shutil.copy(proj, bak)
d = json.load(open(proj, encoding='utf-8'))
changed = False
for r in d.get('resources', []):
    if r.get('type') == 'sound':
        print(f"sound resource {r.get('id')}: {r.get('filename')} -> {audio}")
        r['filename'] = audio
        changed = True
if not changed:
    print('WARN: 未找到 sound 资源(项目可能本就没有音频)')
d.setdefault('project', {}).setdefault('timeline', {})['marker'] = 24
json.dump(d, open(proj, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('done (backup:', bak, ')')
print('提示: 若时间轴长度由音频决定, 现在应缩短为 ~1s; 导出前确认时间轴总长')