"""Sistema de gestión de envíos - Grupo 3
Aplicación de escritorio (Python + Tkinter) conectada a SQL Server.

Ejecutar con:  python app.py
"""
import json
import datetime as dt
from decimal import Decimal, InvalidOperation
import tkinter as tk
from tkinter import ttk, messagebox

import pyodbc
import conexion as db

COLOR_PRIMARIO = "#1b3247"
COLOR_FONDO = "#f3f5f8"


# =====================================================================
# Utilidades de la interfaz
# =====================================================================
def llamar(procedimiento, **parametros):
    """Llama a un procedimiento y muestra el error de SQL Server si ocurre."""
    try:
        return db.ejecutar(procedimiento, **parametros)
    except pyodbc.Error as error:
        messagebox.showerror("No se pudo completar la operación", db.mensaje_error(error))
        return None


def mostrar_mensaje(resultado, titulo="Operación realizada"):
    """Muestra la columna 'mensaje' que devuelven los procedimientos."""
    if resultado is None:
        return False
    columnas, filas = resultado
    if filas and "mensaje" in columnas:
        messagebox.showinfo(titulo, filas[0][columnas.index("mensaje")])
    return True


def formato(valor):
    if valor is None:
        return ""
    if isinstance(valor, Decimal):
        return f"{valor:,.2f}"
    if isinstance(valor, dt.datetime):
        return valor.strftime("%d/%m/%Y %H:%M")
    if isinstance(valor, dt.date):
        return valor.strftime("%d/%m/%Y")
    return str(valor)


def texto(entry):
    valor = entry.get().strip()
    return valor or None


def decimal(entry, nombre, obligatorio=True):
    valor = entry.get().strip().replace(",", ".")
    if not valor:
        if obligatorio:
            raise ValueError(f"Ingrese {nombre}.")
        return None
    try:
        numero = Decimal(valor)
    except InvalidOperation:
        raise ValueError(f"{nombre.capitalize()} debe ser un número.")
    if numero < 0:
        raise ValueError(f"{nombre.capitalize()} no puede ser negativo.")
    return numero


def fecha(entry, nombre):
    valor = entry.get().strip()
    try:
        return dt.datetime.strptime(valor, "%Y-%m-%d").date().isoformat()
    except ValueError:
        raise ValueError(f"{nombre.capitalize()} debe tener el formato AAAA-MM-DD.")


class Combo(ttk.Combobox):
    """Lista desplegable que guarda el id de cada opción de un catálogo."""

    def __init__(self, padre, catalogo=None, width=30, **kw):
        super().__init__(padre, state="readonly", width=width, **kw)
        self.ids = []
        self.catalogo = catalogo
        if catalogo:
            self.cargar()

    def cargar(self, filas=None):
        if filas is None:
            resultado = llamar("SP_CATALOGO_LISTAR", catalogo=self.catalogo)
            filas = resultado[1] if resultado else []
        self.ids = [f[0] for f in filas]
        self["values"] = [f[1] for f in filas]

    def id(self):
        i = self.current()
        return self.ids[i] if i >= 0 else None

    def poner(self, id_valor):
        if id_valor in self.ids:
            self.current(self.ids.index(id_valor))
        else:
            self.set("")


class Tabla(ttk.Frame):
    """Treeview con barras de desplazamiento que se llena con (columnas, filas)."""

    def __init__(self, padre, alto=12):
        super().__init__(padre)
        self.arbol = ttk.Treeview(self, show="headings", height=alto, selectmode="browse")
        barra_y = ttk.Scrollbar(self, orient="vertical", command=self.arbol.yview)
        barra_x = ttk.Scrollbar(self, orient="horizontal", command=self.arbol.xview)
        self.arbol.configure(yscrollcommand=barra_y.set, xscrollcommand=barra_x.set)
        self.arbol.grid(row=0, column=0, sticky="nsew")
        barra_y.grid(row=0, column=1, sticky="ns")
        barra_x.grid(row=1, column=0, sticky="ew")
        self.rowconfigure(0, weight=1)
        self.columnconfigure(0, weight=1)
        self.columnas, self.filas = [], []

    def llenar(self, columnas, filas, ocultas=()):
        self.columnas, self.filas = list(columnas), list(filas)
        self.arbol.delete(*self.arbol.get_children())
        visibles = [c for c in columnas if c not in ocultas]
        self.arbol["columns"] = visibles
        for c in visibles:
            ancho = max(70, min(260, 9 * max([len(c)] + [len(formato(f[columnas.index(c)])) for f in filas[:50]])))
            self.arbol.heading(c, text=c.replace("_", " ").capitalize())
            self.arbol.column(c, width=ancho, anchor="w", stretch=False)
        for i, f in enumerate(filas):
            self.arbol.insert("", "end", iid=str(i), values=[formato(f[columnas.index(c)]) for c in visibles])

    def seleccion(self):
        """Devuelve la fila seleccionada como diccionario, o None."""
        sel = self.arbol.selection()
        if not sel:
            return None
        return dict(zip(self.columnas, self.filas[int(sel[0])]))


def formulario(padre, campos, columnas=2):
    """Crea etiquetas y campos de texto en una cuadrícula y devuelve un diccionario de entradas."""
    entradas = {}
    for i, (clave, etiqueta, widget) in enumerate(campos):
        fila, col = divmod(i, columnas)
        ttk.Label(padre, text=etiqueta).grid(row=fila, column=col * 2, sticky="w", padx=(8, 4), pady=3)
        w = widget if widget is not None else ttk.Entry(padre, width=32)
        w.grid(row=fila, column=col * 2 + 1, sticky="w", padx=(0, 12), pady=3)
        entradas[clave] = w
    return entradas


def limpiar(entradas):
    for w in entradas.values():
        if isinstance(w, Combo):
            w.set("")
        elif isinstance(w, ttk.Entry):
            w.delete(0, "end")


def poner_texto(entry, valor):
    entry.delete(0, "end")
    entry.insert(0, "" if valor is None else formato(valor) if not isinstance(valor, dt.date) else valor.isoformat())


