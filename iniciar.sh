#!/bin/bash
# Abre el sistema en el escritorio de la nube (pestaña del puerto 6080)
cd "$(dirname "$0")"
export DISPLAY=:1
python app.py
