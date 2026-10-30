#!/bin/bash
cd frontend/
elm make src/Main.elm --output=main.js
cd ..
odin run . #i dont know why but this segfaults upon sigint in gitbash ??
#can: ignore | build manually | use ps1