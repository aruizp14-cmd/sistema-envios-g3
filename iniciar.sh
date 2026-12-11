#!/bin/bash
# Abre el sistema en el escritorio de la nube (pestaña del puerto 6080)
cd "$(dirname "$0")"
export DISPLAY=:1
export DB_SERVER="${DB_SERVER:-localhost}" DB_USER="${DB_USER:-sa}" DB_PASSWORD="${DB_PASSWORD:-EnviosG3_2026*}"
python app.py