# =====================================================================
# Pestaña genérica de clientes y destinatarios (CRUD)
# =====================================================================
class PestanaPersona(ttk.Frame):
    def __init__(self, padre, entidad):
        super().__init__(padre, padding=10)
        self.entidad = entidad                     # "CLIENTE" o "DESTINATARIO"
        self.id_campo = "id_" + entidad.lower()
        self.id_actual = None
        titulo = "Clientes" if entidad == "CLIENTE" else "Destinatarios"

        marco = ttk.LabelFrame(self, text=f"Datos del {entidad.lower()}", padding=8)
        marco.pack(fill="x")
        self.e = formulario(marco, [
            ("tipo", "Tipo de identificación", Combo(marco, "TIPO_IDENTIFICACION", width=29)),
            ("identificacion", "Identificación", None),
            ("nombres", "Nombres o razón social", None),
            ("apellidos", "Apellidos (vacío si es empresa)", None),
            ("telefono", "Teléfono", None),
            ("correo", "Correo electrónico", None),
        ])
        botones = ttk.Frame(self)
        botones.pack(fill="x", pady=6)
        ttk.Button(botones, text="Nuevo", command=self.nuevo).pack(side="left", padx=4)
        ttk.Button(botones, text="Guardar", style="Primario.TButton", command=self.guardar).pack(side="left", padx=4)
        ttk.Button(botones, text="Eliminar", command=self.eliminar).pack(side="left", padx=4)
        ttk.Label(botones, text="Buscar:").pack(side="left", padx=(30, 4))
        self.buscar = ttk.Entry(botones, width=30)
        self.buscar.pack(side="left")
        self.buscar.bind("<Return>", lambda e: self.listar())
        ttk.Button(botones, text="Buscar", command=self.listar).pack(side="left", padx=4)
        self.estado = ttk.Label(botones, text="", foreground="#4a5a6e")
        self.estado.pack(side="right")

        self.tabla = Tabla(self, alto=16)
        self.tabla.pack(fill="both", expand=True)
        self.tabla.arbol.bind("<<TreeviewSelect>>", self.seleccionar)
        self.titulo = titulo
        self.listar()

    def listar(self):
        r = llamar(f"SP_{self.entidad}_LISTAR", buscar=texto(self.buscar))
        if r:
            self.tabla.llenar(*r, ocultas=(self.id_campo, "id_tipo_identificacion"))
            self.estado.config(text=f"{len(r[1])} registros")

    def nuevo(self):
        self.id_actual = None
        limpiar(self.e)
        self.tabla.arbol.selection_remove(self.tabla.arbol.selection())

    def seleccionar(self, _evento=None):
        f = self.tabla.seleccion()
        if not f:
            return
        self.id_actual = f[self.id_campo]
        self.e["tipo"].poner(f["id_tipo_identificacion"])
        for clave, col in (("identificacion", "identificacion"), ("nombres", "nombres_razon_social"),
                           ("apellidos", "apellidos"), ("telefono", "telefono"), ("correo", "correo")):
            poner_texto(self.e[clave], f[col])

    def guardar(self):
        if self.e["tipo"].id() is None:
            messagebox.showwarning("Datos incompletos", "Seleccione el tipo de identificación.")
            return
        r = llamar(f"SP_{self.entidad}_GUARDAR", **{
            self.id_campo: self.id_actual,
            "id_tipo_identificacion": self.e["tipo"].id(),
            "identificacion": texto(self.e["identificacion"]),
            "nombres_razon_social": texto(self.e["nombres"]),
            "apellidos": texto(self.e["apellidos"]),
            "telefono": texto(self.e["telefono"]),
            "correo": texto(self.e["correo"]),
        })
        if mostrar_mensaje(r):
            self.nuevo()
            self.listar()

    def eliminar(self):
        if self.id_actual is None:
            messagebox.showwarning("Eliminar", f"Seleccione un registro de la lista.")
            return
        if not messagebox.askyesno("Confirmar", "¿Desea eliminar el registro seleccionado?"):
            return
        r = llamar(f"SP_{self.entidad}_ELIMINAR", **{self.id_campo: self.id_actual})
        if mostrar_mensaje(r):
            self.nuevo()
            self.listar()


# =====================================================================
# Pestaña de empleados (CRUD)
# =====================================================================
class PestanaEmpleados(ttk.Frame):
    def __init__(self, padre):
        super().__init__(padre, padding=10)
        self.id_actual = None
        marco = ttk.LabelFrame(self, text="Datos del empleado", padding=8)
        marco.pack(fill="x")
        self.e = formulario(marco, [
            ("cargo", "Cargo", Combo(marco, "CARGO", width=29)),
            ("sucursal", "Sucursal", Combo(marco, "SUCURSAL", width=29)),
            ("cedula", "Cédula", None),
            ("nombres", "Nombres", None),
            ("apellidos", "Apellidos", None),
            ("telefono", "Teléfono", None),
            ("fecha", "Fecha de ingreso (AAAA-MM-DD)", None),
        ])
        botones = ttk.Frame(self)
        botones.pack(fill="x", pady=6)
        ttk.Button(botones, text="Nuevo", command=self.nuevo).pack(side="left", padx=4)
        ttk.Button(botones, text="Guardar", style="Primario.TButton", command=self.guardar).pack(side="left", padx=4)
        ttk.Button(botones, text="Eliminar", command=self.eliminar).pack(side="left", padx=4)
        ttk.Label(botones, text="Buscar:").pack(side="left", padx=(30, 4))
        self.buscar = ttk.Entry(botones, width=30)
        self.buscar.pack(side="left")
        self.buscar.bind("<Return>", lambda e: self.listar())
        ttk.Button(botones, text="Buscar", command=self.listar).pack(side="left", padx=4)
        self.tabla = Tabla(self, alto=15)
        self.tabla.pack(fill="both", expand=True)
        self.tabla.arbol.bind("<<TreeviewSelect>>", self.seleccionar)
        self.listar()

    def listar(self):
        r = llamar("SP_EMPLEADO_LISTAR", buscar=texto(self.buscar))
        if r:
            self.tabla.llenar(*r, ocultas=("id_empleado", "id_cargo", "id_sucursal"))

    def nuevo(self):
        self.id_actual = None
        limpiar(self.e)
        poner_texto(self.e["fecha"], dt.date.today())

    def seleccionar(self, _evento=None):
        f = self.tabla.seleccion()
        if not f:
            return
        self.id_actual = f["id_empleado"]
        self.e["cargo"].poner(f["id_cargo"])
        self.e["sucursal"].poner(f["id_sucursal"])
        for clave in ("cedula", "nombres", "apellidos", "telefono"):
            poner_texto(self.e[clave], f[clave])
        poner_texto(self.e["fecha"], f["fecha_ingreso"])

    def guardar(self):
        try:
            if self.e["cargo"].id() is None or self.e["sucursal"].id() is None:
                raise ValueError("Seleccione el cargo y la sucursal.")
            fecha_ingreso = fecha(self.e["fecha"], "la fecha de ingreso")
        except ValueError as error:
            messagebox.showwarning("Datos incompletos", str(error))
            return
        r = llamar("SP_EMPLEADO_GUARDAR", id_empleado=self.id_actual, id_cargo=self.e["cargo"].id(),
                   id_sucursal=self.e["sucursal"].id(), cedula=texto(self.e["cedula"]),
                   nombres=texto(self.e["nombres"]), apellidos=texto(self.e["apellidos"]),
                   telefono=texto(self.e["telefono"]), fecha_ingreso=fecha_ingreso)
        if mostrar_mensaje(r):
            self.nuevo()
            self.listar()

    def eliminar(self):
        if self.id_actual is None:
            messagebox.showwarning("Eliminar", "Seleccione un empleado de la lista.")
            return
        if messagebox.askyesno("Confirmar", "¿Desea eliminar el empleado seleccionado?"):
            if mostrar_mensaje(llamar("SP_EMPLEADO_ELIMINAR", id_empleado=self.id_actual)):
                self.nuevo()
                self.listar()


