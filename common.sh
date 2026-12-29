#!/bin/bash

PATH="/usr/bin/:/bin:/usr/sbin:/sbin:${PATH}"

BASE_DIRECTORY="/mnt/d74511ce-4722-471d-8d27-05013fd521b3/videos"
DEBUG=1

INCOMING_DIRECTORY="${BASE_DIRECTORY}/incoming"
PROCESSED_DIRECTORY="${BASE_DIRECTORY}/processed"
ARCHIVE_DIRECTORY="${BASE_DIRECTORY}/archive"
ERROR_DIRECTORY="${BASE_DIRECTORY}/error"
ACTIVE_FILE="${BASE_DIRECTORY}/.active.txt"

MUSIC_DIRECTORY="/mnt/d74511ce-4722-471d-8d27-05013fd521b3/ytvideostructure/07music/"
MIX_AUDIO_TRACK_FILE="${MUSIC_DIRECTORY}mix07.mp3"

PADDING=70 # Padding for the graphics from the end of the screen
UPPERLEFT="x=${PADDING}:y=${PADDING}"
UPPERCENTER="x=(w-tw)/2:y=${PADDING}"
UPPERRIGHT="x=w-tw-${PADDING}:y=${PADDING}"
CENTERED="x=(w-tw)/2:y=(h-th)/2"
LOWERLEFT="x=${PADDING}:y=h-th-${PADDING}"
LOWER_LEFT1="x=${PADDING}:y=h-th-${PADDING}-50"
LOWERCENTER="x=(w-tw)/2:y=h-th-${PADDING}"
LOWERRIGHT="x=w-tw-${PADDING}:y=h-th-${PADDING}"

videoDirectory=""
TIMESTAMP=$(date +'%Y%m%d.%H%M%S')
LOG_DIRECTORY="/home/almostengr/Documents/videoprocessor"
LOG_FILE="${LOG_DIRECTORY}/${TIMESTAMP}.log"
dayOfWeek=$(date +%u)

FINAL_OUTPUT_VERTICAL="outputVerticalFinal.mp4"
FINAL_OUTPUT_HORIZONTAL="outputFinal.mp4"

ctaDuration=7
subscribeBoxColor="black"
# subscribeBoxText=""

followBoxColor="black"
# followPageText=""

bgBoxColor="black"
brandDelaySeconds=297
fontSize="h/34"

DASHCAM_BRANDING="Kenny Ram Dash Cam"
ALMOSTENGR_BRANDING="@almostengr"
RHTSERVICES_BRANDING="rhtservices.net"
CARRIAGE_HILLS_BRANDING="Carriage Hills Neighborhood Assocation"

check_disk_space() {
    # Set your minimum required space in Gigabytes (e.g., 20 GB)
    local MIN_SPACE_GB=20
    
    # Specify the directory where your rendering/processing happens
    local TARGET_DIR="${BASE_DIRECTORY}" 
    
    # Extract available space in KB using df, then convert to GB
    # 'df -k' ensures portability across different Unix flavors
    local AVAILABLE_KB=$(df -k "$TARGET_DIR" | awk 'NR==2 {print $4}')
    local AVAILABLE_GB=$(( AVAILABLE_KB / 1024 / 1024 ))

    #  "Checking disk space..."
    # echo "Available space in $(realpath "$TARGET_DIR"): ${AVAILABLE_GB} GB"

    if [ "$AVAILABLE_GB" -lt "$MIN_SPACE_GB" ]; then
        errorMessage "CRITICAL ERROR: Insufficient disk space!" >&2
        errorMessage "Required: ${MIN_SPACE_GB} GB | Available: ${AVAILABLE_GB} GB" >&2
        
        # If you set up a webhook alert later, trigger it here:
        # send_webhook_alert "Disk space low! Render canceled for folder: $(basename "$PWD")"
        
        exit 1
    fi
    
    # echo "Disk space check passed. Proceeding with video generation..."
}

checkDiskSpace() {
	PERCENTAGE_USED=$(df -h  .  | tail -1 | awk '{print $5}' | sed 's/%//g')

	if [ $PERCENTAGE_USED -gt 90 ]; then
		errorMessage "Not enough free disk space: ${PERCENTAGE_USED}%"
		exit 9
	fi
}

getFirstVideoDirectory() {
    videoDirectory=$(ls -trd1 */ --time=birth | grep -i -v errorOccurred |  cut -f1 -d'/' | head -1)
    if [ "$videoDirectory" == "" ]; then
        infoMessage "No videos to process"
        removeActiveFile
        exit 6
    fi

    videoDirectory="${videoDirectory%/}"
    infoMessage "Processing ${videoDirectory}"

    return ${videoDirectory}
}

