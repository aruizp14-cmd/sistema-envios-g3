#!/bin/bash
# Prepara el sistema en GitHub Codespaces:
#  1) instala el driver ODBC 18, sqlcmd y pyodbc (solo la primera vez)
#  2) enciende SQL Server en un contenedor Docker
#  3) crea la base BD_ENVIOS_G3 con el script, si todavía no existe
# Uso: bash preparar_nube.sh             (normal)
#      bash preparar_nube.sh --reiniciar (vuelve a crear la base con los datos originales)
cd "$(dirname "$0")"
export PATH="$PATH:/opt/mssql-tools18/bin"
CLAVE="${DB_PASSWORD:-EnviosG3_2026*}"

if ! command -v sqlcmd >/dev/null 2>&1; then
  echo "== Instalando el driver ODBC y sqlcmd =="
  curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | sudo gpg --dearmor --yes -o /usr/share/keyrings/microsoft-prod.gpg
  sudo curl -fsSL https://packages.microsoft.com/config/debian/12/prod.list -o /etc/apt/sources.list.d/mssql-release.list
  sudo apt-get update -qq
  sudo ACCEPT_EULA=Y apt-get install -y -qq msodbcsql18 mssql-tools18 unixodbc-dev
fi
python -c "import pyodbc" 2>/dev/null || pip install -q pyodbc

echo "== Encendiendo SQL Server =="
for i in $(seq 1 30); do docker info >/dev/null 2>&1 && break; sleep 2; done
if docker ps -a --format '{{.Names}}' | grep -qx sqlserver; then
  docker start sqlserver >/dev/null
else
  docker run -d --name sqlserver --restart unless-stopped \
    -e ACCEPT_EULA=Y -e MSSQL_PID=Express -e MSSQL_SA_PASSWORD="$CLAVE" \
    -p 1433:1433 mcr.microsoft.com/mssql/server:2022-latest >/dev/null
fi
echo "Esperando a que SQL Server responda..."
for i in $(seq 1 90); do
  sqlcmd -S localhost -U sa -P "$CLAVE" -C -Q "SELECT 1" >/dev/null 2>&1 && break
  sleep 2
done

EXISTE=$(sqlcmd -S localhost -U sa -P "$CLAVE" -C -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.databases WHERE name='BD_ENVIOS_G3'" 2>/dev/null | tr -d '[:space:]')
if [ "$EXISTE" = "1" ] && [ "$1" != "--reiniciar" ]; then
  echo "== La base BD_ENVIOS_G3 ya existe. Todo listo. =="
else
  echo "== Creando la base BD_ENVIOS_G3 =="
  sqlcmd -S localhost -U sa -P "$CLAVE" -C -f 65001 -i BD_ENVIOS_G3.sql > /tmp/crear_bd.log 2>&1
  if grep -q "^Msg " /tmp/crear_bd.log; then
    echo "Hubo errores al crear la base. Revise: cat /tmp/crear_bd.log"
  else
    echo "== Base de datos creada correctamente. Todo listo. =="
  fi
fi