# =====================================================================
# Pestaña de tarifas
# =====================================================================
class PestanaTarifas(ttk.Frame):
    def __init__(self, padre):
        super().__init__(padre, padding=10)
        marco = ttk.LabelFrame(self, text="Nueva tarifa (cierra automáticamente la vigencia de la anterior)", padding=8)
        marco.pack(fill="x")
        self.e = formulario(marco, [
            ("origen", "Origen", Combo(marco, "CIUDAD", width=20)),
            ("destino", "Destino", Combo(marco, "CIUDAD", width=20)),
            ("servicio", "Modalidad", Combo(marco, "TIPO_SERVICIO", width=18)),
            ("precio", "Precio base ($)", ttk.Entry(marco, width=12)),
            ("peso_min", "Peso mín. (kg)", ttk.Entry(marco, width=12)),
            ("peso_max", "Peso máx. (kg)", ttk.Entry(marco, width=12)),
            ("desde", "Vigente desde", ttk.Entry(marco, width=12)),
        ], columnas=4)
        poner_texto(self.e["desde"], dt.date.today())

        botones = ttk.Frame(self)
        botones.pack(fill="x", pady=6)
        ttk.Button(botones, text="Registrar tarifa", style="Primario.TButton", command=self.registrar).pack(side="left", padx=4)
        ttk.Button(botones, text="Cerrar vigencia hoy", command=self.cerrar).pack(side="left", padx=4)
        ttk.Button(botones, text="Eliminar", command=self.eliminar).pack(side="left", padx=4)
        ttk.Label(botones, text="Filtrar origen:").pack(side="left", padx=(30, 4))
        self.filtro = Combo(botones, "CIUDAD", width=22)
        self.filtro.pack(side="left")
        self.vigentes = tk.BooleanVar(value=True)
        ttk.Checkbutton(botones, text="Solo vigentes", variable=self.vigentes, command=self.listar).pack(side="left", padx=8)
        ttk.Button(botones, text="Mostrar", command=self.listar).pack(side="left", padx=4)
        self.tabla = Tabla(self, alto=16)
        self.tabla.pack(fill="both", expand=True)
        self.listar()

    def listar(self):
        r = llamar("SP_TARIFA_LISTAR", id_ciudad_origen=self.filtro.id(), solo_vigentes=1 if self.vigentes.get() else 0)
        if r:
            self.tabla.llenar(*r, ocultas=("id_tarifa",))

    def registrar(self):
        try:
            if None in (self.e["origen"].id(), self.e["destino"].id(), self.e["servicio"].id()):
                raise ValueError("Seleccione el origen, el destino y la modalidad.")
            datos = dict(id_ciudad_origen=self.e["origen"].id(), id_ciudad_destino=self.e["destino"].id(),
                         id_tipo_servicio=self.e["servicio"].id(),
                         peso_min_kg=decimal(self.e["peso_min"], "el peso mínimo"),
                         peso_max_kg=decimal(self.e["peso_max"], "el peso máximo"),
                         precio_base=decimal(self.e["precio"], "el precio base"),
                         vigente_desde=fecha(self.e["desde"], "la fecha de vigencia"))
        except ValueError as error:
            messagebox.showwarning("Datos incompletos", str(error))
            return
        if mostrar_mensaje(llamar("SP_TARIFA_GUARDAR", **datos)):
            self.listar()

    def _seleccionada(self):
        f = self.tabla.seleccion()
        if not f:
            messagebox.showwarning("Tarifas", "Seleccione una tarifa de la lista.")
        return f

    def cerrar(self):
        f = self._seleccionada()
        if f and messagebox.askyesno("Confirmar", "¿Cerrar la vigencia de la tarifa seleccionada con la fecha de hoy?"):
            if mostrar_mensaje(llamar("SP_TARIFA_CERRAR_VIGENCIA", id_tarifa=f["id_tarifa"],
                                      vigente_hasta=dt.date.today().isoformat())):
                self.listar()

    def eliminar(self):
        f = self._seleccionada()
        if f and messagebox.askyesno("Confirmar", "¿Eliminar la tarifa seleccionada?"):
            if mostrar_mensaje(llamar("SP_TARIFA_ELIMINAR", id_tarifa=f["id_tarifa"])):
                self.listar()


