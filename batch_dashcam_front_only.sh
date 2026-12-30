#!/bin/bash

## process multiple video files in the same directory

for directory in */
do
    cd "${directory}"
    bash dashcam_front_only.sh
    cd ..
done
