#!/bin/bash

# Get the directory where the current script resides
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &> /dev/null && pwd)

# Source the file using the absolute path
source "$SCRIPT_DIR/common.sh"

DEBUG=1

bgBoxColor="black"
channelBrandText="RHTSERVICES.NET"
subscribeBoxText="SUBSCRIBE AND FOLLOW TO SEE MORE HOME IMPROVEMENT PROJECTS"

exitWhenExcludedFilesPresent

removePreviousRenderFiles

lowercaseAllFileNames

for videoFile in "$(pwd)"/*.mp4
do
    audioFile="${videoFile}.m4a"

    # create normalized audio file
    /usr/bin/ffmpeg -y -hide_banner -i "${videoFile}" -map 0:a:0 -vn -af "loudnorm=I=-16:TP=-1:LRA=11" -c:a aac -b:a 192k "${audioFile}"

    audioCreated=$?
    if [ $audioCreated -gt 0 ]; then
        errorMessage "Unable to create audio file for ${audioFile}"
        continue
    fi

    ## Create TS formatted file
    tsFile="${videoFile}.ts"

    /usr/bin/ffmpeg -y -hide_banner -init_hw_device vaapi=foo:/dev/dri/renderD128 -hwaccel vaapi -hwaccel_output_format nv12 -safe 0 -i "${videoFile}" -i "${audioFile}" -filter_hw_device foo -vf "format=vaapi|nv12,hwupload" -vcodec h264_vaapi -shortest -map 0:v:0 -map 1:a:0 "${tsFile}";

    conversionReturnCode=$?
    if [ $conversionReturnCode -gt 0 ]; then
        infoMessage "Using CPU conversion for ${tsFile}"
        /usr/bin/ffmpeg -y -hide_banner -i "${videoFile}" -i "${audioFile}" -shortest -map 0:v:0 -map 1:a:0 "${tsFile}";

        commandReturnCode=$?
        if [ $commandReturnCode -gt 0 ]; then
            errorMessage "Unable to render with CPU"
        fi
    fi
done

createFfmpegInputFile ts

# render the video file without graphics included
if [ -e vertical ]; then
    renderVerticalVideo

    commandReturnCode=$?
    if [ $commandReturnCode -gt 0 ]; then
        errorMessage "Unable to render with CPU"
    fi
else
    ffmpeg -y -hide_banner -init_hw_device vaapi=foo:/dev/dri/renderD128 -hwaccel vaapi -hwaccel_output_format nv12 -f concat -safe 0 -i ffmpeg.input -filter_hw_device foo -vf "format=vaapi|nv12,hwupload" -vcodec h264_vaapi "outputNoGraphics.mp4";

    commandReturnCode=$?
    if [ $commandReturnCode -gt 0 ]; then
        infoMessage "Rendering with CPU"
        ffmpeg -y -hide_banner -f concat -i ffmpeg.input "outputNoGraphics.mp4";

        commandReturnCode=$?
        if [ $commandReturnCode -gt 0 ]; then
            errorMessage "Unable to render with CPU"
        fi
    fi
fi

# add graphics to video
videoGraphicsFilter="drawtext=textfile:'${channelBrandText}':fontcolor=white@0.6:fontsize=${fontSize}:${UPPERRIGHT}:box=1:boxcolor=${bgBoxColor}@0.4:boxborderw=10"

if [ "${subscribeBoxText}" != "" ]; then
    videoGraphicsFilter="${videoGraphicsFilter},drawtext=text='${subscribeBoxText}':fontcolor=white:box=1:boxcolor=${subscribeBoxColor}@1:boxborderw=20:fontsize=${fontSize}:${LOWERLEFT}:enable='if(lt(t,10),0,if(lt(mod(t-10,${brandDelaySeconds}),${ctaDuration}),1,0))'"
fi

debugMessage "Creating output without graphics file"

ffmpeg -y -hide_banner -init_hw_device vaapi=foo:/dev/dri/renderD128 -hwaccel vaapi -hwaccel_output_format nv12 -safe 0 -i outputNoGraphics.mp4 -filter_hw_device foo -vf "${videoGraphicsFilter}, format=vaapi|nv12,hwupload" -vcodec h264_vaapi -shortest -c:a copy outputFinal.mp4

commandReturnCode=$?
if [ $commandReturnCode -gt 0 ]; then
    infoMessage "Rendering with CPU"
    ffmpeg -y -hide_banner -i outputNoGraphics.mp4 -vf "${videoGraphicsFilter}" -shortest -c:a copy outputFinal.mp4;

    commandReturnCode=$?
    if [ $commandReturnCode -gt 0 ]; then
        errorMessage "Unable to render with CPU"
    fi
fi

tar -cJF archive.tar outputNoGraphics.mp4

infoMessage "Done rendering video"