# =====================================================================
# Registro de un envío nuevo (ventana)
# =====================================================================
class VentanaNuevoEnvio(tk.Toplevel):
    def __init__(self, padre, al_guardar):
        super().__init__(padre)
        self.title("Registrar envío")
        self.configure(bg=COLOR_FONDO)
        self.al_guardar = al_guardar
        self.paquetes = []
        self.transient(padre)
        self.grab_set()
        self.geometry("+0+0")

        partes = ttk.LabelFrame(self, text="Cliente y destinatario", padding=5)
        partes.grid(row=0, column=0, columnspan=2, sticky="ew", padx=10, pady=(10, 4))
        self.cliente = Combo(partes, "CLIENTE", width=48)
        self.destinatario = Combo(partes, "DESTINATARIO", width=48)
        ttk.Label(partes, text="Cliente").grid(row=0, column=0, sticky="w", padx=4)
        self.cliente.grid(row=0, column=1, padx=4, pady=2)
        ttk.Label(partes, text="Destinatario").grid(row=0, column=2, sticky="w", padx=(16, 4))
        self.destinatario.grid(row=0, column=3, padx=4, pady=2)

        self.origen = self._direccion("Dirección de origen", 1, 0)
        self.destino = self._direccion("Dirección de destino", 1, 1)

        servicio = ttk.LabelFrame(self, text="Servicio", padding=5)
        servicio.grid(row=2, column=0, columnspan=2, sticky="ew", padx=10, pady=2)
        ttk.Label(servicio, text="Modalidad").grid(row=0, column=0, sticky="w", padx=4)
        self.modalidad = Combo(servicio, "TIPO_SERVICIO", width=22)
        self.modalidad.grid(row=0, column=1, padx=4)
        ttk.Label(servicio, text="Servicios adicionales:").grid(row=0, column=2, sticky="w", padx=(16, 4))
        resultado = llamar("SP_CATALOGO_LISTAR", catalogo="SERVICIO_ADICIONAL")
        self.adicionales = []
        for i, (id_servicio, nombre) in enumerate(resultado[1] if resultado else []):
            var = tk.BooleanVar()
            ttk.Checkbutton(servicio, text=nombre, variable=var).grid(row=0, column=3 + i, padx=4)
            self.adicionales.append((id_servicio, var))

        marco_p = ttk.LabelFrame(self, text="Paquetes o documentos", padding=5)
        marco_p.grid(row=3, column=0, columnspan=2, sticky="ew", padx=10, pady=2)
        self.p = formulario(marco_p, [
            ("tipo", "Tipo", Combo(marco_p, "TIPO_ELEMENTO", width=18)),
            ("descripcion", "Contenido", ttk.Entry(marco_p, width=20)),
            ("peso", "Peso (kg)", ttk.Entry(marco_p, width=8)),
            ("valor", "Valor declarado ($)", ttk.Entry(marco_p, width=8)),
            ("largo", "Largo (cm)", ttk.Entry(marco_p, width=8)),
            ("ancho", "Ancho (cm)", ttk.Entry(marco_p, width=8)),
            ("alto", "Alto (cm)", ttk.Entry(marco_p, width=8)),
        ], columnas=4)
        self.fragil = tk.BooleanVar()
        ttk.Checkbutton(marco_p, text="Frágil", variable=self.fragil).grid(row=1, column=6, sticky="w", padx=8)
        acciones = ttk.Frame(marco_p)
        acciones.grid(row=2, column=0, columnspan=8, sticky="w", pady=2)
        ttk.Button(acciones, text="Agregar paquete", command=self.agregar_paquete).pack(side="left", padx=4)
        ttk.Button(acciones, text="Quitar seleccionado", command=self.quitar_paquete).pack(side="left", padx=4)
        self.tabla_p = Tabla(marco_p, alto=2)
        self.tabla_p.grid(row=3, column=0, columnspan=8, sticky="ew")

        registro = ttk.LabelFrame(self, text="Registro", padding=5)
        registro.grid(row=4, column=0, columnspan=2, sticky="ew", padx=10, pady=2)
        self.r = formulario(registro, [
            ("empleado", "Registrado por", Combo(registro, "EMPLEADO", width=36)),
            ("sucursal", "Sucursal", Combo(registro, "SUCURSAL", width=30)),
            ("observaciones", "Observaciones", ttk.Entry(registro, width=39)),
        ])
        # el botón va dentro del marco para que siempre se vea, incluso en pantallas pequeñas
        ttk.Button(registro, text="Registrar envío", style="Primario.TButton",
                   command=self.registrar).grid(row=1, column=3, sticky="e", padx=(0, 12), pady=3)
        self.bind("<Control-Return>", lambda e: self.registrar())

    def _direccion(self, titulo, fila, columna):
        marco = ttk.LabelFrame(self, text=titulo, padding=5)
        marco.grid(row=fila, column=columna, sticky="nsew", padx=10 if columna == 0 else (0, 10), pady=2)
        return formulario(marco, [
            ("ciudad", "Ciudad", Combo(marco, "CIUDAD", width=27)),
            ("principal", "Calle principal", ttk.Entry(marco, width=30)),
            ("secundaria", "Calle secundaria", ttk.Entry(marco, width=30)),
            ("numeracion", "Numeración", ttk.Entry(marco, width=30)),
        ], columnas=1)

    def agregar_paquete(self):
        try:
            if self.p["tipo"].id() is None:
                raise ValueError("Seleccione el tipo de elemento.")
            if not texto(self.p["descripcion"]):
                raise ValueError("Describa el contenido.")
            peso = decimal(self.p["peso"], "el peso")
            if peso <= 0:
                raise ValueError("El peso debe ser mayor que cero.")
            paquete = {
                "id_tipo_elemento": self.p["tipo"].id(), "tipo": self.p["tipo"].get(),
                "descripcion": texto(self.p["descripcion"]), "peso_kg": float(peso),
                "largo_cm": float(v) if (v := decimal(self.p["largo"], "el largo", False)) else None,
                "ancho_cm": float(v) if (v := decimal(self.p["ancho"], "el ancho", False)) else None,
                "alto_cm": float(v) if (v := decimal(self.p["alto"], "el alto", False)) else None,
                "es_fragil": 1 if self.fragil.get() else 0,
                "valor_declarado": float(decimal(self.p["valor"], "el valor declarado", False) or 0),
            }
        except ValueError as error:
            messagebox.showwarning("Paquete", str(error), parent=self)
            return
        self.paquetes.append(paquete)
        self._mostrar_paquetes()
        limpiar(self.p)
        self.fragil.set(False)

    def quitar_paquete(self):
        sel = self.tabla_p.arbol.selection()
        if sel:
            del self.paquetes[int(sel[0])]
            self._mostrar_paquetes()

    def _mostrar_paquetes(self):
        cols = ["tipo", "descripcion", "peso_kg", "largo_cm", "ancho_cm", "alto_cm", "fragil", "valor_declarado"]
        filas = [(p["tipo"], p["descripcion"], p["peso_kg"], p["largo_cm"], p["ancho_cm"], p["alto_cm"],
                  "Sí" if p["es_fragil"] else "No", p["valor_declarado"]) for p in self.paquetes]
        self.tabla_p.llenar(cols, filas)

    def registrar(self):
        faltan = []
        if self.cliente.id() is None: faltan.append("cliente")
        if self.destinatario.id() is None: faltan.append("destinatario")
        if self.origen["ciudad"].id() is None or not texto(self.origen["principal"]): faltan.append("dirección de origen")
        if self.destino["ciudad"].id() is None or not texto(self.destino["principal"]): faltan.append("dirección de destino")
        if self.modalidad.id() is None: faltan.append("modalidad")
        if not self.paquetes: faltan.append("al menos un paquete")
        if self.r["empleado"].id() is None or self.r["sucursal"].id() is None: faltan.append("empleado y sucursal")
        if faltan:
            messagebox.showwarning("Datos incompletos", "Complete: " + ", ".join(faltan) + ".", parent=self)
            return
        paquetes = [{k: v for k, v in p.items() if k != "tipo"} for p in self.paquetes]
        servicios = [i for i, var in self.adicionales if var.get()]
        r = llamar("SP_ENVIO_REGISTRAR",
                   id_cliente=self.cliente.id(), id_destinatario=self.destinatario.id(),
                   id_ciudad_origen=self.origen["ciudad"].id(), origen_principal=texto(self.origen["principal"]),
                   origen_secundaria=texto(self.origen["secundaria"]), origen_numeracion=texto(self.origen["numeracion"]),
                   id_ciudad_destino=self.destino["ciudad"].id(), destino_principal=texto(self.destino["principal"]),
                   destino_secundaria=texto(self.destino["secundaria"]), destino_numeracion=texto(self.destino["numeracion"]),
                   id_tipo_servicio=self.modalidad.id(), paquetes=json.dumps(paquetes),
                   servicios=json.dumps(servicios) if servicios else None,
                   id_empleado=self.r["empleado"].id(), id_sucursal=self.r["sucursal"].id(),
                   observaciones=texto(self.r["observaciones"]))
        if r and r[1]:
            fila = dict(zip(*[r[0], r[1][0]]))
            messagebox.showinfo("Envío registrado",
                                f"{fila['mensaje']}\nValor total del servicio: ${formato(fila['valor_total'])}", parent=self)
            self.al_guardar()
            self.destroy()


