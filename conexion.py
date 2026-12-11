"""Conexión con la base de datos BD_ENVIOS_G3 en SQL Server.

Toda la aplicación usa la función ejecutar(), que llama a los procedimientos
almacenados de la base de datos. Así la lógica y las validaciones del negocio
quedan en SQL Server y la interfaz solo muestra y envía datos.
"""
import os
import re
import pyodbc

# ---- Configuración: cambie estos valores si su servidor tiene otro nombre ----
# En Windows se usa SQL Server Express con autenticación de Windows.
# En la nube (GitHub Codespaces) estas variables vienen de .devcontainer y se usa usuario y contraseña.
SERVIDOR = os.environ.get("DB_SERVER", r"localhost\SQLEXPRESS")
BASE_DATOS = "BD_ENVIOS_G3"
USUARIO = os.environ.get("DB_USER")
CLAVE = os.environ.get("DB_PASSWORD")

_conexion = None


def _elegir_driver():
    """Elige el controlador ODBC de SQL Server instalado en la computadora."""
    disponibles = pyodbc.drivers()
    for nombre in ("ODBC Driver 18 for SQL Server", "ODBC Driver 17 for SQL Server", "SQL Server"):
        if nombre in disponibles:
            return nombre
    raise RuntimeError("No se encontró un controlador ODBC de SQL Server. "
                       "Instale 'ODBC Driver 18 for SQL Server'.")


def conectar():
    """Abre (una sola vez) la conexión con la base de datos."""
    global _conexion
    if _conexion is None:
        driver = _elegir_driver()
        cadena = f"DRIVER={{{driver}}};SERVER={SERVIDOR};DATABASE={BASE_DATOS};"
        if USUARIO:
            cadena += f"UID={USUARIO};PWD={CLAVE};"     # nube: usuario y contraseña
        else:
            cadena += "Trusted_Connection=yes;"          # Windows: autenticación de Windows
        if "ODBC Driver" in driver:
            cadena += "TrustServerCertificate=yes;"
        _conexion = pyodbc.connect(cadena, autocommit=True)
    return _conexion


def ejecutar(procedimiento, **parametros):
    """Ejecuta un procedimiento almacenado con parámetros con nombre.

    Devuelve (columnas, filas) del primer resultado, o ([], []) si no hay resultado.
    """
    cursor = conectar().cursor()
    nombres = list(parametros.keys())
    sql = f"EXEC {procedimiento} " + ", ".join(f"@{n} = ?" for n in nombres)
    cursor.execute(sql, [parametros[n] for n in nombres])
    columnas, filas = [], []
    while True:
        if cursor.description:
            columnas = [c[0] for c in cursor.description]
            filas = [tuple(f) for f in cursor.fetchall()]
            break
        if not cursor.nextset():
            break
    cursor.close()
    return columnas, filas


def mensaje_error(error):
    """Convierte un error de SQL Server en un mensaje claro para el usuario."""
    texto = str(error.args[1]) if len(error.args) > 1 else str(error)
    mensajes = re.findall(r"\[SQL Server\](.*?)(?:\s*\(\d+\)|;\s*\[|$)", texto, flags=re.S)
    for m in mensajes:
        m = m.strip()
        bajo = m.lower()
        if m and "desencadenador" not in bajo and "ended in the trigger" not in bajo:
            return m
    return texto
