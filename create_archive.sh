#!/bin/bash

# #############################################################################
#
# create archive from each of the files in a specified directory
#
# #############################################################################

if [ -z "$1" || "$1" == "" ]; then   
    echo "Directory not provided"
fi 

if [ ! -d "$1" ]; then
    echo "Directory does not exist"
fi

cd "$1"

for DIRECTORY in */
do
    [[ -d "$DIRECTORY" ]] || continue

    echo "$(date) Archiving ${DIRECTORY}"

    ARCHIVE="${DIRECTORY%/}.tar.xz"
    echo "$(date) Archive file name ${ARCHIVE}"

    tar -cJf "$ARCHIVE" "$DIRECTORY"

    echo "Done archiving ${DIRECTORY}"
    
    EXIT_CODE=$?

    if [[ $EXITCODE -eq 0 ]]; then
        echo "$(date) Removing ${DIRECTORY}"

        rm -r "${DIRECTORY}"

        echo "$(date) Done removing ${DIRECTORY}"
    else 
        echo "$(date) Error occurred while archiving. Exit code ${EXITCODE}"
    fi

    echo "$(date) Done archiving ${DIRECTORY}"
done