# =====================================================================
# Pestaña de envíos
# =====================================================================
class PestanaEnvios(ttk.Frame):
    def __init__(self, padre, app):
        super().__init__(padre, padding=10)
        self.app = app
        barra = ttk.Frame(self)
        barra.pack(fill="x")
        ttk.Button(barra, text="Nuevo envío", style="Primario.TButton",
                   command=lambda: VentanaNuevoEnvio(self, self.listar)).pack(side="left", padx=4)
        ttk.Button(barra, text="Editar seleccionado", command=self.editar).pack(side="left", padx=4)
        ttk.Button(barra, text="Cancelar envío", command=self.cancelar).pack(side="left", padx=4)
        ttk.Button(barra, text="Ver seguimiento", command=self.ver_seguimiento).pack(side="left", padx=4)
        ttk.Label(barra, text="Buscar (guía, cliente o destinatario):").pack(side="left", padx=(24, 4))
        self.buscar = ttk.Entry(barra, width=24)
        self.buscar.pack(side="left")
        self.buscar.bind("<Return>", lambda e: self.listar())
        self.estado = Combo(barra, "ESTADO_ENVIO", width=20)
        self.estado.pack(side="left", padx=4)
        ttk.Button(barra, text="Buscar", command=self.listar).pack(side="left", padx=4)
        ttk.Button(barra, text="Limpiar", command=self.limpiar_filtros).pack(side="left")

        self.tabla = Tabla(self, alto=14)
        self.tabla.pack(fill="both", expand=True, pady=6)
        self.tabla.arbol.bind("<<TreeviewSelect>>", self.mostrar_paquetes)
        ttk.Label(self, text="Paquetes del envío seleccionado", font=("Segoe UI", 10, "bold")).pack(anchor="w")
        self.tabla_p = Tabla(self, alto=4)
        self.tabla_p.pack(fill="x")
        self.listar()

    def limpiar_filtros(self):
        self.buscar.delete(0, "end")
        self.estado.set("")
        self.listar()

    def listar(self):
        r = llamar("SP_ENVIO_LISTAR", buscar=texto(self.buscar), estado=self.estado.get() or None)
        if r:
            self.tabla.llenar(*r, ocultas=("id_envio",))

    def mostrar_paquetes(self, _evento=None):
        f = self.tabla.seleccion()
        if f:
            r = llamar("SP_ENVIO_DETALLE", id_envio=f["id_envio"])
            if r:
                self.tabla_p.llenar(*r, ocultas=("id_paquete",))

    def _seleccionado(self):
        f = self.tabla.seleccion()
        if not f:
            messagebox.showwarning("Envíos", "Seleccione un envío de la lista.")
        return f

    def editar(self):
        f = self._seleccionado()
        if not f:
            return
        v = tk.Toplevel(self)
        v.title(f"Editar envío {f['numero_guia']}")
        v.transient(self)
        v.grab_set()
        marco = ttk.Frame(v, padding=12)
        marco.pack()
        e = formulario(marco, [
            ("destinatario", "Destinatario", Combo(marco, "DESTINATARIO", width=45)),
            ("fecha", "Fecha estimada (AAAA-MM-DD)", ttk.Entry(marco, width=48)),
            ("obs", "Observaciones", ttk.Entry(marco, width=48)),
        ], columnas=1)
        actual = [i for i, n in zip(e["destinatario"].ids, e["destinatario"]["values"]) if n.startswith(f["destinatario"])]
        if actual:
            e["destinatario"].poner(actual[0])
        poner_texto(e["fecha"], f["fecha_estimada_entrega"])
        poner_texto(e["obs"], f["observaciones"])

        def guardar():
            try:
                nueva_fecha = fecha(e["fecha"], "la fecha estimada")
            except ValueError as error:
                messagebox.showwarning("Datos", str(error), parent=v)
                return
            r = llamar("SP_ENVIO_ACTUALIZAR", id_envio=f["id_envio"], id_destinatario=e["destinatario"].id(),
                       fecha_estimada_entrega=nueva_fecha, observaciones=texto(e["obs"]))
            if mostrar_mensaje(r):
                v.destroy()
                self.listar()

        ttk.Button(marco, text="Guardar cambios", style="Primario.TButton", command=guardar).grid(
            row=3, column=1, sticky="e", pady=8)

    def cancelar(self):
        f = self._seleccionado()
        if not f:
            return
        empleado = self.app.pedir_empleado("Cancelar envío", f"¿Quién registra la cancelación de la guía {f['numero_guia']}?")
        if empleado is None:
            return
        cancelado = next((i for i, n in zip(self.estado.ids, self.estado["values"]) if n == "CANCELADO"), None)
        r = llamar("SP_ENVIO_CAMBIAR_ESTADO", id_envio=f["id_envio"], id_estado=cancelado, id_empleado=empleado,
                   observacion="Cancelado a pedido del cliente")
        if mostrar_mensaje(r):
            self.listar()

    def ver_seguimiento(self):
        f = self._seleccionado()
        if f:
            self.app.abrir_seguimiento(f["numero_guia"])


