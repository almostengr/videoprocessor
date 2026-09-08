#!/bin/bash

for DIRECTORY in */
do
    [[ -d "$DIRECTORY" ]] || continue

    echo "$(date) Archiving ${DIRECTORY}"

    ARCHIVE="${DIRECTORY%/}.tar.xz"
    echo "$(date) Archive file name ${ARCHIVE}"

    tar -cJf "$ARCHIVE" "$DIRECTORY"

    EXITCODE=$?

    if [[ $EXITCODE -eq 0 ]]; then
        echo "$(date) Removing ${DIRECTORY}"

        rm -r "${DIRECTORY}"

        echo "$(date) Done removing ${DIRECTORY}"
    else 
        echo "$(date) Error occurred while archiving. Exit code ${EXITCODE}"
    fi

    echo "$(date) Done archiving ${DIRECTORY}"
done
