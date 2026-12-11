#!/bin/bash
cd "$(dirname "$0")"
export PATH="$PATH:/opt/mssql-tools18/bin"
sqlcmd -S localhost -U sa -P "${DB_PASSWORD:-EnviosG3_2026*}" -C -d BD_ENVIOS_G3 -i consultas_demo.sql -W -s " | "