# =====================================================================
# Pestaña de seguimiento (estados y novedades)
# =====================================================================
class PestanaSeguimiento(ttk.Frame):
    def __init__(self, padre):
        super().__init__(padre, padding=10)
        self.envio = None
        barra = ttk.Frame(self)
        barra.pack(fill="x")
        ttk.Label(barra, text="Número de guía:").pack(side="left")
        self.guia = ttk.Entry(barra, width=24)
        self.guia.pack(side="left", padx=4)
        self.guia.bind("<Return>", lambda e: self.buscar())
        ttk.Button(barra, text="Buscar", style="Primario.TButton", command=self.buscar).pack(side="left")
        self.resumen = ttk.Label(barra, text="", font=("Segoe UI", 10, "bold"), foreground=COLOR_PRIMARIO)
        self.resumen.pack(side="left", padx=16)

        self.tabla = Tabla(self, alto=7)
        self.tabla.pack(fill="both", expand=True, pady=6)

        abajo = ttk.Frame(self)
        abajo.pack(fill="x")
        estado = ttk.LabelFrame(abajo, text="Registrar cambio de estado", padding=8)
        estado.pack(side="left", fill="both", expand=True, padx=(0, 6))
        self.e = formulario(estado, [
            ("estado", "Nuevo estado", Combo(estado, "ESTADO_ENVIO", width=30)),
            ("empleado", "Responsable", Combo(estado, "EMPLEADO", width=30)),
            ("sucursal", "Sucursal (opcional)", Combo(estado, "SUCURSAL", width=30)),
            ("obs", "Observación", ttk.Entry(estado, width=33)),
            ("receptor", "Recibe (si es ENTREGADO)", ttk.Entry(estado, width=33)),
            ("ident", "Identificación de quien recibe", ttk.Entry(estado, width=33)),
        ], columnas=1)
        ttk.Button(estado, text="Registrar estado", style="Primario.TButton", command=self.registrar_estado).grid(
            row=6, column=1, sticky="e", pady=4)

        nov = ttk.LabelFrame(abajo, text="Novedades del envío", padding=8)
        nov.pack(side="left", fill="both", expand=True)
        self.n = formulario(nov, [
            ("tipo", "Tipo de novedad", Combo(nov, "TIPO_NOVEDAD", width=28)),
            ("empleado", "Registrada por", Combo(nov, "EMPLEADO", width=28)),
            ("desc", "Descripción", ttk.Entry(nov, width=31)),
        ], columnas=1)
        ttk.Button(nov, text="Registrar novedad", command=self.registrar_novedad).grid(row=3, column=1, sticky="w", pady=4)
        self.tabla_n = Tabla(nov, alto=3)
        self.tabla_n.grid(row=4, column=0, columnspan=2, sticky="ew", pady=4)
        fila = ttk.Frame(nov)
        fila.grid(row=5, column=0, columnspan=2, sticky="ew")
        ttk.Label(fila, text="Acción tomada:").pack(side="left")
        self.accion = ttk.Entry(fila, width=28)
        self.accion.pack(side="left", padx=4)
        ttk.Button(fila, text="Resolver seleccionada", command=self.resolver).pack(side="left")

    def buscar(self, guia=None):
        if guia:
            poner_texto(self.guia, guia)
        numero = texto(self.guia)
        if not numero:
            messagebox.showwarning("Seguimiento", "Ingrese un número de guía.")
            return
        r = llamar("SP_ENVIO_LISTAR", buscar=numero)
        if r is None:
            return
        filas = [dict(zip(r[0], f)) for f in r[1] if f[r[0].index("numero_guia")] == numero.upper()]
        if not filas:
            messagebox.showwarning("Seguimiento", "No existe un envío con esa guía.")
            return
        self.envio = filas[0]
        self.resumen.config(text=f"{self.envio['cliente']}  →  {self.envio['destinatario']}   |   "
                                 f"{self.envio['ciudad_origen']} - {self.envio['ciudad_destino']}   |   "
                                 f"Estado actual: {self.envio['estado_actual']}")
        t = llamar("SP_CONSULTA_TRAZABILIDAD", numero_guia=numero)
        if t:
            self.tabla.llenar(*t)
        self.listar_novedades()

    def listar_novedades(self):
        if self.envio:
            r = llamar("SP_NOVEDAD_LISTAR", id_envio=self.envio["id_envio"])
            if r:
                self.tabla_n.llenar(*r, ocultas=("id_novedad",))

    def _sin_envio(self):
        if not self.envio:
            messagebox.showwarning("Seguimiento", "Primero busque un envío por su número de guía.")
            return True
        return False

    def registrar_estado(self):
        if self._sin_envio():
            return
        if self.e["estado"].id() is None or self.e["empleado"].id() is None:
            messagebox.showwarning("Datos incompletos", "Seleccione el nuevo estado y el responsable.")
            return
        r = llamar("SP_ENVIO_CAMBIAR_ESTADO", id_envio=self.envio["id_envio"], id_estado=self.e["estado"].id(),
                   id_empleado=self.e["empleado"].id(), id_sucursal=self.e["sucursal"].id(),
                   observacion=texto(self.e["obs"]), nombre_receptor=texto(self.e["receptor"]),
                   identificacion_receptor=texto(self.e["ident"]))
        if mostrar_mensaje(r):
            limpiar(self.e)
            self.buscar()

    def registrar_novedad(self):
        if self._sin_envio():
            return
        if self.n["tipo"].id() is None or self.n["empleado"].id() is None:
            messagebox.showwarning("Datos incompletos", "Seleccione el tipo de novedad y quién la registra.")
            return
        r = llamar("SP_NOVEDAD_REGISTRAR", id_envio=self.envio["id_envio"], id_tipo_novedad=self.n["tipo"].id(),
                   id_empleado=self.n["empleado"].id(), descripcion=texto(self.n["desc"]))
        if mostrar_mensaje(r):
            limpiar(self.n)
            self.buscar()

    def resolver(self):
        f = self.tabla_n.seleccion()
        if not f:
            messagebox.showwarning("Novedades", "Seleccione una novedad de la lista.")
            return
        r = llamar("SP_NOVEDAD_RESOLVER", id_novedad=f["id_novedad"], accion_tomada=texto(self.accion))
        if mostrar_mensaje(r):
            self.accion.delete(0, "end")
            self.buscar()


