#!/bin/bash

#verify json
cd backend/json-verifier/
odin run .
if [ $? -ne 0 ]; then
    exit 1
fi

#build frontend
cd ../../frontend/
elm make src/Main.elm --output=main.js

#run backend
cd ../backend
odin run . #i dont know why but this segfaults upon sigint in gitbash ?? annoying because run cant clean up exes
#can: ignore | build manually | use ps1