selectMixTrack()
{
    MUSIC_DIRECTORY="/mnt/d74511ce-4722-471d-8d27-05013fd521b3/ytvideostructure/07music/"

    case $dayOfWeek in
        0)
	    MIX_AUDIO_TRACK_FILE="${MUSIC_DIRECTORY}mix01.mp3"
        ;;

        1)
	    MIX_AUDIO_TRACK_FILE="${MUSIC_DIRECTORY}mix02.mp3"
        ;;

        2)
	    MIX_AUDIO_TRACK_FILE="${MUSIC_DIRECTORY}mix03.mp3"
        ;;

        3)
	    MIX_AUDIO_TRACK_FILE="${MUSIC_DIRECTORY}mix04.mp3"
        ;;

        4)
	    MIX_AUDIO_TRACK_FILE="${MUSIC_DIRECTORY}mix05.mp3"
        ;;

        5)
	    MIX_AUDIO_TRACK_FILE="${MUSIC_DIRECTORY}mix06.mp3"
        ;;

        *)
	    MIX_AUDIO_TRACK_FILE="${MUSIC_DIRECTORY}mix07.mp3"
        ;;
    esac
}

errorMessage()
{
    echo "ERROR $(date) $1" | tee -a "${LOG_FILE}"
    if [ "${videoDirectory}" != "" ]; then
        echo "$1" > "errorOccurred.txt"
    fi

    exit 4
}

infoMessage()
{
    echo "INFO $(date) $1" | tee -a "${LOG_FILE}"
}

debugMessage()
{
    if [ $DEBUG -eq 1 ]; then
        echo "DEBUG $(date) $1" | tee -a "${LOG_FILE}"
    fi
}

changeToIncomingDirectory()
{
    mkdir -p "${INCOMING_DIRECTORY}"
    cd "${INCOMING_DIRECTORY}" || exit
    pwd
}

removeActiveFile()
{
    if [ -e "$ACTIVE_FILE" ]; then
        debugMessage "Removing active file"
        rm "$ACTIVE_FILE"
    fi
}