# =====================================================================
# Pestaña de pagos
# =====================================================================
class PestanaPagos(ttk.Frame):
    def __init__(self, padre):
        super().__init__(padre, padding=10)
        self.envio = None
        barra = ttk.Frame(self)
        barra.pack(fill="x")
        ttk.Label(barra, text="Número de guía:").pack(side="left")
        self.guia = ttk.Entry(barra, width=24)
        self.guia.pack(side="left", padx=4)
        self.guia.bind("<Return>", lambda e: self.buscar())
        ttk.Button(barra, text="Buscar", style="Primario.TButton", command=self.buscar).pack(side="left")

        self.valores = ttk.Label(self, text="Busque un envío para ver su valor, lo pagado y el saldo.",
                                 font=("Segoe UI", 11, "bold"), foreground=COLOR_PRIMARIO)
        self.valores.pack(anchor="w", pady=10)
        self.tabla = Tabla(self, alto=8)
        self.tabla.pack(fill="both", expand=True)

        marco = ttk.LabelFrame(self, text="Registrar pago", padding=8)
        marco.pack(fill="x", pady=8)
        self.e = formulario(marco, [
            ("metodo", "Método de pago", Combo(marco, "METODO_PAGO", width=29)),
            ("monto", "Monto ($)", None),
            ("ref", "Referencia (opcional)", None),
        ], columnas=3)
        ttk.Button(marco, text="Registrar pago", style="Primario.TButton", command=self.registrar).grid(
            row=1, column=5, sticky="e", pady=6)

    def buscar(self):
        numero = texto(self.guia)
        if not numero:
            messagebox.showwarning("Pagos", "Ingrese un número de guía.")
            return
        r = llamar("SP_ENVIO_LISTAR", buscar=numero)
        if r is None:
            return
        filas = [dict(zip(r[0], f)) for f in r[1] if f[r[0].index("numero_guia")] == numero.upper()]
        if not filas:
            messagebox.showwarning("Pagos", "No existe un envío con esa guía.")
            return
        self.envio = filas[0]
        self.valores.config(text=f"Guía {self.envio['numero_guia']}  |  Valor total: ${formato(self.envio['valor_total'])}"
                                 f"   Pagado: ${formato(self.envio['valor_pagado'])}"
                                 f"   Saldo: ${formato(self.envio['saldo'])}   |   Estado: {self.envio['estado_actual']}")
        p = llamar("SP_PAGO_LISTAR", id_envio=self.envio["id_envio"])
        if p:
            self.tabla.llenar(*p, ocultas=("id_pago",))

    def registrar(self):
        if not self.envio:
            messagebox.showwarning("Pagos", "Primero busque un envío por su número de guía.")
            return
        try:
            if self.e["metodo"].id() is None:
                raise ValueError("Seleccione el método de pago.")
            monto = decimal(self.e["monto"], "el monto")
            if monto <= 0:
                raise ValueError("El monto debe ser mayor que cero.")
        except ValueError as error:
            messagebox.showwarning("Datos incompletos", str(error))
            return
        r = llamar("SP_PAGO_REGISTRAR", id_envio=self.envio["id_envio"], id_metodo_pago=self.e["metodo"].id(),
                   monto=monto, referencia=texto(self.e["ref"]))
        if mostrar_mensaje(r):
            limpiar(self.e)
            self.buscar()


# =====================================================================
# Pestaña de consultas del modelo de negocio
# =====================================================================
CONSULTAS = [
    ("Trazabilidad de un envío por número de guía", "SP_CONSULTA_TRAZABILIDAD", ["guia"],
     "Muestra en orden cronológico todos los estados, traslados y novedades de un envío, con su responsable y lugar."),
    ("Envíos con saldo pendiente de pago", "SP_CONSULTA_SALDOS_PENDIENTES", ["cliente"],
     "Calcula el valor total, lo pagado y el saldo de cada envío no cancelado (opcionalmente de un cliente)."),
    ("Ingresos por modalidad y mes", "SP_CONSULTA_INGRESOS", ["desde", "hasta"],
     "Suma los pagos recibidos por mes y modalidad de servicio, con su porcentaje del total."),
    ("Desempeño de entregas por mensajero", "SP_CONSULTA_DESEMPENO_MENSAJEROS", ["desde", "hasta"],
     "Cuenta entregas, entregas fallidas y entregas a tiempo frente a la fecha estimada de cada mensajero."),
    ("Ocupación de los traslados", "SP_CONSULTA_OCUPACION_TRASLADOS", ["desde", "hasta"],
     "Compara el peso cargado en cada traslado con la capacidad del vehículo."),
    ("Novedades de los envíos", "SP_CONSULTA_NOVEDADES", ["abiertas"],
     "Lista las novedades abiertas (o todas) con las horas que llevan abiertas o que tardaron en resolverse."),
]


