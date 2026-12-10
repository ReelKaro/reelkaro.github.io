#!/bin/bash
# Builds v/<name>.mp4 (10 s: 8 s AI clip + 2 s "Link in bio" end card), v/<name>.jpg and a 360 px v/<name>-s.jpg from list.txt
set -u
F=fonts/Poppins-Bold.ttf; mkdir -p v raw t
printf '%s' "Link in bio" > t/cta
while IFS='|' read -r n j a b; do
  [ -z "$n" ] && continue
  curl -sfL -o raw/$n.mp4 "https://aivideoz.tech/media/generations/aivideoz_video_$j.mp4" || { echo "skip $n"; continue; }
  if ! ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 raw/$n.mp4 </dev/null | grep -q .; then
    ffmpeg -nostdin -v error -y -i raw/$n.mp4 -f lavfi -i anullsrc=r=48000:cl=stereo -c:v copy -c:a aac -shortest raw/${n}_a.mp4 && mv raw/${n}_a.mp4 raw/$n.mp4
  fi
  printf '%s' "$a" > t/$n.1; printf '%s' "$b" > t/$n.2
  ffmpeg -nostdin -v error -y -i raw/$n.mp4 -filter_complex "[0:v]scale=540:960:force_original_aspect_ratio=increase,crop=540:960,fps=30,tpad=stop_mode=clone:stop_duration=2,drawtext=fontfile=$F:textfile=t/$n.1:fontsize=30:fontcolor=white:borderw=3:bordercolor=black@0.85:x=(w-text_w)/2:y=h*0.17:enable='lt(t,3.6)',drawtext=fontfile=$F:textfile=t/$n.2:fontsize=30:fontcolor=white:borderw=3:bordercolor=black@0.85:x=(w-text_w)/2:y=h*0.72:enable='between(t,3.6,8)',drawbox=x=0:y=0:w=iw:h=ih:color=black@0.35:t=fill:enable='gte(t,8)',drawtext=fontfile=$F:textfile=t/cta:fontsize=44:fontcolor=white:borderw=3:bordercolor=black@0.6:x=(w-text_w)/2:y=(h-text_h)/2:enable='gte(t,8)'[v];[0:a]apad=pad_dur=2,afade=t=out:st=8:d=2[a]" -map "[v]" -map "[a]" -t 10 -c:v libx264 -preset veryfast -crf 28 -pix_fmt yuv420p -movflags +faststart -c:a aac -b:a 96k -ac 2 v/$n.mp4 \
    && ffmpeg -nostdin -v error -y -ss 1.2 -i v/$n.mp4 -frames:v 1 -q:v 4 v/$n.jpg \
    && ffmpeg -nostdin -v error -y -i v/$n.jpg -vf scale=360:-2 -q:v 5 v/$n-s.jpg && echo "ok $n"
done < list.txt
# Hero poster: the bandhani dupatta frame at 3.2 s shows the fabric lifted with its pattern visible.
if [ -f v/dupatta.mp4 ]; then
  ffmpeg -nostdin -v error -y -ss 3.2 -i v/dupatta.mp4 -frames:v 1 -q:v 4 v/hero.jpg
  ffmpeg -nostdin -v error -y -i v/hero.jpg -vf scale=360:-2 -q:v 5 v/hero-s.jpg
fi