createFfmpegInputFile()
{
    debugMessage "Video format type: $1"
    # touch ffmpeg.input

    # for tsFile in "$(pwd)"/*$1
    # do
    #     echo "file '${tsFile}'" >> ffmpeg.input
    # done
    # if input file does not exist, then create it based on the folder contents
    if [ ! -f "ffmpeg.input" ]; then
        # debugMessage "Video format type: $1"
        debugMessage "Creating ffmpeg.input file"
        touch ffmpeg.input

        for tsFile in "$(pwd)"/*$1
        do
            echo "file '${tsFile}'" >> ffmpeg.input
        done
    fi
}

# check for single process running
exitWhenActiveFilePresent() {
    if [ -e "$ACTIVE_FILE" ]; then
        errorMessage "Active file was found. If no files are being processed, then manually remove it."
        exit 5
    fi

    touch "$ACTIVE_FILE"
}

createMissingDirectories() {
    mkdir -p "${ARCHIVE_DIRECTORY}"
    mkdir -p "${INCOMING_DIRECTORY}"
    mkdir -p "${PROCESSED_DIRECTORY}"
    mkdir -p "${LOG_DIRECTORY}"
}

lowercaseAllFileNames() {
    /usr/bin/rename 'y/A-Z/a-z/' *
    result=$?

    if [ "${result}" -gt 0 ]; then
        errorMessage "Rename binary not installed. Run sudo apt-get install rename"
        exit 7
    fi
}

exitWhenExcludedFilesPresent() {
    # stop processing if excluded files are present
    fileCount=$(find . -type f \( -name "*.kdenlive" -o -name "details.txt" -o -name "outputFinal.mp4" -o -name "outputNoGraphics.mp4" \) | wc -l)

    if [ $fileCount -gt 0 ]; then
        # mv "$1" "$1.errorOccurred"
        errorMessage "Invalid files present. Please remove the files from the directory"
        exit 10
    fi
}

removePreviousRenderFiles() {
    rm *ts *mp3 *m4a
}

moveFinalOutputFIle() {
    mv outputFinal.mp4 "${ARCHIVE_DIRECTORY}/${videoDirectory}.mp4"
}

archiveVideoDirectory() {
    debugMessage "Archiving video file ${tarballArchiveFile}"

    tarballArchiveFile="${videoDirectory}.tar.xz"
    tar -cJf "$tarballArchiveFile" outputNoGraphics.mp4

    returnCode=$?
    return ${returnCode}
}

moveArchive(){
    if [ ${returnCode} -gt 0 ]; then
        errorMessage "Unable to archive video file."
        mv "${fullVideoDirectory}" "${ERROR_DIRECTORY}"
    fi
    mv "${tarballArchiveFile}" "${ARCHIVE_DIRECTORY}/${tarballArchiveFile}"
}

renderVerticalVideo() {
    ffmpeg -y -hide_banner -f concat -safe 0 -i ffmpeg.input -vf "scale=1920:1080,boxblur=50" -an background.mp4

    ffmpeg -y -hide_banner -f concat -safe 0 -i ffmpeg.input -c:v copy -c:a copy foreground.mp4

    ffmpeg -y -hide_banner -i foreground.mp4 -i background.mp4 -filter_complex "[0:v]setpts=PTS-STARTPTS[fg];[1:v]setpts=PTS-STARTPTS[bg];[bg][fg]overlay=(W-w)/2:(H-h)/2" -c:a copy "outputNoGraphics.mp4"
}

renderFinalVideo() { 
    local videoGraphicsFilter="$1"

    debugMessage "Creating output with graphics file"

    /usr/bin/ffmpeg -y -hide_banner -init_hw_device vaapi=foo:/dev/dri/renderD128 -hwaccel vaapi -hwaccel_output_format nv12 -safe 0 -i outputNoGraphics.mp4 -filter_hw_device foo -vf "${1}, format=vaapi|nv12,hwupload" -vcodec h264_vaapi -shortest -c:a copy outputFinal.mp4

    commandReturnCode=$?
    if [ $commandReturnCode -gt 0 ]; then
        infoMessage "Rendering with CPU"
        /usr/bin/ffmpeg -y -hide_banner -i outputNoGraphics.mp4 -vf "${videoGraphicsFilter}" -shortest -c:a copy outputFinal.mp4;

        commandReturnCode=$?
        if [ $commandReturnCode -gt 0 ]; then
            errorMessage "Unable to render with CPU"
        fi
    fi
}

loadChannelDashCam() { 
    # AUDIO=$(selectMixTrack())
    CHANNEL_BRAND_TEXT="KENNY RAM DASH CAM"
    BRAND_TEXT_BG_COLOR="green"
    ARCHIVE_DIRECTORY="${BASE_DIRECTORY}/archive_dashcam"
}

loadChannelDashCamCar() { 
    # AUDIO=$(selectMixTrack())
    CHANNEL_BRAND_TEXT="KENNY RAM DASH CAM"
    BRAND_TEXT_BG_COLOR="green"
    ARCHIVE_DIRECTORY="${BASE_DIRECTORY}/archive_dashcam"
}

loadChannelDashCamTruck() { 
    # AUDIO=$(selectMixTrack())
    CHANNEL_BRAND_TEXT="KENNY RAM DASH CAM"
    BRAND_TEXT_BG_COLOR="green"
    ARCHIVE_DIRECTORY="${BASE_DIRECTORY}/archive_dashcam"
}

loadChannelAlmostengr() { 
    CHANNEL_BRAND_TEXT="@ALMOSTENGR"
    ARCHIVE_DIRECTORY="${BASE_DIRECTORY}/archive_personal"
}

loadChannelRhtServices() { 
    CHANNEL_BRAND_TEXT="RHTSERVICES.NET"
    BRAND_TEXT_BG_COLOR="Darkorange"
    ARCHIVE_DIRECTORY="${BASE_DIRECTORY}/archive_handyman"
}

loadToastmasters() { 
    CHANNEL_BRAND_TEXT="TOWERTOASTMASTERS.ORG"
    BRAND_TEXT_BG_COLOR="royalblue"
    ARCHIVE_DIRECTORY="${BASE_DIRECTORY}/archive_toastmasters"
}

loadChannelCarriageHills(){ 
    CHANNEL_BRAND_TEXT="CARRIAGE HILLS NEIGHBORHOOD ASSOCIATION"
    BRAND_TEXT_BG_COLOR="green"
    ARCHIVE_DIRECTORY="${BASE_DIRECTORY}/archive_chna"
}

loadChannelLightShow() { 
    CHANNEL_BRAND_TEXT="$(date +%Y) CHRISTMAS LIGHT SHOW"
    BRAND_TEXT_BG_COLOR="maroon"
    ARCHIVE_DIRECTORY="${BASE_DIRECTORY}/archive_personal"
}   

if [ $DEBUG -eq 1 ]; then
    set -x
fi

touch "${LOG_FILE}"

# remove wild card files from being shown
shopt -s nullglob

# clean up old log files
find "${LOG_DIRECTORY}" -mtime +30 -exec rm {} \;