class PestanaConsultas(ttk.Frame):
    def __init__(self, padre):
        super().__init__(padre, padding=10)
        fila = ttk.Frame(self)
        fila.pack(fill="x")
        ttk.Label(fila, text="Consulta:").pack(side="left")
        self.consulta = ttk.Combobox(fila, state="readonly", width=48, values=[c[0] for c in CONSULTAS])
        self.consulta.pack(side="left", padx=4)
        self.consulta.bind("<<ComboboxSelected>>", self.cambiar)
        self.descripcion = ttk.Label(self, text="", foreground="#4a5a6e", wraplength=1000)
        self.descripcion.pack(anchor="w", pady=6)

        self.params = ttk.Frame(self)
        self.params.pack(fill="x")
        self.guia = ttk.Entry(self.params, width=24)
        self.cliente = Combo(self.params, "CLIENTE", width=40)
        self.desde = ttk.Entry(self.params, width=12)
        self.hasta = ttk.Entry(self.params, width=12)
        poner_texto(self.desde, dt.date(dt.date.today().year, 1, 1))
        poner_texto(self.hasta, dt.date.today())
        self.abiertas = tk.BooleanVar(value=True)
        self.widgets = {
            "guia": [ttk.Label(self.params, text="Número de guía:"), self.guia],
            "cliente": [ttk.Label(self.params, text="Cliente (vacío = todos):"), self.cliente,
                        ttk.Button(self.params, text="Todos", command=lambda: self.cliente.set(""))],
            "desde": [ttk.Label(self.params, text="Desde (AAAA-MM-DD):"), self.desde],
            "hasta": [ttk.Label(self.params, text="Hasta:"), self.hasta],
            "abiertas": [ttk.Checkbutton(self.params, text="Solo novedades abiertas", variable=self.abiertas)],
        }
        self.boton = ttk.Button(self, text="Ejecutar consulta", style="Primario.TButton", command=self.ejecutar)
        self.boton.pack(anchor="w", pady=6)
        self.resultado = ttk.Label(self, text="")
        self.resultado.pack(anchor="w")
        self.tabla = Tabla(self, alto=16)
        self.tabla.pack(fill="both", expand=True)
        self.consulta.current(0)
        self.cambiar()

    def cambiar(self, _evento=None):
        _, _, params, descripcion = CONSULTAS[self.consulta.current()]
        self.descripcion.config(text=descripcion)
        for lista in self.widgets.values():
            for w in lista:
                w.pack_forget()
        for p in params:
            for w in self.widgets[p]:
                w.pack(side="left", padx=4)

    def ejecutar(self):
        _, procedimiento, params, _ = CONSULTAS[self.consulta.current()]
        valores = {}
        try:
            if "guia" in params:
                if not texto(self.guia):
                    raise ValueError("Ingrese un número de guía.")
                valores["numero_guia"] = texto(self.guia)
            if "cliente" in params:
                valores["id_cliente"] = self.cliente.id()
            if "desde" in params:
                valores["fecha_desde"] = fecha(self.desde, "la fecha inicial")
                valores["fecha_hasta"] = fecha(self.hasta, "la fecha final")
            if "abiertas" in params:
                valores["solo_abiertas"] = 1 if self.abiertas.get() else 0
        except ValueError as error:
            messagebox.showwarning("Parámetros", str(error))
            return
        r = llamar(procedimiento, **valores)
        if r:
            self.tabla.llenar(*r)
            self.resultado.config(text=f"{len(r[1])} filas encontradas")


# =====================================================================
# Ventana principal
# =====================================================================
class Aplicacion(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title("Sistema de Gestión de Envíos - Grupo 3")
        self.geometry("1280x760")
        self.minsize(1100, 660)
        try:
            self.state("zoomed")          # pantalla completa en Windows
        except tk.TclError:
            pass
        self.configure(bg=COLOR_FONDO)
        estilo = ttk.Style(self)
        estilo.theme_use("clam")
        estilo.configure(".", background=COLOR_FONDO, font=("Segoe UI", 10))
        estilo.configure("TLabelframe.Label", font=("Segoe UI", 10, "bold"), foreground=COLOR_PRIMARIO)
        estilo.configure("Treeview", rowheight=24, font=("Segoe UI", 9))
        estilo.configure("Treeview.Heading", font=("Segoe UI", 9, "bold"), background="#dfe6ee")
        estilo.configure("TNotebook.Tab", padding=(14, 6), font=("Segoe UI", 10))
        estilo.configure("Primario.TButton", background=COLOR_PRIMARIO, foreground="white")
        estilo.map("Primario.TButton", background=[("active", "#2c4c6b")])

        cabecera = tk.Frame(self, bg=COLOR_PRIMARIO)
        cabecera.pack(fill="x")
        tk.Label(cabecera, text="Sistema de Gestión de Envíos", bg=COLOR_PRIMARIO, fg="white",
                 font=("Segoe UI", 16, "bold")).pack(side="left", padx=16, pady=10)
        tk.Label(cabecera, text=f"Base de datos: {db.BASE_DATOS}  ·  Servidor: {db.SERVIDOR}",
                 bg=COLOR_PRIMARIO, fg="#c9d6e3", font=("Segoe UI", 9)).pack(side="right", padx=16)

        self.pestanas = ttk.Notebook(self)
        self.pestanas.pack(fill="both", expand=True, padx=8, pady=8)
        self.envios = PestanaEnvios(self.pestanas, self)
        self.seguimiento = PestanaSeguimiento(self.pestanas)
        self.pestanas.add(self.envios, text="Envíos")
        self.pestanas.add(self.seguimiento, text="Seguimiento")
        self.pestanas.add(PestanaPagos(self.pestanas), text="Pagos")
        self.pestanas.add(PestanaPersona(self.pestanas, "CLIENTE"), text="Clientes")
        self.pestanas.add(PestanaPersona(self.pestanas, "DESTINATARIO"), text="Destinatarios")
        self.pestanas.add(PestanaEmpleados(self.pestanas), text="Empleados")
        self.pestanas.add(PestanaTarifas(self.pestanas), text="Tarifas")
        self.pestanas.add(PestanaConsultas(self.pestanas), text="Consultas")
        self.pestanas.bind("<<NotebookTabChanged>>", self.refrescar)

    def refrescar(self, _evento=None):
        """Al volver a una pestaña se recargan las listas para ver los cambios hechos en otras."""
        actual = self.nametowidget(self.pestanas.select())
        for w in actual.winfo_children():
            if isinstance(w, ttk.LabelFrame):
                for hijo in w.winfo_children():
                    if isinstance(hijo, Combo) and hijo.catalogo:
                        seleccionado = hijo.id()
                        hijo.cargar()
                        hijo.poner(seleccionado)
        if hasattr(actual, "listar") and actual is not self.seguimiento:
            actual.listar()

    def abrir_seguimiento(self, guia):
        self.pestanas.select(self.seguimiento)
        self.seguimiento.buscar(guia)

    def pedir_empleado(self, titulo, pregunta):
        v = tk.Toplevel(self)
        v.title(titulo)
        v.transient(self)
        v.grab_set()
        ttk.Label(v, text=pregunta, padding=10).pack()
        combo = Combo(v, "EMPLEADO", width=45)
        combo.pack(padx=10)
        elegido = {"id": None}

        def aceptar():
            if combo.id() is None:
                messagebox.showwarning(titulo, "Seleccione un empleado.", parent=v)
                return
            elegido["id"] = combo.id()
            v.destroy()

        ttk.Button(v, text="Aceptar", style="Primario.TButton", command=aceptar).pack(pady=10)
        self.wait_window(v)
        return elegido["id"]


if __name__ == "__main__":
    try:
        db.conectar()
    except Exception as error:
        raiz = tk.Tk()
        raiz.withdraw()
        detalle = db.mensaje_error(error) if isinstance(error, pyodbc.Error) else str(error)
        messagebox.showerror("Sin conexión",
                             f"No se pudo conectar con SQL Server ({db.SERVIDOR}).\n\n{detalle}\n\n"
                             "Revise que SQL Server esté encendido y que el script BD_ENVIOS_G3.sql se haya ejecutado.")
        raise SystemExit(1)
    Aplicacion().mainloop()
