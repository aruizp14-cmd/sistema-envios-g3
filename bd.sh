#!/bin/bash
# Menu para mostrar la base de datos BD_ENVIOS_G3 en la nube
cd "$(dirname "$0")"
export PATH="$PATH:/opt/mssql-tools18/bin"
SQL() { sqlcmd -S localhost -U sa -P "${DB_PASSWORD:-EnviosG3_2026*}" -C -d BD_ENVIOS_G3 -W -s " | " "$@"; }
while true; do
  echo ""
  echo "========= BASE DE DATOS BD_ENVIOS_G3 ========="
  echo " 1) Ver las 28 tablas y cuantos registros tiene cada una"
  echo " 2) Ver las 37 relaciones (llaves foraneas)"
  echo " 3) Ver los datos de una tabla"
  echo " 4) Ver la estructura de una tabla (columnas, tipos, PK, FK)"
  echo " 5) Ver procedimientos, funciones, vistas y disparadores"
  echo " 6) Ejecutar las 5 consultas de demostracion"
  echo " 0) Salir"
  read -p "Elija una opcion: " op
  case "$op" in
    1) SQL -Q "SET NOCOUNT ON; SELECT t.name AS tabla, SUM(p.rows) AS registros FROM sys.tables t JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0,1) GROUP BY t.name ORDER BY t.name" ;;
    2) SQL -Q "SET NOCOUNT ON; SELECT tp.name AS tabla_hija, cp.name AS columna_fk, tr.name AS tabla_padre, fk.name AS llave_foranea FROM sys.foreign_keys fk JOIN sys.foreign_key_columns fkc ON fkc.constraint_object_id = fk.object_id JOIN sys.tables tp ON tp.object_id = fk.parent_object_id JOIN sys.columns cp ON cp.object_id = fkc.parent_object_id AND cp.column_id = fkc.parent_column_id JOIN sys.tables tr ON tr.object_id = fk.referenced_object_id ORDER BY tp.name, cp.name" ;;
    3|4)
      read -p "Nombre de la tabla (ej. MAE_CLIENTE): " t
      t=$(echo "$t" | tr '[:lower:]' '[:upper:]' | tr -cd 'A-Z_')
      if [ -z "$(SQL -h -1 -Q "SET NOCOUNT ON; SELECT name FROM sys.tables WHERE name = '$t'")" ]; then
        echo "No existe la tabla '$t'. Use la opcion 1 para ver los nombres."
      elif [ "$op" = "3" ]; then
        SQL -Q "SET NOCOUNT ON; SELECT TOP 15 * FROM dbo.$t"
      else
        SQL -Q "SET NOCOUNT ON; SELECT c.name AS columna, ty.name AS tipo, CASE WHEN c.is_nullable = 1 THEN 'SI' ELSE 'NO' END AS acepta_nulo, CASE WHEN EXISTS (SELECT 1 FROM sys.index_columns ic JOIN sys.indexes i ON i.object_id = ic.object_id AND i.index_id = ic.index_id WHERE i.is_primary_key = 1 AND ic.object_id = c.object_id AND ic.column_id = c.column_id) THEN 'PK' ELSE '' END AS pk, ISNULL((SELECT TOP 1 'FK -> ' + OBJECT_NAME(f.referenced_object_id) FROM sys.foreign_key_columns f WHERE f.parent_object_id = c.object_id AND f.parent_column_id = c.column_id), '') AS fk FROM sys.columns c JOIN sys.types ty ON ty.user_type_id = c.user_type_id WHERE c.object_id = OBJECT_ID('dbo.$t') ORDER BY c.column_id"
      fi ;;
    5) SQL -Q "SET NOCOUNT ON; SELECT CASE type WHEN 'P' THEN 'PROCEDIMIENTO' WHEN 'FN' THEN 'FUNCION' WHEN 'V' THEN 'VISTA' WHEN 'TR' THEN 'DISPARADOR' END AS tipo, name AS nombre FROM sys.objects WHERE type IN ('P','FN','V','TR') AND is_ms_shipped = 0 ORDER BY tipo, name" ;;
    6) SQL -i consultas_demo.sql ;;
    0) break ;;
    *) echo "Opcion no valida." ;;
  esac
  read -p "Presione Enter para volver al menu..." x
done
