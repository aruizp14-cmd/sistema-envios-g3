/* =====================================================================
   UNIVERSIDAD ESTATAL DE MILAGRO - FACULTAD DE CIENCIAS E INGENIERÍA
   Base de Datos - Componente práctico 2 - Grupo 3
   Sistema de gestión de envíos (mensajería y paquetería)
   Motor: Microsoft SQL Server
   Estándar de nombres:
     PAR_  tablas paramétricas (catálogos)
     MAE_  tablas maestras
     TRX_  tablas transaccionales
     TR_   disparadores, VW_ vistas, SP_ procedimientos, FN_ funciones
   ===================================================================== */

/* =====================================================================
   1. CREACIÓN DE LA BASE DE DATOS
   ===================================================================== */
USE master;
GO
IF DB_ID('BD_ENVIOS_G3') IS NOT NULL
BEGIN
    ALTER DATABASE BD_ENVIOS_G3 SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE BD_ENVIOS_G3;
END;
GO
CREATE DATABASE BD_ENVIOS_G3;
GO
USE BD_ENVIOS_G3;
GO

/* =====================================================================
   2. TABLAS
   ===================================================================== */

/* ---------- 2.1 Tablas paramétricas ---------- */
CREATE TABLE PAR_PROVINCIA (
    id_provincia INT IDENTITY(1,1) NOT NULL,
    nombre       VARCHAR(60)       NOT NULL,
    CONSTRAINT PK_PAR_PROVINCIA PRIMARY KEY (id_provincia),
    CONSTRAINT UQ_PAR_PROVINCIA_NOMBRE UNIQUE (nombre)
);

CREATE TABLE PAR_CIUDAD (
    id_ciudad    INT IDENTITY(1,1) NOT NULL,
    id_provincia INT               NOT NULL,
    nombre       VARCHAR(60)       NOT NULL,
    CONSTRAINT PK_PAR_CIUDAD PRIMARY KEY (id_ciudad),
    CONSTRAINT UQ_PAR_CIUDAD_NOMBRE UNIQUE (id_provincia, nombre),
    CONSTRAINT FK_PAR_CIUDAD_PROVINCIA FOREIGN KEY (id_provincia) REFERENCES PAR_PROVINCIA (id_provincia)
);

CREATE TABLE PAR_TIPO_SUCURSAL (
    id_tipo_sucursal INT IDENTITY(1,1) NOT NULL,
    nombre           VARCHAR(40)       NOT NULL,
    descripcion      VARCHAR(150)      NULL,
    CONSTRAINT PK_PAR_TIPO_SUCURSAL PRIMARY KEY (id_tipo_sucursal),
    CONSTRAINT UQ_PAR_TIPO_SUCURSAL_NOMBRE UNIQUE (nombre)
);

CREATE TABLE PAR_TIPO_IDENTIFICACION (
    id_tipo_identificacion INT IDENTITY(1,1) NOT NULL,
    nombre                 VARCHAR(30)       NOT NULL,
    longitud               INT               NULL,   -- número de dígitos exigido (NULL = libre)
    CONSTRAINT PK_PAR_TIPO_IDENTIFICACION PRIMARY KEY (id_tipo_identificacion),
    CONSTRAINT UQ_PAR_TIPO_IDENTIFICACION_NOMBRE UNIQUE (nombre),
    CONSTRAINT CK_PAR_TIPO_IDENTIFICACION_LONGITUD CHECK (longitud IS NULL OR longitud > 0)
);

CREATE TABLE PAR_CARGO (
    id_cargo    INT IDENTITY(1,1) NOT NULL,
    nombre      VARCHAR(40)       NOT NULL,
    descripcion VARCHAR(150)      NULL,
    CONSTRAINT PK_PAR_CARGO PRIMARY KEY (id_cargo),
    CONSTRAINT UQ_PAR_CARGO_NOMBRE UNIQUE (nombre)
);

CREATE TABLE PAR_TIPO_VEHICULO (
    id_tipo_vehiculo INT IDENTITY(1,1) NOT NULL,
    nombre           VARCHAR(40)       NOT NULL,
    capacidad_max_kg DECIMAL(8,2)      NOT NULL,
    CONSTRAINT PK_PAR_TIPO_VEHICULO PRIMARY KEY (id_tipo_vehiculo),
    CONSTRAINT UQ_PAR_TIPO_VEHICULO_NOMBRE UNIQUE (nombre),
    CONSTRAINT CK_PAR_TIPO_VEHICULO_CAPACIDAD CHECK (capacidad_max_kg > 0)
);

CREATE TABLE PAR_TIPO_SERVICIO (
    id_tipo_servicio     INT IDENTITY(1,1) NOT NULL,
    nombre               VARCHAR(40)       NOT NULL,
    descripcion          VARCHAR(150)      NULL,
    tiempo_entrega_horas INT               NOT NULL,
    CONSTRAINT PK_PAR_TIPO_SERVICIO PRIMARY KEY (id_tipo_servicio),
    CONSTRAINT UQ_PAR_TIPO_SERVICIO_NOMBRE UNIQUE (nombre),
    CONSTRAINT CK_PAR_TIPO_SERVICIO_HORAS CHECK (tiempo_entrega_horas > 0)
);

CREATE TABLE PAR_SERVICIO_ADICIONAL (
    id_servicio_adicional INT IDENTITY(1,1) NOT NULL,
    nombre                VARCHAR(60)       NOT NULL,
    descripcion           VARCHAR(150)      NULL,
    valor_referencia      DECIMAL(10,2)     NOT NULL,
    CONSTRAINT PK_PAR_SERVICIO_ADICIONAL PRIMARY KEY (id_servicio_adicional),
    CONSTRAINT UQ_PAR_SERVICIO_ADICIONAL_NOMBRE UNIQUE (nombre),
    CONSTRAINT CK_PAR_SERVICIO_ADICIONAL_VALOR CHECK (valor_referencia >= 0)
);

CREATE TABLE PAR_METODO_PAGO (
    id_metodo_pago INT IDENTITY(1,1) NOT NULL,
    nombre         VARCHAR(40)       NOT NULL,
    CONSTRAINT PK_PAR_METODO_PAGO PRIMARY KEY (id_metodo_pago),
    CONSTRAINT UQ_PAR_METODO_PAGO_NOMBRE UNIQUE (nombre)
);

CREATE TABLE PAR_ESTADO_ENVIO (
    id_estado   INT IDENTITY(1,1) NOT NULL,
    nombre      VARCHAR(30)       NOT NULL,
    descripcion VARCHAR(150)      NULL,
    es_final    BIT               NOT NULL,
    CONSTRAINT PK_PAR_ESTADO_ENVIO PRIMARY KEY (id_estado),
    CONSTRAINT UQ_PAR_ESTADO_ENVIO_NOMBRE UNIQUE (nombre)
);

CREATE TABLE PAR_TIPO_NOVEDAD (
    id_tipo_novedad INT IDENTITY(1,1) NOT NULL,
    nombre          VARCHAR(40)       NOT NULL,
    CONSTRAINT PK_PAR_TIPO_NOVEDAD PRIMARY KEY (id_tipo_novedad),
    CONSTRAINT UQ_PAR_TIPO_NOVEDAD_NOMBRE UNIQUE (nombre)
);

CREATE TABLE PAR_TIPO_ELEMENTO (
    id_tipo_elemento     INT IDENTITY(1,1) NOT NULL,
    nombre               VARCHAR(40)       NOT NULL,
    requiere_dimensiones BIT               NOT NULL,
    CONSTRAINT PK_PAR_TIPO_ELEMENTO PRIMARY KEY (id_tipo_elemento),
    CONSTRAINT UQ_PAR_TIPO_ELEMENTO_NOMBRE UNIQUE (nombre)
);

/* ---------- 2.2 Tablas maestras ---------- */
CREATE TABLE MAE_DIRECCION (
    id_direccion     INT IDENTITY(1,1) NOT NULL,
    id_ciudad        INT               NOT NULL,
    calle_principal  VARCHAR(100)      NOT NULL,
    calle_secundaria VARCHAR(100)      NULL,
    numeracion       VARCHAR(20)       NULL,
    referencia       VARCHAR(200)      NULL,
    CONSTRAINT PK_MAE_DIRECCION PRIMARY KEY (id_direccion),
    -- evita registrar dos veces la misma dirección
    CONSTRAINT UQ_MAE_DIRECCION UNIQUE (id_ciudad, calle_principal, calle_secundaria, numeracion),
    CONSTRAINT FK_MAE_DIRECCION_CIUDAD FOREIGN KEY (id_ciudad) REFERENCES PAR_CIUDAD (id_ciudad)
);

CREATE TABLE MAE_CLIENTE (
    id_cliente             INT IDENTITY(1,1) NOT NULL,
    id_tipo_identificacion INT               NOT NULL,
    identificacion         VARCHAR(20)       NOT NULL,
    nombres_razon_social   VARCHAR(120)      NOT NULL,
    apellidos              VARCHAR(80)       NULL,      -- vacío para empresas
    telefono               VARCHAR(15)       NOT NULL,
    correo                 VARCHAR(120)      NULL,
    fecha_registro         DATE              NOT NULL CONSTRAINT DF_MAE_CLIENTE_FECHA DEFAULT (CAST(GETDATE() AS DATE)),
    activo                 BIT               NOT NULL CONSTRAINT DF_MAE_CLIENTE_ACTIVO DEFAULT (1),
    CONSTRAINT PK_MAE_CLIENTE PRIMARY KEY (id_cliente),
    CONSTRAINT UQ_MAE_CLIENTE_IDENTIFICACION UNIQUE (identificacion),
    CONSTRAINT FK_MAE_CLIENTE_TIPO_IDENTIFICACION FOREIGN KEY (id_tipo_identificacion)
        REFERENCES PAR_TIPO_IDENTIFICACION (id_tipo_identificacion)
);

CREATE TABLE MAE_DESTINATARIO (
    id_destinatario        INT IDENTITY(1,1) NOT NULL,
    id_tipo_identificacion INT               NOT NULL,
    identificacion         VARCHAR(20)       NOT NULL,
    nombres_razon_social   VARCHAR(120)      NOT NULL,
    apellidos              VARCHAR(80)       NULL,
    telefono               VARCHAR(15)       NOT NULL,
    correo                 VARCHAR(120)      NULL,
    CONSTRAINT PK_MAE_DESTINATARIO PRIMARY KEY (id_destinatario),
    CONSTRAINT UQ_MAE_DESTINATARIO_IDENTIFICACION UNIQUE (identificacion),
    CONSTRAINT FK_MAE_DESTINATARIO_TIPO_IDENTIFICACION FOREIGN KEY (id_tipo_identificacion)
        REFERENCES PAR_TIPO_IDENTIFICACION (id_tipo_identificacion)
);

CREATE TABLE MAE_SUCURSAL (
    id_sucursal      INT IDENTITY(1,1) NOT NULL,
    id_direccion     INT               NOT NULL,
    id_tipo_sucursal INT               NOT NULL,
    nombre           VARCHAR(80)       NOT NULL,
    telefono         VARCHAR(15)       NOT NULL,
    activa           BIT               NOT NULL CONSTRAINT DF_MAE_SUCURSAL_ACTIVA DEFAULT (1),
    CONSTRAINT PK_MAE_SUCURSAL PRIMARY KEY (id_sucursal),
    CONSTRAINT UQ_MAE_SUCURSAL_NOMBRE UNIQUE (nombre),
    CONSTRAINT UQ_MAE_SUCURSAL_DIRECCION UNIQUE (id_direccion),     -- relación 1:1 con la dirección
    CONSTRAINT FK_MAE_SUCURSAL_DIRECCION FOREIGN KEY (id_direccion) REFERENCES MAE_DIRECCION (id_direccion),
    CONSTRAINT FK_MAE_SUCURSAL_TIPO FOREIGN KEY (id_tipo_sucursal) REFERENCES PAR_TIPO_SUCURSAL (id_tipo_sucursal)
);

CREATE TABLE MAE_EMPLEADO (
    id_empleado   INT IDENTITY(1,1) NOT NULL,
    id_cargo      INT               NOT NULL,
    id_sucursal   INT               NOT NULL,
    cedula        CHAR(10)          NOT NULL,
    nombres       VARCHAR(80)       NOT NULL,
    apellidos     VARCHAR(80)       NOT NULL,
    telefono      VARCHAR(15)       NOT NULL,
    fecha_ingreso DATE              NOT NULL,
    activo        BIT               NOT NULL CONSTRAINT DF_MAE_EMPLEADO_ACTIVO DEFAULT (1),
    CONSTRAINT PK_MAE_EMPLEADO PRIMARY KEY (id_empleado),
    CONSTRAINT UQ_MAE_EMPLEADO_CEDULA UNIQUE (cedula),
    CONSTRAINT FK_MAE_EMPLEADO_CARGO FOREIGN KEY (id_cargo) REFERENCES PAR_CARGO (id_cargo),
    CONSTRAINT FK_MAE_EMPLEADO_SUCURSAL FOREIGN KEY (id_sucursal) REFERENCES MAE_SUCURSAL (id_sucursal),
    CONSTRAINT CK_MAE_EMPLEADO_CEDULA CHECK (cedula NOT LIKE '%[^0-9]%')
);

CREATE TABLE MAE_VEHICULO (
    id_vehiculo      INT IDENTITY(1,1) NOT NULL,
    id_tipo_vehiculo INT               NOT NULL,
    placa            VARCHAR(10)       NOT NULL,
    anio_fabricacion INT               NOT NULL,
    activo           BIT               NOT NULL CONSTRAINT DF_MAE_VEHICULO_ACTIVO DEFAULT (1),
    CONSTRAINT PK_MAE_VEHICULO PRIMARY KEY (id_vehiculo),
    CONSTRAINT UQ_MAE_VEHICULO_PLACA UNIQUE (placa),
    CONSTRAINT FK_MAE_VEHICULO_TIPO FOREIGN KEY (id_tipo_vehiculo) REFERENCES PAR_TIPO_VEHICULO (id_tipo_vehiculo),
    CONSTRAINT CK_MAE_VEHICULO_ANIO CHECK (anio_fabricacion BETWEEN 1990 AND 2100)
);

CREATE TABLE MAE_TARIFA (
    id_tarifa         INT IDENTITY(1,1) NOT NULL,
    id_ciudad_origen  INT               NOT NULL,
    id_ciudad_destino INT               NOT NULL,
    id_tipo_servicio  INT               NOT NULL,
    peso_min_kg       DECIMAL(8,2)      NOT NULL,   -- el rango incluye el peso máximo y excluye el mínimo
    peso_max_kg       DECIMAL(8,2)      NOT NULL,
    precio_base       DECIMAL(10,2)     NOT NULL,
    vigente_desde     DATE              NOT NULL,
    vigente_hasta     DATE              NULL,       -- NULL = tarifa vigente
    CONSTRAINT PK_MAE_TARIFA PRIMARY KEY (id_tarifa),
    CONSTRAINT FK_MAE_TARIFA_ORIGEN FOREIGN KEY (id_ciudad_origen) REFERENCES PAR_CIUDAD (id_ciudad),
    CONSTRAINT FK_MAE_TARIFA_DESTINO FOREIGN KEY (id_ciudad_destino) REFERENCES PAR_CIUDAD (id_ciudad),
    CONSTRAINT FK_MAE_TARIFA_SERVICIO FOREIGN KEY (id_tipo_servicio) REFERENCES PAR_TIPO_SERVICIO (id_tipo_servicio),
    CONSTRAINT CK_MAE_TARIFA_PESO CHECK (peso_min_kg >= 0 AND peso_max_kg > peso_min_kg),
    CONSTRAINT CK_MAE_TARIFA_PRECIO CHECK (precio_base > 0),
    CONSTRAINT CK_MAE_TARIFA_VIGENCIA CHECK (vigente_hasta IS NULL OR vigente_hasta >= vigente_desde)
);

/* ---------- 2.3 Tablas transaccionales ---------- */
CREATE TABLE TRX_ENVIO (
    id_envio               INT IDENTITY(1,1) NOT NULL,
    numero_guia            VARCHAR(20)       NOT NULL,
    id_cliente             INT               NOT NULL,
    id_destinatario        INT               NOT NULL,
    id_direccion_origen    INT               NOT NULL,
    id_direccion_destino   INT               NOT NULL,
    id_tarifa              INT               NOT NULL,
    fecha_estimada_entrega DATE              NOT NULL,
    observaciones          VARCHAR(300)      NULL,
    CONSTRAINT PK_TRX_ENVIO PRIMARY KEY (id_envio),
    CONSTRAINT UQ_TRX_ENVIO_GUIA UNIQUE (numero_guia),
    CONSTRAINT FK_TRX_ENVIO_CLIENTE FOREIGN KEY (id_cliente) REFERENCES MAE_CLIENTE (id_cliente),
    CONSTRAINT FK_TRX_ENVIO_DESTINATARIO FOREIGN KEY (id_destinatario) REFERENCES MAE_DESTINATARIO (id_destinatario),
    CONSTRAINT FK_TRX_ENVIO_ORIGEN FOREIGN KEY (id_direccion_origen) REFERENCES MAE_DIRECCION (id_direccion),
    CONSTRAINT FK_TRX_ENVIO_DESTINO FOREIGN KEY (id_direccion_destino) REFERENCES MAE_DIRECCION (id_direccion),
    CONSTRAINT FK_TRX_ENVIO_TARIFA FOREIGN KEY (id_tarifa) REFERENCES MAE_TARIFA (id_tarifa),
    CONSTRAINT CK_TRX_ENVIO_DIRECCIONES CHECK (id_direccion_origen <> id_direccion_destino)
);

CREATE TABLE TRX_PAQUETE (
    id_paquete            INT IDENTITY(1,1) NOT NULL,
    id_envio              INT               NOT NULL,
    id_tipo_elemento      INT               NOT NULL,
    descripcion_contenido VARCHAR(200)      NOT NULL,
    peso_kg               DECIMAL(8,2)      NOT NULL,
    largo_cm              DECIMAL(6,2)      NULL,
    ancho_cm              DECIMAL(6,2)      NULL,
    alto_cm               DECIMAL(6,2)      NULL,
    es_fragil             BIT               NOT NULL CONSTRAINT DF_TRX_PAQUETE_FRAGIL DEFAULT (0),
    valor_declarado       DECIMAL(10,2)     NOT NULL,
    CONSTRAINT PK_TRX_PAQUETE PRIMARY KEY (id_paquete),
    CONSTRAINT FK_TRX_PAQUETE_ENVIO FOREIGN KEY (id_envio) REFERENCES TRX_ENVIO (id_envio),
    CONSTRAINT FK_TRX_PAQUETE_TIPO FOREIGN KEY (id_tipo_elemento) REFERENCES PAR_TIPO_ELEMENTO (id_tipo_elemento),
    CONSTRAINT CK_TRX_PAQUETE_PESO CHECK (peso_kg > 0),
    CONSTRAINT CK_TRX_PAQUETE_MEDIDAS CHECK ((largo_cm IS NULL OR largo_cm > 0) AND (ancho_cm IS NULL OR ancho_cm > 0)
                                             AND (alto_cm IS NULL OR alto_cm > 0)),
    CONSTRAINT CK_TRX_PAQUETE_VALOR CHECK (valor_declarado >= 0)
);

CREATE TABLE TRX_ENVIO_SERVICIO_ADICIONAL (
    id_envio_servicio     INT IDENTITY(1,1) NOT NULL,
    id_envio              INT               NOT NULL,
    id_servicio_adicional INT               NOT NULL,
    valor_aplicado        DECIMAL(10,2)     NOT NULL,   -- valor cobrado en ese envío (histórico)
    CONSTRAINT PK_TRX_ENVIO_SERVICIO_ADICIONAL PRIMARY KEY (id_envio_servicio),
    CONSTRAINT UQ_TRX_ENVIO_SERVICIO_ADICIONAL UNIQUE (id_envio, id_servicio_adicional),
    CONSTRAINT FK_TRX_ENVIO_SERVICIO_ENVIO FOREIGN KEY (id_envio) REFERENCES TRX_ENVIO (id_envio),
    CONSTRAINT FK_TRX_ENVIO_SERVICIO_SERVICIO FOREIGN KEY (id_servicio_adicional)
        REFERENCES PAR_SERVICIO_ADICIONAL (id_servicio_adicional),
    CONSTRAINT CK_TRX_ENVIO_SERVICIO_VALOR CHECK (valor_aplicado >= 0)
);

CREATE TABLE TRX_PAGO (
    id_pago         INT IDENTITY(1,1) NOT NULL,
    id_envio        INT               NOT NULL,
    id_metodo_pago  INT               NOT NULL,
    monto           DECIMAL(10,2)     NOT NULL,
    fecha_hora_pago DATETIME2(0)      NOT NULL,
    referencia      VARCHAR(50)       NULL,
    CONSTRAINT PK_TRX_PAGO PRIMARY KEY (id_pago),
    CONSTRAINT FK_TRX_PAGO_ENVIO FOREIGN KEY (id_envio) REFERENCES TRX_ENVIO (id_envio),
    CONSTRAINT FK_TRX_PAGO_METODO FOREIGN KEY (id_metodo_pago) REFERENCES PAR_METODO_PAGO (id_metodo_pago),
    CONSTRAINT CK_TRX_PAGO_MONTO CHECK (monto > 0)
);

CREATE TABLE TRX_HISTORIAL_ESTADO (
    id_historial INT IDENTITY(1,1) NOT NULL,
    id_envio     INT               NOT NULL,
    id_estado    INT               NOT NULL,
    id_sucursal  INT               NULL,      -- NULL cuando el evento ocurre fuera de una sucursal
    id_empleado  INT               NOT NULL,
    fecha_hora   DATETIME2(0)      NOT NULL,
    observacion  VARCHAR(300)      NULL,
    CONSTRAINT PK_TRX_HISTORIAL_ESTADO PRIMARY KEY (id_historial),
    CONSTRAINT UQ_TRX_HISTORIAL_ESTADO UNIQUE (id_envio, fecha_hora),
    CONSTRAINT FK_TRX_HISTORIAL_ENVIO FOREIGN KEY (id_envio) REFERENCES TRX_ENVIO (id_envio),
    CONSTRAINT FK_TRX_HISTORIAL_ESTADO FOREIGN KEY (id_estado) REFERENCES PAR_ESTADO_ENVIO (id_estado),
    CONSTRAINT FK_TRX_HISTORIAL_SUCURSAL FOREIGN KEY (id_sucursal) REFERENCES MAE_SUCURSAL (id_sucursal),
    CONSTRAINT FK_TRX_HISTORIAL_EMPLEADO FOREIGN KEY (id_empleado) REFERENCES MAE_EMPLEADO (id_empleado)
);

CREATE TABLE TRX_CONSTANCIA_ENTREGA (
    id_constancia           INT IDENTITY(1,1) NOT NULL,
    id_historial            INT               NOT NULL,
    nombre_receptor         VARCHAR(120)      NOT NULL,
    identificacion_receptor VARCHAR(20)       NOT NULL,
    evidencia_url           VARCHAR(300)      NULL,
    CONSTRAINT PK_TRX_CONSTANCIA_ENTREGA PRIMARY KEY (id_constancia),
    CONSTRAINT UQ_TRX_CONSTANCIA_HISTORIAL UNIQUE (id_historial),     -- relación 1:1
    CONSTRAINT FK_TRX_CONSTANCIA_HISTORIAL FOREIGN KEY (id_historial) REFERENCES TRX_HISTORIAL_ESTADO (id_historial)
);

CREATE TABLE TRX_NOVEDAD (
    id_novedad            INT IDENTITY(1,1) NOT NULL,
    id_envio              INT               NOT NULL,
    id_tipo_novedad       INT               NOT NULL,
    id_empleado           INT               NOT NULL,
    fecha_hora_registro   DATETIME2(0)      NOT NULL,
    descripcion           VARCHAR(300)      NOT NULL,
    fecha_hora_resolucion DATETIME2(0)      NULL,   -- NULL = novedad abierta
    accion_tomada         VARCHAR(300)      NULL,
    CONSTRAINT PK_TRX_NOVEDAD PRIMARY KEY (id_novedad),
    CONSTRAINT FK_TRX_NOVEDAD_ENVIO FOREIGN KEY (id_envio) REFERENCES TRX_ENVIO (id_envio),
    CONSTRAINT FK_TRX_NOVEDAD_TIPO FOREIGN KEY (id_tipo_novedad) REFERENCES PAR_TIPO_NOVEDAD (id_tipo_novedad),
    CONSTRAINT FK_TRX_NOVEDAD_EMPLEADO FOREIGN KEY (id_empleado) REFERENCES MAE_EMPLEADO (id_empleado),
    CONSTRAINT CK_TRX_NOVEDAD_RESOLUCION CHECK (fecha_hora_resolucion IS NULL OR fecha_hora_resolucion >= fecha_hora_registro),
    CONSTRAINT CK_TRX_NOVEDAD_ACCION CHECK ((fecha_hora_resolucion IS NULL AND accion_tomada IS NULL)
                                            OR (fecha_hora_resolucion IS NOT NULL AND accion_tomada IS NOT NULL))
);

CREATE TABLE TRX_TRASLADO (
    id_traslado           INT IDENTITY(1,1) NOT NULL,
    id_sucursal_origen    INT               NOT NULL,
    id_sucursal_destino   INT               NOT NULL,
    id_vehiculo           INT               NOT NULL,
    id_empleado_conductor INT               NOT NULL,
    fecha_hora_salida     DATETIME2(0)      NOT NULL,
    fecha_hora_llegada    DATETIME2(0)      NULL,   -- NULL = traslado en curso
    CONSTRAINT PK_TRX_TRASLADO PRIMARY KEY (id_traslado),
    CONSTRAINT FK_TRX_TRASLADO_ORIGEN FOREIGN KEY (id_sucursal_origen) REFERENCES MAE_SUCURSAL (id_sucursal),
    CONSTRAINT FK_TRX_TRASLADO_DESTINO FOREIGN KEY (id_sucursal_destino) REFERENCES MAE_SUCURSAL (id_sucursal),
    CONSTRAINT FK_TRX_TRASLADO_VEHICULO FOREIGN KEY (id_vehiculo) REFERENCES MAE_VEHICULO (id_vehiculo),
    CONSTRAINT FK_TRX_TRASLADO_CONDUCTOR FOREIGN KEY (id_empleado_conductor) REFERENCES MAE_EMPLEADO (id_empleado),
    CONSTRAINT CK_TRX_TRASLADO_SUCURSALES CHECK (id_sucursal_origen <> id_sucursal_destino),
    CONSTRAINT CK_TRX_TRASLADO_FECHAS CHECK (fecha_hora_llegada IS NULL OR fecha_hora_llegada > fecha_hora_salida)
);

CREATE TABLE TRX_TRASLADO_ENVIO (
    id_traslado_envio   INT IDENTITY(1,1) NOT NULL,
    id_traslado         INT               NOT NULL,
    id_envio            INT               NOT NULL,
    fecha_hora_carga    DATETIME2(0)      NOT NULL,
    fecha_hora_descarga DATETIME2(0)      NULL,
    CONSTRAINT PK_TRX_TRASLADO_ENVIO PRIMARY KEY (id_traslado_envio),
    CONSTRAINT UQ_TRX_TRASLADO_ENVIO UNIQUE (id_traslado, id_envio),
    CONSTRAINT FK_TRX_TRASLADO_ENVIO_TRASLADO FOREIGN KEY (id_traslado) REFERENCES TRX_TRASLADO (id_traslado),
    CONSTRAINT FK_TRX_TRASLADO_ENVIO_ENVIO FOREIGN KEY (id_envio) REFERENCES TRX_ENVIO (id_envio),
    CONSTRAINT CK_TRX_TRASLADO_ENVIO_FECHAS CHECK (fecha_hora_descarga IS NULL OR fecha_hora_descarga > fecha_hora_carga)
);
GO

/* =====================================================================
   3. FUNCIONES
   ===================================================================== */

-- Estandariza un texto: quita espacios al inicio y al final; devuelve NULL si queda vacío
CREATE FUNCTION FN_LIMPIAR_TEXTO (@texto VARCHAR(300))
RETURNS VARCHAR(300)
AS
BEGIN
    RETURN NULLIF(LTRIM(RTRIM(@texto)), '');
END;
GO

-- Devuelve la tarifa vigente para un trayecto, una modalidad, un peso y una fecha
CREATE FUNCTION FN_TARIFA_VIGENTE (@id_ciudad_origen INT, @id_ciudad_destino INT,
                                   @id_tipo_servicio INT, @peso_kg DECIMAL(8,2), @fecha DATE)
RETURNS INT
AS
BEGIN
    RETURN (SELECT TOP 1 id_tarifa
            FROM MAE_TARIFA
            WHERE id_ciudad_origen = @id_ciudad_origen
              AND id_ciudad_destino = @id_ciudad_destino
              AND id_tipo_servicio = @id_tipo_servicio
              AND @peso_kg > peso_min_kg AND @peso_kg <= peso_max_kg
              AND vigente_desde <= @fecha
              AND (vigente_hasta IS NULL OR vigente_hasta >= @fecha)
            ORDER BY vigente_desde DESC);
END;
GO

-- Valor total del servicio: precio de la tarifa más los servicios adicionales (dato derivado)
CREATE FUNCTION FN_VALOR_TOTAL_ENVIO (@id_envio INT)
RETURNS DECIMAL(10,2)
AS
BEGIN
    RETURN (SELECT t.precio_base
                   + ISNULL((SELECT SUM(s.valor_aplicado) FROM TRX_ENVIO_SERVICIO_ADICIONAL s
                             WHERE s.id_envio = e.id_envio), 0)
            FROM TRX_ENVIO e
            INNER JOIN MAE_TARIFA t ON t.id_tarifa = e.id_tarifa
            WHERE e.id_envio = @id_envio);
END;
GO

/* =====================================================================
   4. DISPARADORES (reglas que no cubre un CHECK)
   ===================================================================== */

-- R1: no pueden existir dos tarifas para el mismo trayecto y modalidad con rangos de peso
--     y períodos de vigencia que se superpongan
CREATE TRIGGER TR_MAE_TARIFA_SIN_SUPERPOSICION
ON MAE_TARIFA
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1
               FROM inserted i
               INNER JOIN MAE_TARIFA t
                       ON t.id_tarifa <> i.id_tarifa
                      AND t.id_ciudad_origen = i.id_ciudad_origen
                      AND t.id_ciudad_destino = i.id_ciudad_destino
                      AND t.id_tipo_servicio = i.id_tipo_servicio
               WHERE t.peso_min_kg < i.peso_max_kg AND i.peso_min_kg < t.peso_max_kg
                 AND t.vigente_desde <= ISNULL(i.vigente_hasta, '9999-12-31')
                 AND i.vigente_desde <= ISNULL(t.vigente_hasta, '9999-12-31'))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50001, 'Ya existe una tarifa para ese trayecto y modalidad con un rango de peso y una vigencia que se superponen.', 1;
    END;
END;
GO

-- R2: una tarifa usada por envíos no cambia; solo se puede cerrar su vigencia
CREATE TRIGGER TR_MAE_TARIFA_INMUTABLE
ON MAE_TARIFA
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1
               FROM inserted i
               INNER JOIN deleted d ON d.id_tarifa = i.id_tarifa
               WHERE EXISTS (SELECT 1 FROM TRX_ENVIO e WHERE e.id_tarifa = i.id_tarifa)
                 AND (i.precio_base <> d.precio_base OR i.peso_min_kg <> d.peso_min_kg
                      OR i.peso_max_kg <> d.peso_max_kg OR i.id_ciudad_origen <> d.id_ciudad_origen
                      OR i.id_ciudad_destino <> d.id_ciudad_destino OR i.id_tipo_servicio <> d.id_tipo_servicio
                      OR i.vigente_desde <> d.vigente_desde))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50002, 'La tarifa ya se usó en envíos: no se puede modificar. Cierre su vigencia y registre una nueva tarifa.', 1;
    END;
END;
GO

-- R3: una dirección usada por envíos o sucursales es histórica y no se modifica
CREATE TRIGGER TR_MAE_DIRECCION_HISTORICA
ON MAE_DIRECCION
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1
               FROM inserted i
               WHERE EXISTS (SELECT 1 FROM TRX_ENVIO e
                             WHERE e.id_direccion_origen = i.id_direccion OR e.id_direccion_destino = i.id_direccion)
                  OR EXISTS (SELECT 1 FROM MAE_SUCURSAL s WHERE s.id_direccion = i.id_direccion))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50003, 'La dirección ya fue usada y forma parte del historial: registre una nueva dirección en lugar de modificarla.', 1;
    END;
END;
GO

-- R4: el historial de estados no se modifica ni se elimina
CREATE TRIGGER TR_TRX_HISTORIAL_INMUTABLE
ON TRX_HISTORIAL_ESTADO
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    THROW 50004, 'El historial de estados no se modifica ni se elimina: registre un nuevo estado.', 1;
END;
GO

-- R5: secuencia válida de estados
CREATE TRIGGER TR_TRX_HISTORIAL_SECUENCIA
ON TRX_HISTORIAL_ESTADO
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- el primer estado de todo envío es SOLICITADO
    IF EXISTS (SELECT 1
               FROM (SELECT DISTINCT id_envio FROM inserted) x
               CROSS APPLY (SELECT TOP 1 h.id_estado FROM TRX_HISTORIAL_ESTADO h
                            WHERE h.id_envio = x.id_envio ORDER BY h.fecha_hora) primero
               INNER JOIN PAR_ESTADO_ENVIO e ON e.id_estado = primero.id_estado
               WHERE e.nombre <> 'SOLICITADO')
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50005, 'El primer estado de un envío debe ser SOLICITADO.', 1;
    END;

    -- después de un estado final no se registran más estados
    IF EXISTS (SELECT 1
               FROM TRX_HISTORIAL_ESTADO f
               INNER JOIN PAR_ESTADO_ENVIO ef ON ef.id_estado = f.id_estado AND ef.es_final = 1
               INNER JOIN TRX_HISTORIAL_ESTADO p ON p.id_envio = f.id_envio AND p.fecha_hora > f.fecha_hora
               WHERE f.id_envio IN (SELECT id_envio FROM inserted))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50006, 'El envío ya llegó a un estado final (ENTREGADO, DEVUELTO o CANCELADO).', 1;
    END;

    -- un envío solo se cancela antes de ser recolectado
    IF EXISTS (SELECT 1
               FROM TRX_HISTORIAL_ESTADO c
               INNER JOIN PAR_ESTADO_ENVIO ec ON ec.id_estado = c.id_estado AND ec.nombre = 'CANCELADO'
               INNER JOIN TRX_HISTORIAL_ESTADO r ON r.id_envio = c.id_envio AND r.fecha_hora < c.fecha_hora
               INNER JOIN PAR_ESTADO_ENVIO er ON er.id_estado = r.id_estado AND er.nombre = 'RECOLECTADO'
               WHERE c.id_envio IN (SELECT id_envio FROM inserted))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50007, 'Un envío solo puede cancelarse antes de ser recolectado.', 1;
    END;

    -- ENTREGADO y ENTREGA_FALLIDA requieren que el envío haya salido a reparto
    IF EXISTS (SELECT 1
               FROM inserted i
               INNER JOIN PAR_ESTADO_ENVIO e ON e.id_estado = i.id_estado AND e.nombre IN ('ENTREGADO', 'ENTREGA_FALLIDA')
               WHERE NOT EXISTS (SELECT 1 FROM TRX_HISTORIAL_ESTADO r
                                 INNER JOIN PAR_ESTADO_ENVIO er ON er.id_estado = r.id_estado AND er.nombre = 'EN_REPARTO'
                                 WHERE r.id_envio = i.id_envio AND r.fecha_hora < i.fecha_hora))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50008, 'Para registrar la entrega, el envío debe estar antes EN_REPARTO.', 1;
    END;
END;
GO

-- R5b: los elementos cuyo tipo requiere dimensiones deben registrar largo, ancho y alto
CREATE TRIGGER TR_TRX_PAQUETE_DIMENSIONES
ON TRX_PAQUETE
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1
               FROM inserted i
               INNER JOIN PAR_TIPO_ELEMENTO t ON t.id_tipo_elemento = i.id_tipo_elemento
               WHERE t.requiere_dimensiones = 1
                 AND (i.largo_cm IS NULL OR i.ancho_cm IS NULL OR i.alto_cm IS NULL))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50015, 'Este tipo de elemento requiere registrar el largo, el ancho y el alto.', 1;
    END;
END;
GO

-- R6: la constancia de entrega solo corresponde a un estado ENTREGADO
CREATE TRIGGER TR_TRX_CONSTANCIA_ENTREGADO
ON TRX_CONSTANCIA_ENTREGA
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1
               FROM inserted i
               INNER JOIN TRX_HISTORIAL_ESTADO h ON h.id_historial = i.id_historial
               INNER JOIN PAR_ESTADO_ENVIO e ON e.id_estado = h.id_estado
               WHERE e.nombre <> 'ENTREGADO')
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50009, 'La constancia de entrega solo puede asociarse a un estado ENTREGADO.', 1;
    END;
END;
GO

-- R7: solo un conductor activo realiza traslados, y ni el vehículo ni el conductor
--     pueden estar en dos traslados con horarios que se superpongan
CREATE TRIGGER TR_TRX_TRASLADO_VALIDAR
ON TRX_TRASLADO
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1
               FROM inserted i
               INNER JOIN MAE_EMPLEADO em ON em.id_empleado = i.id_empleado_conductor
               INNER JOIN PAR_CARGO c ON c.id_cargo = em.id_cargo
               WHERE c.nombre <> 'Conductor' OR em.activo = 0)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50010, 'El traslado debe asignarse a un empleado activo con cargo de Conductor.', 1;
    END;

    IF EXISTS (SELECT 1
               FROM inserted i
               INNER JOIN TRX_TRASLADO t
                       ON t.id_traslado <> i.id_traslado
                      AND (t.id_vehiculo = i.id_vehiculo OR t.id_empleado_conductor = i.id_empleado_conductor)
               WHERE t.fecha_hora_salida < ISNULL(i.fecha_hora_llegada, '9999-12-31')
                 AND i.fecha_hora_salida < ISNULL(t.fecha_hora_llegada, '9999-12-31'))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50011, 'El vehículo o el conductor ya están asignados a otro traslado en ese horario.', 1;
    END;
END;
GO

-- R8: un envío no puede estar en dos traslados simultáneos, y el peso cargado
--     no puede superar la capacidad del vehículo
CREATE TRIGGER TR_TRX_TRASLADO_ENVIO_VALIDAR
ON TRX_TRASLADO_ENVIO
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1
               FROM inserted i
               INNER JOIN TRX_TRASLADO ti ON ti.id_traslado = i.id_traslado
               INNER JOIN TRX_TRASLADO_ENVIO o ON o.id_envio = i.id_envio AND o.id_traslado_envio <> i.id_traslado_envio
               INNER JOIN TRX_TRASLADO t2 ON t2.id_traslado = o.id_traslado
               WHERE t2.fecha_hora_salida < ISNULL(ti.fecha_hora_llegada, '9999-12-31')
                 AND ti.fecha_hora_salida < ISNULL(t2.fecha_hora_llegada, '9999-12-31'))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50012, 'El envío ya está asignado a otro traslado en el mismo horario.', 1;
    END;

    IF EXISTS (SELECT 1
               FROM (SELECT DISTINCT id_traslado FROM inserted) x
               INNER JOIN TRX_TRASLADO t ON t.id_traslado = x.id_traslado
               INNER JOIN MAE_VEHICULO v ON v.id_vehiculo = t.id_vehiculo
               INNER JOIN PAR_TIPO_VEHICULO tv ON tv.id_tipo_vehiculo = v.id_tipo_vehiculo
               WHERE (SELECT SUM(p.peso_kg)
                      FROM TRX_TRASLADO_ENVIO te
                      INNER JOIN TRX_PAQUETE p ON p.id_envio = te.id_envio
                      WHERE te.id_traslado = x.id_traslado) > tv.capacidad_max_kg)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50013, 'El peso de los envíos supera la capacidad del vehículo del traslado.', 1;
    END;
END;
GO

-- R9: la suma de los pagos de un envío no puede superar su valor total
CREATE TRIGGER TR_TRX_PAGO_VALOR
ON TRX_PAGO
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1
               FROM (SELECT DISTINCT id_envio FROM inserted) x
               WHERE (SELECT SUM(p.monto) FROM TRX_PAGO p WHERE p.id_envio = x.id_envio)
                     > dbo.FN_VALOR_TOTAL_ENVIO(x.id_envio))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50014, 'La suma de los pagos supera el valor total del envío.', 1;
    END;
END;
GO

/* =====================================================================
   5. VISTAS
   ===================================================================== */

-- Estado actual de cada envío (último registro de su historial)
CREATE VIEW VW_ENVIO_ESTADO_ACTUAL
AS
SELECT e.id_envio, ult.id_estado, es.nombre AS estado_actual, es.es_final, ult.fecha_hora AS fecha_estado,
       primero.fecha_hora AS fecha_registro
FROM TRX_ENVIO e
CROSS APPLY (SELECT TOP 1 h.id_estado, h.fecha_hora FROM TRX_HISTORIAL_ESTADO h
             WHERE h.id_envio = e.id_envio ORDER BY h.fecha_hora DESC) ult
CROSS APPLY (SELECT TOP 1 h.fecha_hora FROM TRX_HISTORIAL_ESTADO h
             WHERE h.id_envio = e.id_envio ORDER BY h.fecha_hora) primero
INNER JOIN PAR_ESTADO_ENVIO es ON es.id_estado = ult.id_estado;
GO

-- Resumen de cada envío con valores calculados (total, pagado y saldo)
CREATE VIEW VW_ENVIO_RESUMEN
AS
SELECT e.id_envio,
       e.numero_guia,
       c.id_cliente,
       c.nombres_razon_social + ISNULL(' ' + c.apellidos, '')           AS cliente,
       d.nombres_razon_social + ISNULL(' ' + d.apellidos, '')           AS destinatario,
       co.nombre                                                        AS ciudad_origen,
       cd.nombre                                                        AS ciudad_destino,
       ts.nombre                                                        AS modalidad,
       (SELECT SUM(p.peso_kg) FROM TRX_PAQUETE p WHERE p.id_envio = e.id_envio) AS peso_total_kg,
       dbo.FN_VALOR_TOTAL_ENVIO(e.id_envio)                             AS valor_total,
       ISNULL((SELECT SUM(pg.monto) FROM TRX_PAGO pg WHERE pg.id_envio = e.id_envio), 0) AS valor_pagado,
       dbo.FN_VALOR_TOTAL_ENVIO(e.id_envio)
         - ISNULL((SELECT SUM(pg.monto) FROM TRX_PAGO pg WHERE pg.id_envio = e.id_envio), 0) AS saldo,
       ea.estado_actual,
       ea.fecha_registro,
       e.fecha_estimada_entrega,
       e.observaciones
FROM TRX_ENVIO e
INNER JOIN MAE_CLIENTE c         ON c.id_cliente = e.id_cliente
INNER JOIN MAE_DESTINATARIO d    ON d.id_destinatario = e.id_destinatario
INNER JOIN MAE_DIRECCION dor     ON dor.id_direccion = e.id_direccion_origen
INNER JOIN PAR_CIUDAD co         ON co.id_ciudad = dor.id_ciudad
INNER JOIN MAE_DIRECCION dde     ON dde.id_direccion = e.id_direccion_destino
INNER JOIN PAR_CIUDAD cd         ON cd.id_ciudad = dde.id_ciudad
INNER JOIN MAE_TARIFA t          ON t.id_tarifa = e.id_tarifa
INNER JOIN PAR_TIPO_SERVICIO ts  ON ts.id_tipo_servicio = t.id_tipo_servicio
INNER JOIN VW_ENVIO_ESTADO_ACTUAL ea ON ea.id_envio = e.id_envio;
GO

/* =====================================================================
   6. PROCEDIMIENTOS DE ESTANDARIZACIÓN Y CRUD
   ===================================================================== */

/* ---------- 6.1 Catálogos para la aplicación ---------- */
CREATE PROCEDURE SP_CATALOGO_LISTAR
    @catalogo VARCHAR(40)
AS
BEGIN
    SET NOCOUNT ON;
    IF @catalogo = 'TIPO_IDENTIFICACION'
    BEGIN
        SELECT id_tipo_identificacion AS id, nombre FROM PAR_TIPO_IDENTIFICACION ORDER BY id_tipo_identificacion;
        RETURN;
    END;
    IF @catalogo = 'CIUDAD'
    BEGIN
        SELECT c.id_ciudad AS id, c.nombre + ' (' + p.nombre + ')' AS nombre FROM PAR_CIUDAD c INNER JOIN PAR_PROVINCIA p ON p.id_provincia = c.id_provincia ORDER BY c.nombre;
        RETURN;
    END;
    IF @catalogo = 'TIPO_SERVICIO'
    BEGIN
        SELECT id_tipo_servicio AS id, nombre + ' (' + CAST(tiempo_entrega_horas AS VARCHAR(5)) + ' h)' AS nombre FROM PAR_TIPO_SERVICIO ORDER BY id_tipo_servicio;
        RETURN;
    END;
    IF @catalogo = 'SERVICIO_ADICIONAL'
    BEGIN
        SELECT id_servicio_adicional AS id, nombre + ' ($' + CAST(valor_referencia AS VARCHAR(12)) + ')' AS nombre FROM PAR_SERVICIO_ADICIONAL ORDER BY id_servicio_adicional;
        RETURN;
    END;
    IF @catalogo = 'TIPO_ELEMENTO'
    BEGIN
        SELECT id_tipo_elemento AS id, nombre FROM PAR_TIPO_ELEMENTO ORDER BY id_tipo_elemento;
        RETURN;
    END;
    IF @catalogo = 'METODO_PAGO'
    BEGIN
        SELECT id_metodo_pago AS id, nombre FROM PAR_METODO_PAGO ORDER BY id_metodo_pago;
        RETURN;
    END;
    IF @catalogo = 'ESTADO_ENVIO'
    BEGIN
        SELECT id_estado AS id, nombre FROM PAR_ESTADO_ENVIO ORDER BY id_estado;
        RETURN;
    END;
    IF @catalogo = 'TIPO_NOVEDAD'
    BEGIN
        SELECT id_tipo_novedad AS id, nombre FROM PAR_TIPO_NOVEDAD ORDER BY id_tipo_novedad;
        RETURN;
    END;
    IF @catalogo = 'CARGO'
    BEGIN
        SELECT id_cargo AS id, nombre FROM PAR_CARGO ORDER BY id_cargo;
        RETURN;
    END;
    IF @catalogo = 'SUCURSAL'
    BEGIN
        SELECT id_sucursal AS id, nombre FROM MAE_SUCURSAL WHERE activa = 1 ORDER BY nombre;
        RETURN;
    END;
    IF @catalogo = 'EMPLEADO'
    BEGIN
        SELECT em.id_empleado AS id, em.apellidos + ' ' + em.nombres + ' - ' + c.nombre AS nombre FROM MAE_EMPLEADO em INNER JOIN PAR_CARGO c ON c.id_cargo = em.id_cargo WHERE em.activo = 1 ORDER BY em.apellidos;
        RETURN;
    END;
    IF @catalogo = 'CLIENTE'
    BEGIN
        SELECT id_cliente AS id, nombres_razon_social + ISNULL(' ' + apellidos, '') + ' - ' + identificacion AS nombre FROM MAE_CLIENTE WHERE activo = 1 ORDER BY nombres_razon_social;
        RETURN;
    END;
    IF @catalogo = 'DESTINATARIO'
    BEGIN
        SELECT id_destinatario AS id, nombres_razon_social + ISNULL(' ' + apellidos, '') + ' - ' + identificacion AS nombre FROM MAE_DESTINATARIO ORDER BY nombres_razon_social;
        RETURN;
    END;
    THROW 50100, 'Catálogo no reconocido.', 1;
END;
GO

/* ---------- 6.2 Validación estándar de identificaciones ---------- */
CREATE PROCEDURE SP_VALIDAR_IDENTIFICACION
    @id_tipo_identificacion INT,
    @identificacion         VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @longitud INT, @tipo VARCHAR(30);
    SELECT @longitud = longitud, @tipo = nombre FROM PAR_TIPO_IDENTIFICACION
     WHERE id_tipo_identificacion = @id_tipo_identificacion;
    IF @tipo IS NULL
        THROW 50101, 'Seleccione un tipo de identificación válido.', 1;
    IF @identificacion IS NULL
        THROW 50102, 'La identificación es obligatoria.', 1;
    IF @longitud IS NOT NULL AND (LEN(@identificacion) <> @longitud OR @identificacion LIKE '%[^0-9]%')
    BEGIN
        DECLARE @msg NVARCHAR(200) = CONCAT('La ', @tipo, ' debe tener ', @longitud, ' dígitos numéricos.');
        THROW 50103, @msg, 1;
    END;
END;
GO

/* ---------- 6.3 Clientes ---------- */
CREATE PROCEDURE SP_CLIENTE_GUARDAR
    @id_cliente             INT = NULL,       -- NULL = nuevo cliente
    @id_tipo_identificacion INT,
    @identificacion         VARCHAR(20),
    @nombres_razon_social   VARCHAR(120),
    @apellidos              VARCHAR(80) = NULL,
    @telefono               VARCHAR(15),
    @correo                 VARCHAR(120) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- estandarización de los datos antes de guardarlos
    SET @identificacion       = UPPER(dbo.FN_LIMPIAR_TEXTO(@identificacion));
    SET @nombres_razon_social = dbo.FN_LIMPIAR_TEXTO(@nombres_razon_social);
    SET @apellidos            = dbo.FN_LIMPIAR_TEXTO(@apellidos);
    SET @telefono             = REPLACE(dbo.FN_LIMPIAR_TEXTO(@telefono), ' ', '');
    SET @correo               = LOWER(dbo.FN_LIMPIAR_TEXTO(@correo));

    EXEC SP_VALIDAR_IDENTIFICACION @id_tipo_identificacion, @identificacion;
    IF @nombres_razon_social IS NULL THROW 50104, 'Los nombres o la razón social son obligatorios.', 1;
    IF @telefono IS NULL OR @telefono LIKE '%[^0-9+]%' THROW 50105, 'Ingrese un teléfono válido (solo números).', 1;
    IF @correo IS NOT NULL AND @correo NOT LIKE '%_@_%._%' THROW 50106, 'Ingrese un correo electrónico válido.', 1;
    IF EXISTS (SELECT 1 FROM MAE_CLIENTE WHERE identificacion = @identificacion
                                           AND (@id_cliente IS NULL OR id_cliente <> @id_cliente))
        THROW 50107, 'Ya existe un cliente con esa identificación.', 1;

    IF @id_cliente IS NULL
    BEGIN
        INSERT INTO MAE_CLIENTE (id_tipo_identificacion, identificacion, nombres_razon_social, apellidos, telefono, correo)
        VALUES (@id_tipo_identificacion, @identificacion, @nombres_razon_social, @apellidos, @telefono, @correo);
        SELECT CAST(SCOPE_IDENTITY() AS INT) AS id_cliente, 'Cliente registrado correctamente.' AS mensaje;
    END
    ELSE
    BEGIN
        UPDATE MAE_CLIENTE
           SET id_tipo_identificacion = @id_tipo_identificacion, identificacion = @identificacion,
               nombres_razon_social = @nombres_razon_social, apellidos = @apellidos,
               telefono = @telefono, correo = @correo, activo = 1
         WHERE id_cliente = @id_cliente;
        IF @@ROWCOUNT = 0 THROW 50108, 'El cliente no existe.', 1;
        SELECT @id_cliente AS id_cliente, 'Cliente actualizado correctamente.' AS mensaje;
    END;
END;
GO

-- Elimina el cliente si no tiene envíos; si los tiene, lo da de baja (no se pierde el historial)
CREATE PROCEDURE SP_CLIENTE_ELIMINAR
    @id_cliente INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM MAE_CLIENTE WHERE id_cliente = @id_cliente)
        THROW 50108, 'El cliente no existe.', 1;
    IF EXISTS (SELECT 1 FROM TRX_ENVIO WHERE id_cliente = @id_cliente)
    BEGIN
        UPDATE MAE_CLIENTE SET activo = 0 WHERE id_cliente = @id_cliente;
        SELECT 'El cliente tiene envíos registrados: se dio de baja para conservar su historial.' AS mensaje;
    END
    ELSE
    BEGIN
        DELETE FROM MAE_CLIENTE WHERE id_cliente = @id_cliente;
        SELECT 'Cliente eliminado correctamente.' AS mensaje;
    END;
END;
GO

CREATE PROCEDURE SP_CLIENTE_LISTAR
    @buscar VARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @buscar = dbo.FN_LIMPIAR_TEXTO(@buscar);
    SELECT c.id_cliente, c.id_tipo_identificacion, ti.nombre AS tipo_identificacion, c.identificacion,
           c.nombres_razon_social, c.apellidos, c.telefono, c.correo, c.fecha_registro,
           CASE c.activo WHEN 1 THEN 'Activo' ELSE 'De baja' END AS estado,
           (SELECT COUNT(*) FROM TRX_ENVIO e WHERE e.id_cliente = c.id_cliente) AS envios
    FROM MAE_CLIENTE c
    INNER JOIN PAR_TIPO_IDENTIFICACION ti ON ti.id_tipo_identificacion = c.id_tipo_identificacion
    WHERE @buscar IS NULL
       OR c.identificacion LIKE '%' + @buscar + '%'
       OR c.nombres_razon_social LIKE '%' + @buscar + '%'
       OR c.apellidos LIKE '%' + @buscar + '%'
    ORDER BY c.nombres_razon_social, c.apellidos;
END;
GO

/* ---------- 6.4 Destinatarios ---------- */
CREATE PROCEDURE SP_DESTINATARIO_GUARDAR
    @id_destinatario        INT = NULL,
    @id_tipo_identificacion INT,
    @identificacion         VARCHAR(20),
    @nombres_razon_social   VARCHAR(120),
    @apellidos              VARCHAR(80) = NULL,
    @telefono               VARCHAR(15),
    @correo                 VARCHAR(120) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @identificacion       = UPPER(dbo.FN_LIMPIAR_TEXTO(@identificacion));
    SET @nombres_razon_social = dbo.FN_LIMPIAR_TEXTO(@nombres_razon_social);
    SET @apellidos            = dbo.FN_LIMPIAR_TEXTO(@apellidos);
    SET @telefono             = REPLACE(dbo.FN_LIMPIAR_TEXTO(@telefono), ' ', '');
    SET @correo               = LOWER(dbo.FN_LIMPIAR_TEXTO(@correo));

    EXEC SP_VALIDAR_IDENTIFICACION @id_tipo_identificacion, @identificacion;
    IF @nombres_razon_social IS NULL THROW 50104, 'Los nombres o la razón social son obligatorios.', 1;
    IF @telefono IS NULL OR @telefono LIKE '%[^0-9+]%' THROW 50105, 'Ingrese un teléfono válido (solo números).', 1;
    IF @correo IS NOT NULL AND @correo NOT LIKE '%_@_%._%' THROW 50106, 'Ingrese un correo electrónico válido.', 1;
    IF EXISTS (SELECT 1 FROM MAE_DESTINATARIO WHERE identificacion = @identificacion
                                                AND (@id_destinatario IS NULL OR id_destinatario <> @id_destinatario))
        THROW 50109, 'Ya existe un destinatario con esa identificación.', 1;

    IF @id_destinatario IS NULL
    BEGIN
        INSERT INTO MAE_DESTINATARIO (id_tipo_identificacion, identificacion, nombres_razon_social, apellidos, telefono, correo)
        VALUES (@id_tipo_identificacion, @identificacion, @nombres_razon_social, @apellidos, @telefono, @correo);
        SELECT CAST(SCOPE_IDENTITY() AS INT) AS id_destinatario, 'Destinatario registrado correctamente.' AS mensaje;
    END
    ELSE
    BEGIN
        UPDATE MAE_DESTINATARIO
           SET id_tipo_identificacion = @id_tipo_identificacion, identificacion = @identificacion,
               nombres_razon_social = @nombres_razon_social, apellidos = @apellidos,
               telefono = @telefono, correo = @correo
         WHERE id_destinatario = @id_destinatario;
        IF @@ROWCOUNT = 0 THROW 50110, 'El destinatario no existe.', 1;
        SELECT @id_destinatario AS id_destinatario, 'Destinatario actualizado correctamente.' AS mensaje;
    END;
END;
GO

CREATE PROCEDURE SP_DESTINATARIO_ELIMINAR
    @id_destinatario INT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM TRX_ENVIO WHERE id_destinatario = @id_destinatario)
        THROW 50111, 'No se puede eliminar: el destinatario tiene envíos registrados.', 1;
    DELETE FROM MAE_DESTINATARIO WHERE id_destinatario = @id_destinatario;
    IF @@ROWCOUNT = 0 THROW 50110, 'El destinatario no existe.', 1;
    SELECT 'Destinatario eliminado correctamente.' AS mensaje;
END;
GO

CREATE PROCEDURE SP_DESTINATARIO_LISTAR
    @buscar VARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @buscar = dbo.FN_LIMPIAR_TEXTO(@buscar);
    SELECT d.id_destinatario, d.id_tipo_identificacion, ti.nombre AS tipo_identificacion, d.identificacion,
           d.nombres_razon_social, d.apellidos, d.telefono, d.correo,
           (SELECT COUNT(*) FROM TRX_ENVIO e WHERE e.id_destinatario = d.id_destinatario) AS envios
    FROM MAE_DESTINATARIO d
    INNER JOIN PAR_TIPO_IDENTIFICACION ti ON ti.id_tipo_identificacion = d.id_tipo_identificacion
    WHERE @buscar IS NULL
       OR d.identificacion LIKE '%' + @buscar + '%'
       OR d.nombres_razon_social LIKE '%' + @buscar + '%'
       OR d.apellidos LIKE '%' + @buscar + '%'
    ORDER BY d.nombres_razon_social, d.apellidos;
END;
GO

/* ---------- 6.5 Empleados ---------- */
CREATE PROCEDURE SP_EMPLEADO_GUARDAR
    @id_empleado   INT = NULL,
    @id_cargo      INT,
    @id_sucursal   INT,
    @cedula        VARCHAR(10),
    @nombres       VARCHAR(80),
    @apellidos     VARCHAR(80),
    @telefono      VARCHAR(15),
    @fecha_ingreso DATE
AS
BEGIN
    SET NOCOUNT ON;
    SET @cedula    = dbo.FN_LIMPIAR_TEXTO(@cedula);
    SET @nombres   = dbo.FN_LIMPIAR_TEXTO(@nombres);
    SET @apellidos = dbo.FN_LIMPIAR_TEXTO(@apellidos);
    SET @telefono  = REPLACE(dbo.FN_LIMPIAR_TEXTO(@telefono), ' ', '');

    IF @cedula IS NULL OR LEN(@cedula) <> 10 OR @cedula LIKE '%[^0-9]%' THROW 50112, 'La cédula debe tener 10 dígitos numéricos.', 1;
    IF @nombres IS NULL OR @apellidos IS NULL THROW 50113, 'Los nombres y apellidos son obligatorios.', 1;
    IF @telefono IS NULL OR @telefono LIKE '%[^0-9+]%' THROW 50105, 'Ingrese un teléfono válido (solo números).', 1;
    IF @fecha_ingreso IS NULL OR @fecha_ingreso > CAST(GETDATE() AS DATE) THROW 50114, 'La fecha de ingreso no puede ser futura.', 1;
    IF EXISTS (SELECT 1 FROM MAE_EMPLEADO WHERE cedula = @cedula AND (@id_empleado IS NULL OR id_empleado <> @id_empleado))
        THROW 50115, 'Ya existe un empleado con esa cédula.', 1;

    IF @id_empleado IS NULL
    BEGIN
        INSERT INTO MAE_EMPLEADO (id_cargo, id_sucursal, cedula, nombres, apellidos, telefono, fecha_ingreso)
        VALUES (@id_cargo, @id_sucursal, @cedula, @nombres, @apellidos, @telefono, @fecha_ingreso);
        SELECT CAST(SCOPE_IDENTITY() AS INT) AS id_empleado, 'Empleado registrado correctamente.' AS mensaje;
    END
    ELSE
    BEGIN
        UPDATE MAE_EMPLEADO
           SET id_cargo = @id_cargo, id_sucursal = @id_sucursal, cedula = @cedula, nombres = @nombres,
               apellidos = @apellidos, telefono = @telefono, fecha_ingreso = @fecha_ingreso, activo = 1
         WHERE id_empleado = @id_empleado;
        IF @@ROWCOUNT = 0 THROW 50116, 'El empleado no existe.', 1;
        SELECT @id_empleado AS id_empleado, 'Empleado actualizado correctamente.' AS mensaje;
    END;
END;
GO

CREATE PROCEDURE SP_EMPLEADO_ELIMINAR
    @id_empleado INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM MAE_EMPLEADO WHERE id_empleado = @id_empleado)
        THROW 50116, 'El empleado no existe.', 1;
    IF EXISTS (SELECT 1 FROM TRX_HISTORIAL_ESTADO WHERE id_empleado = @id_empleado)
       OR EXISTS (SELECT 1 FROM TRX_TRASLADO WHERE id_empleado_conductor = @id_empleado)
       OR EXISTS (SELECT 1 FROM TRX_NOVEDAD WHERE id_empleado = @id_empleado)
    BEGIN
        UPDATE MAE_EMPLEADO SET activo = 0 WHERE id_empleado = @id_empleado;
        SELECT 'El empleado tiene operaciones registradas: se dio de baja para conservar el historial.' AS mensaje;
    END
    ELSE
    BEGIN
        DELETE FROM MAE_EMPLEADO WHERE id_empleado = @id_empleado;
        SELECT 'Empleado eliminado correctamente.' AS mensaje;
    END;
END;
GO

CREATE PROCEDURE SP_EMPLEADO_LISTAR
    @buscar VARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @buscar = dbo.FN_LIMPIAR_TEXTO(@buscar);
    SELECT em.id_empleado, em.id_cargo, c.nombre AS cargo, em.id_sucursal, s.nombre AS sucursal, em.cedula,
           em.nombres, em.apellidos, em.telefono, em.fecha_ingreso,
           CASE em.activo WHEN 1 THEN 'Activo' ELSE 'De baja' END AS estado
    FROM MAE_EMPLEADO em
    INNER JOIN PAR_CARGO c    ON c.id_cargo = em.id_cargo
    INNER JOIN MAE_SUCURSAL s ON s.id_sucursal = em.id_sucursal
    WHERE @buscar IS NULL OR em.cedula LIKE '%' + @buscar + '%'
       OR em.nombres LIKE '%' + @buscar + '%' OR em.apellidos LIKE '%' + @buscar + '%'
    ORDER BY em.apellidos, em.nombres;
END;
GO

/* ---------- 6.6 Tarifas ---------- */
CREATE PROCEDURE SP_TARIFA_GUARDAR
    @id_ciudad_origen  INT,
    @id_ciudad_destino INT,
    @id_tipo_servicio  INT,
    @peso_min_kg       DECIMAL(8,2),
    @peso_max_kg       DECIMAL(8,2),
    @precio_base       DECIMAL(10,2),
    @vigente_desde     DATE
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    -- una tarifa nueva cierra automáticamente la vigencia de la anterior del mismo rango
    BEGIN TRANSACTION;
        UPDATE MAE_TARIFA
           SET vigente_hasta = DATEADD(DAY, -1, @vigente_desde)
         WHERE id_ciudad_origen = @id_ciudad_origen AND id_ciudad_destino = @id_ciudad_destino
           AND id_tipo_servicio = @id_tipo_servicio
           AND peso_min_kg = @peso_min_kg AND peso_max_kg = @peso_max_kg
           AND vigente_hasta IS NULL AND vigente_desde < @vigente_desde;

        INSERT INTO MAE_TARIFA (id_ciudad_origen, id_ciudad_destino, id_tipo_servicio, peso_min_kg, peso_max_kg,
                                precio_base, vigente_desde)
        VALUES (@id_ciudad_origen, @id_ciudad_destino, @id_tipo_servicio, @peso_min_kg, @peso_max_kg,
                @precio_base, @vigente_desde);
    COMMIT TRANSACTION;
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS id_tarifa, 'Tarifa registrada correctamente.' AS mensaje;
END;
GO

CREATE PROCEDURE SP_TARIFA_ELIMINAR
    @id_tarifa INT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM TRX_ENVIO WHERE id_tarifa = @id_tarifa)
        THROW 50117, 'No se puede eliminar: la tarifa ya se usó en envíos. Solo puede cerrarse su vigencia.', 1;
    DELETE FROM MAE_TARIFA WHERE id_tarifa = @id_tarifa;
    IF @@ROWCOUNT = 0 THROW 50118, 'La tarifa no existe.', 1;
    SELECT 'Tarifa eliminada correctamente.' AS mensaje;
END;
GO

CREATE PROCEDURE SP_TARIFA_CERRAR_VIGENCIA
    @id_tarifa     INT,
    @vigente_hasta DATE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE MAE_TARIFA SET vigente_hasta = @vigente_hasta WHERE id_tarifa = @id_tarifa;
    IF @@ROWCOUNT = 0 THROW 50118, 'La tarifa no existe.', 1;
    SELECT 'Vigencia de la tarifa cerrada correctamente.' AS mensaje;
END;
GO

CREATE PROCEDURE SP_TARIFA_LISTAR
    @id_ciudad_origen INT = NULL,
    @solo_vigentes    BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SELECT t.id_tarifa, co.nombre AS origen, cd.nombre AS destino, ts.nombre AS modalidad,
           t.peso_min_kg, t.peso_max_kg, t.precio_base, t.vigente_desde, t.vigente_hasta,
           (SELECT COUNT(*) FROM TRX_ENVIO e WHERE e.id_tarifa = t.id_tarifa) AS envios
    FROM MAE_TARIFA t
    INNER JOIN PAR_CIUDAD co        ON co.id_ciudad = t.id_ciudad_origen
    INNER JOIN PAR_CIUDAD cd        ON cd.id_ciudad = t.id_ciudad_destino
    INNER JOIN PAR_TIPO_SERVICIO ts ON ts.id_tipo_servicio = t.id_tipo_servicio
    WHERE (@id_ciudad_origen IS NULL OR t.id_ciudad_origen = @id_ciudad_origen)
      AND (@solo_vigentes = 0 OR t.vigente_hasta IS NULL OR t.vigente_hasta >= CAST(GETDATE() AS DATE))
    ORDER BY co.nombre, cd.nombre, t.id_tipo_servicio, t.peso_min_kg, t.vigente_desde;
END;
GO

/* ---------- 6.7 Direcciones (evita duplicados) ---------- */
CREATE PROCEDURE SP_DIRECCION_OBTENER_O_CREAR
    @id_ciudad        INT,
    @calle_principal  VARCHAR(100),
    @calle_secundaria VARCHAR(100) = NULL,
    @numeracion       VARCHAR(20) = NULL,
    @referencia       VARCHAR(200) = NULL,
    @id_direccion     INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @id_direccion     = NULL;
    SET @calle_principal  = dbo.FN_LIMPIAR_TEXTO(@calle_principal);
    SET @calle_secundaria = dbo.FN_LIMPIAR_TEXTO(@calle_secundaria);
    SET @numeracion       = UPPER(dbo.FN_LIMPIAR_TEXTO(@numeracion));
    SET @referencia       = dbo.FN_LIMPIAR_TEXTO(@referencia);
    IF @id_ciudad IS NULL OR @calle_principal IS NULL
        THROW 50119, 'La ciudad y la calle principal de la dirección son obligatorias.', 1;

    -- si la dirección ya existe se reutiliza, en lugar de duplicarla
    SELECT @id_direccion = id_direccion
      FROM MAE_DIRECCION
     WHERE id_ciudad = @id_ciudad AND calle_principal = @calle_principal
       AND ISNULL(calle_secundaria, '') = ISNULL(@calle_secundaria, '')
       AND ISNULL(numeracion, '') = ISNULL(@numeracion, '');

    IF @id_direccion IS NULL
    BEGIN
        INSERT INTO MAE_DIRECCION (id_ciudad, calle_principal, calle_secundaria, numeracion, referencia)
        VALUES (@id_ciudad, @calle_principal, @calle_secundaria, @numeracion, @referencia);
        SET @id_direccion = CAST(SCOPE_IDENTITY() AS INT);
    END;
END;
GO

/* ---------- 6.8 Envíos ---------- */
-- Registra un envío completo en una sola transacción: direcciones, paquetes, servicios
-- adicionales, tarifa vigente, número de guía y primer estado (SOLICITADO)
CREATE PROCEDURE SP_ENVIO_REGISTRAR
    @id_cliente          INT,
    @id_destinatario     INT,
    @id_ciudad_origen    INT,
    @origen_principal    VARCHAR(100),
    @origen_secundaria   VARCHAR(100) = NULL,
    @origen_numeracion   VARCHAR(20) = NULL,
    @id_ciudad_destino   INT,
    @destino_principal   VARCHAR(100),
    @destino_secundaria  VARCHAR(100) = NULL,
    @destino_numeracion  VARCHAR(20) = NULL,
    @id_tipo_servicio    INT,
    @paquetes            NVARCHAR(MAX),          -- JSON con los paquetes
    @servicios           NVARCHAR(MAX) = NULL,   -- JSON con los id de servicios adicionales
    @id_empleado         INT,
    @id_sucursal         INT,
    @observaciones       VARCHAR(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @id_origen INT, @id_destino INT, @peso DECIMAL(8,2), @id_tarifa INT, @horas INT,
            @id_envio INT, @guia VARCHAR(20), @ahora DATETIME2(0) = SYSDATETIME();

    IF NOT EXISTS (SELECT 1 FROM MAE_CLIENTE WHERE id_cliente = @id_cliente AND activo = 1)
        THROW 50120, 'Seleccione un cliente activo.', 1;
    IF NOT EXISTS (SELECT 1 FROM MAE_DESTINATARIO WHERE id_destinatario = @id_destinatario)
        THROW 50121, 'Seleccione un destinatario.', 1;
    IF @paquetes IS NULL OR ISJSON(@paquetes) = 0 OR NOT EXISTS (SELECT 1 FROM OPENJSON(@paquetes))
        THROW 50122, 'Agregue al menos un paquete o documento al envío.', 1;

    SELECT @peso = SUM(peso_kg)
      FROM OPENJSON(@paquetes) WITH (peso_kg DECIMAL(8,2) '$.peso_kg');
    IF @peso IS NULL OR @peso <= 0 THROW 50123, 'El peso de los paquetes debe ser mayor que cero.', 1;

    SET @id_tarifa = dbo.FN_TARIFA_VIGENTE(@id_ciudad_origen, @id_ciudad_destino, @id_tipo_servicio,
                                           @peso, CAST(@ahora AS DATE));
    IF @id_tarifa IS NULL
        THROW 50124, 'No existe una tarifa vigente para ese trayecto, modalidad y peso.', 1;
    SELECT @horas = tiempo_entrega_horas FROM PAR_TIPO_SERVICIO WHERE id_tipo_servicio = @id_tipo_servicio;

    BEGIN TRANSACTION;
        EXEC SP_DIRECCION_OBTENER_O_CREAR @id_ciudad_origen, @origen_principal, @origen_secundaria,
             @origen_numeracion, NULL, @id_origen OUTPUT;
        EXEC SP_DIRECCION_OBTENER_O_CREAR @id_ciudad_destino, @destino_principal, @destino_secundaria,
             @destino_numeracion, NULL, @id_destino OUTPUT;
        IF @id_origen = @id_destino
            THROW 50125, 'La dirección de origen y la de destino deben ser distintas.', 1;

        -- número de guía estándar: G3-AAAAMMDD-NNNN
        SELECT @guia = 'G3-' + FORMAT(@ahora, 'yyyyMMdd') + '-'
                     + RIGHT('0000' + CAST(COUNT(*) + 1 AS VARCHAR(4)), 4)
          FROM TRX_ENVIO WHERE numero_guia LIKE 'G3-' + FORMAT(@ahora, 'yyyyMMdd') + '-%';

        INSERT INTO TRX_ENVIO (numero_guia, id_cliente, id_destinatario, id_direccion_origen, id_direccion_destino,
                               id_tarifa, fecha_estimada_entrega, observaciones)
        VALUES (@guia, @id_cliente, @id_destinatario, @id_origen, @id_destino, @id_tarifa,
                CAST(DATEADD(HOUR, @horas, @ahora) AS DATE), dbo.FN_LIMPIAR_TEXTO(@observaciones));
        SET @id_envio = CAST(SCOPE_IDENTITY() AS INT);

        INSERT INTO TRX_PAQUETE (id_envio, id_tipo_elemento, descripcion_contenido, peso_kg, largo_cm, ancho_cm,
                                 alto_cm, es_fragil, valor_declarado)
        SELECT @id_envio, id_tipo_elemento, dbo.FN_LIMPIAR_TEXTO(descripcion), peso_kg, largo_cm, ancho_cm,
               alto_cm, ISNULL(es_fragil, 0), ISNULL(valor_declarado, 0)
        FROM OPENJSON(@paquetes) WITH (id_tipo_elemento INT '$.id_tipo_elemento', descripcion VARCHAR(200) '$.descripcion',
                                       peso_kg DECIMAL(8,2) '$.peso_kg', largo_cm DECIMAL(6,2) '$.largo_cm',
                                       ancho_cm DECIMAL(6,2) '$.ancho_cm', alto_cm DECIMAL(6,2) '$.alto_cm',
                                       es_fragil BIT '$.es_fragil', valor_declarado DECIMAL(10,2) '$.valor_declarado');

        IF @servicios IS NOT NULL AND ISJSON(@servicios) = 1
            INSERT INTO TRX_ENVIO_SERVICIO_ADICIONAL (id_envio, id_servicio_adicional, valor_aplicado)
            SELECT @id_envio, sa.id_servicio_adicional, sa.valor_referencia
            FROM PAR_SERVICIO_ADICIONAL sa
            WHERE sa.id_servicio_adicional IN (SELECT CAST(value AS INT) FROM OPENJSON(@servicios));

        INSERT INTO TRX_HISTORIAL_ESTADO (id_envio, id_estado, id_sucursal, id_empleado, fecha_hora, observacion)
        SELECT @id_envio, id_estado, @id_sucursal, @id_empleado, @ahora, 'Solicitud registrada'
        FROM PAR_ESTADO_ENVIO WHERE nombre = 'SOLICITADO';
    COMMIT TRANSACTION;

    SELECT @id_envio AS id_envio, @guia AS numero_guia, dbo.FN_VALOR_TOTAL_ENVIO(@id_envio) AS valor_total,
           'Envío registrado con la guía ' + @guia + '.' AS mensaje;
END;
GO

-- Actualiza los datos editables de un envío que aún no está cerrado
CREATE PROCEDURE SP_ENVIO_ACTUALIZAR
    @id_envio               INT,
    @id_destinatario        INT,
    @fecha_estimada_entrega DATE,
    @observaciones          VARCHAR(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM VW_ENVIO_ESTADO_ACTUAL WHERE id_envio = @id_envio AND es_final = 1)
        THROW 50126, 'El envío está cerrado (entregado, devuelto o cancelado) y no se puede modificar.', 1;
    IF EXISTS (SELECT 1 FROM VW_ENVIO_ESTADO_ACTUAL WHERE id_envio = @id_envio AND fecha_registro > @fecha_estimada_entrega)
        THROW 50127, 'La fecha estimada de entrega no puede ser anterior al registro del envío.', 1;
    UPDATE TRX_ENVIO
       SET id_destinatario = @id_destinatario, fecha_estimada_entrega = @fecha_estimada_entrega,
           observaciones = dbo.FN_LIMPIAR_TEXTO(@observaciones)
     WHERE id_envio = @id_envio;
    IF @@ROWCOUNT = 0 THROW 50128, 'El envío no existe.', 1;
    SELECT 'Envío actualizado correctamente.' AS mensaje;
END;
GO

CREATE PROCEDURE SP_ENVIO_LISTAR
    @buscar VARCHAR(100) = NULL,
    @estado VARCHAR(30) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @buscar = dbo.FN_LIMPIAR_TEXTO(@buscar);
    SET @estado = dbo.FN_LIMPIAR_TEXTO(@estado);
    SELECT id_envio, numero_guia, cliente, destinatario, ciudad_origen, ciudad_destino, modalidad,
           peso_total_kg, valor_total, valor_pagado, saldo, estado_actual, fecha_registro,
           fecha_estimada_entrega, observaciones
    FROM VW_ENVIO_RESUMEN
    WHERE (@buscar IS NULL OR numero_guia LIKE '%' + @buscar + '%' OR cliente LIKE '%' + @buscar + '%'
           OR destinatario LIKE '%' + @buscar + '%')
      AND (@estado IS NULL OR estado_actual = @estado)
    ORDER BY fecha_registro DESC;
END;
GO

CREATE PROCEDURE SP_ENVIO_DETALLE
    @id_envio INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.id_paquete, te.nombre AS tipo, p.descripcion_contenido, p.peso_kg, p.largo_cm, p.ancho_cm, p.alto_cm,
           CASE p.es_fragil WHEN 1 THEN 'Sí' ELSE 'No' END AS fragil, p.valor_declarado
    FROM TRX_PAQUETE p INNER JOIN PAR_TIPO_ELEMENTO te ON te.id_tipo_elemento = p.id_tipo_elemento
    WHERE p.id_envio = @id_envio;
END;
GO

-- Registra un cambio de estado; si es ENTREGADO, registra también la constancia
CREATE PROCEDURE SP_ENVIO_CAMBIAR_ESTADO
    @id_envio                INT,
    @id_estado               INT,
    @id_empleado             INT,
    @id_sucursal             INT = NULL,
    @observacion             VARCHAR(300) = NULL,
    @nombre_receptor         VARCHAR(120) = NULL,
    @identificacion_receptor VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @estado VARCHAR(30) = (SELECT nombre FROM PAR_ESTADO_ENVIO WHERE id_estado = @id_estado);
    SET @nombre_receptor         = dbo.FN_LIMPIAR_TEXTO(@nombre_receptor);
    SET @identificacion_receptor = UPPER(dbo.FN_LIMPIAR_TEXTO(@identificacion_receptor));
    IF @estado IS NULL THROW 50129, 'Seleccione un estado válido.', 1;
    IF @estado = 'ENTREGADO' AND (@nombre_receptor IS NULL OR @identificacion_receptor IS NULL)
        THROW 50130, 'Para registrar la entrega indique el nombre y la identificación de quien recibe.', 1;

    BEGIN TRANSACTION;
        INSERT INTO TRX_HISTORIAL_ESTADO (id_envio, id_estado, id_sucursal, id_empleado, fecha_hora, observacion)
        VALUES (@id_envio, @id_estado, @id_sucursal, @id_empleado, SYSDATETIME(), dbo.FN_LIMPIAR_TEXTO(@observacion));
        IF @estado = 'ENTREGADO'
            INSERT INTO TRX_CONSTANCIA_ENTREGA (id_historial, nombre_receptor, identificacion_receptor)
            VALUES (CAST(SCOPE_IDENTITY() AS INT), @nombre_receptor, @identificacion_receptor);
    COMMIT TRANSACTION;
    SELECT 'Estado ' + @estado + ' registrado correctamente.' AS mensaje;
END;
GO

/* ---------- 6.9 Pagos y novedades ---------- */
CREATE PROCEDURE SP_PAGO_REGISTRAR
    @id_envio       INT,
    @id_metodo_pago INT,
    @monto          DECIMAL(10,2),
    @referencia     VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM VW_ENVIO_ESTADO_ACTUAL WHERE id_envio = @id_envio AND estado_actual = 'CANCELADO')
        THROW 50131, 'No se registran pagos de un envío cancelado.', 1;
    INSERT INTO TRX_PAGO (id_envio, id_metodo_pago, monto, fecha_hora_pago, referencia)
    VALUES (@id_envio, @id_metodo_pago, @monto, SYSDATETIME(), UPPER(dbo.FN_LIMPIAR_TEXTO(@referencia)));
    SELECT 'Pago registrado. Saldo pendiente: $' + CAST(saldo AS VARCHAR(12)) AS mensaje
    FROM VW_ENVIO_RESUMEN WHERE id_envio = @id_envio;
END;
GO

CREATE PROCEDURE SP_PAGO_LISTAR
    @id_envio INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.id_pago, m.nombre AS metodo, p.monto, p.fecha_hora_pago, p.referencia
    FROM TRX_PAGO p INNER JOIN PAR_METODO_PAGO m ON m.id_metodo_pago = p.id_metodo_pago
    WHERE p.id_envio = @id_envio
    ORDER BY p.fecha_hora_pago;
END;
GO

CREATE PROCEDURE SP_NOVEDAD_REGISTRAR
    @id_envio        INT,
    @id_tipo_novedad INT,
    @id_empleado     INT,
    @descripcion     VARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    SET @descripcion = dbo.FN_LIMPIAR_TEXTO(@descripcion);
    IF @descripcion IS NULL THROW 50132, 'Describa la novedad.', 1;
    INSERT INTO TRX_NOVEDAD (id_envio, id_tipo_novedad, id_empleado, fecha_hora_registro, descripcion)
    VALUES (@id_envio, @id_tipo_novedad, @id_empleado, SYSDATETIME(), @descripcion);
    SELECT 'Novedad registrada correctamente.' AS mensaje;
END;
GO

CREATE PROCEDURE SP_NOVEDAD_RESOLVER
    @id_novedad    INT,
    @accion_tomada VARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    SET @accion_tomada = dbo.FN_LIMPIAR_TEXTO(@accion_tomada);
    IF @accion_tomada IS NULL THROW 50133, 'Indique la acción tomada para resolver la novedad.', 1;
    UPDATE TRX_NOVEDAD SET fecha_hora_resolucion = SYSDATETIME(), accion_tomada = @accion_tomada
     WHERE id_novedad = @id_novedad AND fecha_hora_resolucion IS NULL;
    IF @@ROWCOUNT = 0 THROW 50134, 'La novedad no existe o ya fue resuelta.', 1;
    SELECT 'Novedad resuelta correctamente.' AS mensaje;
END;
GO

CREATE PROCEDURE SP_NOVEDAD_LISTAR
    @id_envio INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT n.id_novedad, tn.nombre AS tipo, n.descripcion,
           FORMAT(n.fecha_hora_registro, 'dd/MM/yyyy HH:mm') AS registrada,
           CASE WHEN n.fecha_hora_resolucion IS NULL THEN 'Abierta' ELSE 'Resuelta' END AS situacion,
           ISNULL(n.accion_tomada, '') AS accion_tomada
    FROM TRX_NOVEDAD n INNER JOIN PAR_TIPO_NOVEDAD tn ON tn.id_tipo_novedad = n.id_tipo_novedad
    WHERE n.id_envio = @id_envio
    ORDER BY n.fecha_hora_registro;
END;
GO

/* =====================================================================
   7. CONSULTAS DEL MODELO DE NEGOCIO (procedimientos con parámetros)
   ===================================================================== */

-- Q1. Trazabilidad completa de un envío por su número de guía
CREATE PROCEDURE SP_CONSULTA_TRAZABILIDAD
    @numero_guia VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SET @numero_guia = UPPER(dbo.FN_LIMPIAR_TEXTO(@numero_guia));
    SELECT FORMAT(x.fecha_hora, 'dd/MM/yyyy HH:mm') AS fecha_hora, x.evento, x.detalle, x.lugar, x.responsable
    FROM (
        SELECT h.fecha_hora, 'Estado: ' + es.nombre AS evento,
               ISNULL(h.observacion, '') + ISNULL(' | Recibió: ' + ce.nombre_receptor + ' (' + ce.identificacion_receptor + ')', '') AS detalle,
               ISNULL(s.nombre, 'Fuera de sucursal') AS lugar, em.apellidos + ' ' + em.nombres AS responsable
        FROM TRX_ENVIO e
        INNER JOIN TRX_HISTORIAL_ESTADO h ON h.id_envio = e.id_envio
        INNER JOIN PAR_ESTADO_ENVIO es    ON es.id_estado = h.id_estado
        INNER JOIN MAE_EMPLEADO em        ON em.id_empleado = h.id_empleado
        LEFT  JOIN MAE_SUCURSAL s         ON s.id_sucursal = h.id_sucursal
        LEFT  JOIN TRX_CONSTANCIA_ENTREGA ce ON ce.id_historial = h.id_historial
        WHERE e.numero_guia = @numero_guia
        UNION ALL
        SELECT te.fecha_hora_carga, 'Carga en traslado ' + CAST(t.id_traslado AS VARCHAR(10)),
               so.nombre + ' -> ' + sd.nombre + ' | Vehículo ' + v.placa,
               so.nombre, c.apellidos + ' ' + c.nombres
        FROM TRX_ENVIO e
        INNER JOIN TRX_TRASLADO_ENVIO te ON te.id_envio = e.id_envio
        INNER JOIN TRX_TRASLADO t        ON t.id_traslado = te.id_traslado
        INNER JOIN MAE_SUCURSAL so       ON so.id_sucursal = t.id_sucursal_origen
        INNER JOIN MAE_SUCURSAL sd       ON sd.id_sucursal = t.id_sucursal_destino
        INNER JOIN MAE_VEHICULO v        ON v.id_vehiculo = t.id_vehiculo
        INNER JOIN MAE_EMPLEADO c        ON c.id_empleado = t.id_empleado_conductor
        WHERE e.numero_guia = @numero_guia
        UNION ALL
        SELECT n.fecha_hora_registro, 'Novedad: ' + tn.nombre,
               n.descripcion + ISNULL(' | Resuelta: ' + n.accion_tomada, ' | ABIERTA'),
               '-', em.apellidos + ' ' + em.nombres
        FROM TRX_ENVIO e
        INNER JOIN TRX_NOVEDAD n       ON n.id_envio = e.id_envio
        INNER JOIN PAR_TIPO_NOVEDAD tn ON tn.id_tipo_novedad = n.id_tipo_novedad
        INNER JOIN MAE_EMPLEADO em     ON em.id_empleado = n.id_empleado
        WHERE e.numero_guia = @numero_guia
    ) x
    ORDER BY x.fecha_hora;
END;
GO

-- Q2. Envíos con saldo pendiente de pago (opcionalmente de un cliente)
CREATE PROCEDURE SP_CONSULTA_SALDOS_PENDIENTES
    @id_cliente INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT numero_guia, cliente, modalidad, ciudad_origen + ' -> ' + ciudad_destino AS trayecto,
           valor_total, valor_pagado, saldo, estado_actual,
           DATEDIFF(DAY, fecha_registro, SYSDATETIME()) AS dias_desde_registro
    FROM VW_ENVIO_RESUMEN
    WHERE saldo > 0 AND estado_actual <> 'CANCELADO'
      AND (@id_cliente IS NULL OR id_cliente = @id_cliente)
    ORDER BY saldo DESC;
END;
GO

-- Q3. Ingresos cobrados por modalidad de servicio y mes en un rango de fechas
CREATE PROCEDURE SP_CONSULTA_INGRESOS
    @fecha_desde DATE,
    @fecha_hasta DATE
AS
BEGIN
    SET NOCOUNT ON;
    SELECT FORMAT(p.fecha_hora_pago, 'yyyy-MM') AS mes, ts.nombre AS modalidad,
           COUNT(DISTINCT p.id_envio) AS envios_cobrados, COUNT(*) AS pagos,
           SUM(p.monto) AS total_cobrado,
           CAST(SUM(p.monto) * 100.0 / SUM(SUM(p.monto)) OVER () AS DECIMAL(5,2)) AS porcentaje
    FROM TRX_PAGO p
    INNER JOIN TRX_ENVIO e          ON e.id_envio = p.id_envio
    INNER JOIN MAE_TARIFA t         ON t.id_tarifa = e.id_tarifa
    INNER JOIN PAR_TIPO_SERVICIO ts ON ts.id_tipo_servicio = t.id_tipo_servicio
    WHERE CAST(p.fecha_hora_pago AS DATE) BETWEEN @fecha_desde AND @fecha_hasta
    GROUP BY FORMAT(p.fecha_hora_pago, 'yyyy-MM'), ts.nombre
    ORDER BY mes, total_cobrado DESC;
END;
GO

-- Q4. Desempeño de entregas por mensajero: entregas, fallidas y entregas a tiempo
CREATE PROCEDURE SP_CONSULTA_DESEMPENO_MENSAJEROS
    @fecha_desde DATE,
    @fecha_hasta DATE
AS
BEGIN
    SET NOCOUNT ON;
    SELECT em.apellidos + ' ' + em.nombres AS mensajero, s.nombre AS sucursal,
           SUM(CASE WHEN es.nombre = 'ENTREGADO' THEN 1 ELSE 0 END) AS entregas,
           SUM(CASE WHEN es.nombre = 'ENTREGA_FALLIDA' THEN 1 ELSE 0 END) AS entregas_fallidas,
           SUM(CASE WHEN es.nombre = 'ENTREGADO' AND CAST(h.fecha_hora AS DATE) <= e.fecha_estimada_entrega
                    THEN 1 ELSE 0 END) AS a_tiempo,
           CAST(100.0 * SUM(CASE WHEN es.nombre = 'ENTREGADO' AND CAST(h.fecha_hora AS DATE) <= e.fecha_estimada_entrega
                                 THEN 1 ELSE 0 END)
                / NULLIF(SUM(CASE WHEN es.nombre = 'ENTREGADO' THEN 1 ELSE 0 END), 0) AS DECIMAL(5,1)) AS porcentaje_a_tiempo
    FROM TRX_HISTORIAL_ESTADO h
    INNER JOIN PAR_ESTADO_ENVIO es ON es.id_estado = h.id_estado
    INNER JOIN TRX_ENVIO e         ON e.id_envio = h.id_envio
    INNER JOIN MAE_EMPLEADO em     ON em.id_empleado = h.id_empleado
    INNER JOIN MAE_SUCURSAL s      ON s.id_sucursal = em.id_sucursal
    WHERE es.nombre IN ('ENTREGADO', 'ENTREGA_FALLIDA')
      AND CAST(h.fecha_hora AS DATE) BETWEEN @fecha_desde AND @fecha_hasta
    GROUP BY em.apellidos, em.nombres, s.nombre
    ORDER BY entregas DESC, porcentaje_a_tiempo DESC;
END;
GO

-- Q5. Ocupación de los traslados: peso cargado frente a la capacidad del vehículo
CREATE PROCEDURE SP_CONSULTA_OCUPACION_TRASLADOS
    @fecha_desde DATE,
    @fecha_hasta DATE
AS
BEGIN
    SET NOCOUNT ON;
    SELECT t.id_traslado, FORMAT(t.fecha_hora_salida, 'dd/MM/yyyy HH:mm') AS salida,
           so.nombre + ' -> ' + sd.nombre AS ruta, v.placa, tv.nombre AS tipo_vehiculo,
           c.apellidos + ' ' + c.nombres AS conductor,
           COUNT(DISTINCT te.id_envio) AS envios,
           ISNULL(SUM(p.peso_kg), 0) AS peso_cargado_kg, tv.capacidad_max_kg,
           CAST(100.0 * ISNULL(SUM(p.peso_kg), 0) / tv.capacidad_max_kg AS DECIMAL(5,2)) AS porcentaje_ocupacion,
           CASE WHEN t.fecha_hora_llegada IS NULL THEN 'En curso' ELSE 'Finalizado' END AS estado
    FROM TRX_TRASLADO t
    INNER JOIN MAE_SUCURSAL so      ON so.id_sucursal = t.id_sucursal_origen
    INNER JOIN MAE_SUCURSAL sd      ON sd.id_sucursal = t.id_sucursal_destino
    INNER JOIN MAE_VEHICULO v       ON v.id_vehiculo = t.id_vehiculo
    INNER JOIN PAR_TIPO_VEHICULO tv ON tv.id_tipo_vehiculo = v.id_tipo_vehiculo
    INNER JOIN MAE_EMPLEADO c       ON c.id_empleado = t.id_empleado_conductor
    LEFT  JOIN TRX_TRASLADO_ENVIO te ON te.id_traslado = t.id_traslado
    LEFT  JOIN TRX_PAQUETE p        ON p.id_envio = te.id_envio
    WHERE CAST(t.fecha_hora_salida AS DATE) BETWEEN @fecha_desde AND @fecha_hasta
    GROUP BY t.id_traslado, t.fecha_hora_salida, t.fecha_hora_llegada, so.nombre, sd.nombre, v.placa,
             tv.nombre, tv.capacidad_max_kg, c.apellidos, c.nombres
    ORDER BY t.fecha_hora_salida;
END;
GO

-- Q6. Novedades abiertas o resueltas, con los días que tardaron o llevan abiertas
CREATE PROCEDURE SP_CONSULTA_NOVEDADES
    @solo_abiertas BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SELECT e.numero_guia, tn.nombre AS tipo_novedad, n.descripcion,
           FORMAT(n.fecha_hora_registro, 'dd/MM/yyyy HH:mm') AS registrada,
           CASE WHEN n.fecha_hora_resolucion IS NULL THEN 'Abierta' ELSE 'Resuelta' END AS situacion,
           DATEDIFF(HOUR, n.fecha_hora_registro, ISNULL(n.fecha_hora_resolucion, SYSDATETIME())) AS horas,
           ISNULL(n.accion_tomada, '') AS accion_tomada, em.apellidos + ' ' + em.nombres AS registrada_por,
           ea.estado_actual
    FROM TRX_NOVEDAD n
    INNER JOIN TRX_ENVIO e             ON e.id_envio = n.id_envio
    INNER JOIN PAR_TIPO_NOVEDAD tn     ON tn.id_tipo_novedad = n.id_tipo_novedad
    INNER JOIN MAE_EMPLEADO em         ON em.id_empleado = n.id_empleado
    INNER JOIN VW_ENVIO_ESTADO_ACTUAL ea ON ea.id_envio = e.id_envio
    WHERE @solo_abiertas = 0 OR n.fecha_hora_resolucion IS NULL
    ORDER BY n.fecha_hora_registro DESC;
END;
GO

/* =====================================================================
   8. DATOS DE PRUEBA
   ===================================================================== */
INSERT INTO PAR_PROVINCIA (nombre) VALUES ('Guayas'), ('Pichincha'), ('Azuay');
INSERT INTO PAR_CIUDAD (id_provincia, nombre) VALUES
(1, 'Guayaquil'), (1, 'Milagro'), (2, 'Quito'), (3, 'Cuenca');
INSERT INTO PAR_TIPO_SUCURSAL (nombre, descripcion) VALUES
('Agencia', 'Atiende al público, recibe y entrega envíos'),
('Centro de distribución', 'Clasifica y despacha envíos hacia otras ciudades');
INSERT INTO PAR_TIPO_IDENTIFICACION (nombre, longitud) VALUES
('Cédula', 10), ('RUC', 13), ('Pasaporte', NULL);
INSERT INTO PAR_CARGO (nombre, descripcion) VALUES
('Operador', 'Registra solicitudes, cobros y recepciones en sucursal'),
('Mensajero', 'Recolecta y entrega envíos'),
('Conductor', 'Realiza traslados entre sucursales'),
('Clasificador', 'Clasifica los envíos en el centro de distribución'),
('Supervisor', 'Supervisa la operación y resuelve novedades');
INSERT INTO PAR_TIPO_VEHICULO (nombre, capacidad_max_kg) VALUES
('Motocicleta', 30), ('Furgoneta', 800), ('Camión', 3500);
INSERT INTO PAR_TIPO_SERVICIO (nombre, descripcion, tiempo_entrega_horas) VALUES
('Express', 'Entrega en 24 horas', 24), ('Estándar', 'Entrega en 48 horas', 48), ('Económico', 'Entrega en 96 horas', 96);
INSERT INTO PAR_SERVICIO_ADICIONAL (nombre, descripcion, valor_referencia) VALUES
('Seguro', 'Cubre el valor declarado ante pérdida o daño', 5.00),
('Acuse de recibo', 'Devuelve al cliente la constancia firmada', 2.00),
('Embalaje especial', 'Protección adicional para objetos delicados', 3.50);
INSERT INTO PAR_METODO_PAGO (nombre) VALUES ('Efectivo'), ('Tarjeta'), ('Transferencia');
INSERT INTO PAR_ESTADO_ENVIO (nombre, descripcion, es_final) VALUES
('SOLICITADO', 'Solicitud registrada', 0),                               -- 1
('RECOLECTADO', 'Envío retirado en el origen o recibido en agencia', 0), -- 2
('EN_CLASIFICACION', 'Envío en clasificación en la sucursal', 0),        -- 3
('EN_TRANSITO', 'Envío viajando entre sucursales', 0),                   -- 4
('EN_SUCURSAL_DESTINO', 'Envío recibido en la sucursal de destino', 0),  -- 5
('EN_REPARTO', 'Envío en manos del mensajero para entrega', 0),          -- 6
('ENTREGADO', 'Envío entregado al destinatario', 1),                     -- 7
('ENTREGA_FALLIDA', 'No se pudo entregar el envío', 0),                  -- 8
('DEVUELTO', 'Envío devuelto al remitente', 1),                          -- 9
('CANCELADO', 'Solicitud cancelada antes de la recolección', 1);         -- 10
INSERT INTO PAR_TIPO_NOVEDAD (nombre) VALUES
('Dirección incorrecta'), ('Destinatario ausente'), ('Paquete dañado'), ('Retraso');
INSERT INTO PAR_TIPO_ELEMENTO (nombre, requiere_dimensiones) VALUES
('Documento', 0), ('Paquete pequeño', 1), ('Paquete mediano', 1), ('Paquete grande', 1);

INSERT INTO MAE_DIRECCION (id_ciudad, calle_principal, calle_secundaria, numeracion, referencia) VALUES
(1, 'Av. 9 de Octubre', 'Pedro Carbo', '412', 'Frente al parque Centenario'),         -- 1
(2, 'Av. 17 de Septiembre', 'Juan Montalvo', '210', NULL),                            -- 2
(3, 'Av. Amazonas', 'Naciones Unidas', 'N34-120', 'Edificio Torre Azul'),            -- 3
(4, 'Av. Remigio Crespo', 'Lorenzo Piedra', '5-32', NULL),                            -- 4
(1, 'Av. Francisco de Orellana', 'Justino Cornejo', '112', 'Edificio Las Cámaras'),  -- 5
(1, 'Calle Loja', 'Rumichaca', '905', NULL),                                          -- 6
(2, 'Calle García Moreno', 'Av. Chirijos', '318', NULL),                              -- 7
(2, 'Av. Cristóbal Colón', '10 de Agosto', '45', 'Junto a la farmacia'),             -- 8
(3, 'Av. 6 de Diciembre', 'Colón', 'N22-15', NULL),                                   -- 9
(3, 'Av. Eloy Alfaro', 'Portugal', 'E10-44', 'Oficina 302'),                          -- 10
(4, 'Calle Larga', 'Hermano Miguel', '7-80', NULL),                                   -- 11
(4, 'Av. Ordóñez Lasso', 'Los Cerezos', '2-15', NULL),                                -- 12
(1, 'Av. del Bombero', 'Leopoldo Carrera', 'KM 6.5', 'Bodega 4'),                     -- 13
(3, 'Av. República', 'Diego de Almagro', 'E7-58', NULL);                              -- 14

INSERT INTO MAE_SUCURSAL (id_direccion, id_tipo_sucursal, nombre, telefono) VALUES
(1, 2, 'Centro de distribución Guayaquil', '042345678'),   -- 1
(2, 1, 'Agencia Milagro', '042970123'),                    -- 2
(3, 2, 'Centro de distribución Quito', '022456789'),       -- 3
(4, 1, 'Agencia Cuenca', '072812345');                     -- 4

INSERT INTO MAE_EMPLEADO (id_cargo, id_sucursal, cedula, nombres, apellidos, telefono, fecha_ingreso) VALUES
(1, 1, '0921345678', 'Andrea Paola', 'Vera Molina', '0991112233', '2023-02-01'),      -- 1 operador GYE
(2, 1, '0932456789', 'Kevin Andrés', 'Mora Reyes', '0982223344', '2023-05-15'),       -- 2 mensajero GYE
(3, 1, '0943567890', 'Luis Fernando', 'Torres Castro', '0973334455', '2022-08-10'),   -- 3 conductor
(3, 1, '0954678901', 'Pedro José', 'Salazar Ruiz', '0964445566', '2024-01-20'),       -- 4 conductor
(4, 1, '0965789012', 'Carla María', 'Ruiz Peña', '0955556677', '2023-11-03'),         -- 5 clasificador GYE
(1, 2, '0976890123', 'Jessica Elena', 'León Bravo', '0946667788', '2024-03-12'),      -- 6 operadora Milagro
(2, 2, '0987901234', 'Bryan Steven', 'Cedeño Vélez', '0937778899', '2024-06-01'),     -- 7 mensajero Milagro
(1, 3, '1712345670', 'Daniela Sofía', 'Paz Herrera', '0928889900', '2022-10-05'),     -- 8 operadora Quito
(2, 3, '1723456781', 'Marco Antonio', 'Chávez Ortiz', '0919990011', '2023-01-16'),    -- 9 mensajero Quito
(1, 4, '0102345678', 'Sofía Alejandra', 'Ortega Mena', '0991231234', '2023-07-24'),   -- 10 operadora Cuenca
(2, 4, '0113456789', 'Diego Sebastián', 'Castro Luna', '0982342345', '2024-02-05'),   -- 11 mensajero Cuenca
(5, 1, '0924567891', 'Roberto Carlos', 'Andrade Silva', '0973453456', '2021-09-01');  -- 12 supervisor

INSERT INTO MAE_VEHICULO (id_tipo_vehiculo, placa, anio_fabricacion) VALUES
(1, 'GSA-1234', 2022), (2, 'GBA-2345', 2021), (3, 'GCC-3456', 2020), (2, 'PBD-4567', 2023), (1, 'GTT-5678', 2024);

-- Tarifas: dos períodos (2025 cerrado y 2026 vigente) para cada trayecto, modalidad y rango de peso
INSERT INTO MAE_TARIFA (id_ciudad_origen, id_ciudad_destino, id_tipo_servicio, peso_min_kg, peso_max_kg,
                        precio_base, vigente_desde, vigente_hasta)
SELECT o.id_ciudad, d.id_ciudad, s.id_tipo_servicio, r.peso_min, r.peso_max,
       CAST(ROUND((CASE s.nombre WHEN 'Express' THEN 6 WHEN 'Estándar' THEN 4 ELSE 3 END
                   + CASE WHEN o.id_ciudad = d.id_ciudad THEN 0
                          WHEN o.id_provincia = d.id_provincia THEN 2 ELSE 5 END
                   + r.recargo) * per.factor, 2) AS DECIMAL(10,2)),
       per.desde, per.hasta
FROM PAR_CIUDAD o
CROSS JOIN PAR_CIUDAD d
CROSS JOIN PAR_TIPO_SERVICIO s
CROSS JOIN (VALUES (0.00, 5.00, 0), (5.00, 30.00, 4), (30.00, 200.00, 12)) r (peso_min, peso_max, recargo)
CROSS JOIN (VALUES (CAST('2025-01-01' AS DATE), CAST('2025-12-31' AS DATE), 0.90),
                   (CAST('2026-01-01' AS DATE), CAST(NULL AS DATE), 1.00)) per (desde, hasta, factor);

INSERT INTO MAE_CLIENTE (id_tipo_identificacion, identificacion, nombres_razon_social, apellidos, telefono, correo, fecha_registro) VALUES
(1, '0912345678', 'María José', 'Alvarado Ríos', '0991234567', 'mjalvarado@gmail.com', '2025-11-20'),          -- 1
(2, '0992345678001', 'Importadora del Pacífico S.A.', NULL, '042567890', 'ventas@impacifico.com', '2026-01-15'), -- 2
(1, '0923456789', 'Carlos Andrés', 'Mendoza Vera', '0982345678', 'camendoza@hotmail.com', '2026-03-02'),        -- 3
(1, '1712345678', 'Lucía Fernanda', 'Paredes Cevallos', '0973456789', 'lparedes@yahoo.com', '2026-04-10'),      -- 4
(2, '0190123456001', 'Artesanías del Austro Cía. Ltda.', NULL, '072845123', 'pedidos@artesaniasaustro.ec', '2026-05-18'), -- 5
(1, '0934567890', 'Jorge Luis', 'Bajaña Suárez', '0964567890', 'jbajana@gmail.com', '2026-06-25'),              -- 6
(3, 'P8823451', 'Anna', 'Schmidt', '0955678901', 'anna.schmidt@mail.de', '2026-09-01'),                         -- 7
(1, '0945678901', 'Valeria Fernanda', 'Sánchez Gómez', '0946789012', 'vsanchez@gmail.com', '2026-11-01');       -- 8 (sin envíos)

INSERT INTO MAE_DESTINATARIO (id_tipo_identificacion, identificacion, nombres_razon_social, apellidos, telefono, correo) VALUES
(1, '1709876543', 'Gabriel Esteban', 'Rosales Mena', '0998765432', 'grosales@gmail.com'),        -- 1
(1, '0918765432', 'Patricia Isabel', 'Loor Zambrano', '0987654321', NULL),                       -- 2
(2, '0190987654001', 'Distribuidora Austral S.A.', NULL, '072876543', 'compras@austral.ec'),     -- 3
(1, '0927654321', 'Ricardo Javier', 'Pincay Mora', '0976543210', 'rpincay@hotmail.com'),         -- 4
(1, '0936543210', 'Elena Beatriz', 'Coello Arias', '0965432109', NULL),                          -- 5
(1, '1715432109', 'Fernando Andrés', 'Yépez Ortiz', '0954321098', 'fyepez@gmail.com'),           -- 6
(1, '0954321098', 'Mónica Alexandra', 'Villacís Toro', '0943210987', NULL),                      -- 7
(1, '0943210987', 'Héctor Manuel', 'Quiñónez Ayala', '0932109876', 'hquinonez@gmail.com');       -- 8

-- Envíos: la tarifa se obtiene con la función de tarifa vigente según la fecha de registro
INSERT INTO TRX_ENVIO (numero_guia, id_cliente, id_destinatario, id_direccion_origen, id_direccion_destino,
                       id_tarifa, fecha_estimada_entrega, observaciones)
VALUES
('G3-20251215-0001', 1, 1, 5, 9,  dbo.FN_TARIFA_VIGENTE(1, 3, 1, 1.80, '2025-12-15'), '2025-12-16', NULL),                        -- 1
('G3-20261005-0001', 1, 1, 5, 9,  dbo.FN_TARIFA_VIGENTE(1, 3, 1, 2.50, '2026-10-05'), '2026-10-06', 'Contiene equipos electrónicos'), -- 2
('G3-20261012-0001', 3, 2, 7, 6,  dbo.FN_TARIFA_VIGENTE(2, 1, 2, 0.30, '2026-10-12'), '2026-10-14', NULL),                        -- 3
('G3-20261020-0001', 4, 4, 10, 5, dbo.FN_TARIFA_VIGENTE(3, 1, 1, 8.00, '2026-10-20'), '2026-10-21', 'Manipular con cuidado'),     -- 4
('G3-20261026-0001', 6, 5, 6, 13, dbo.FN_TARIFA_VIGENTE(1, 1, 2, 1.20, '2026-10-26'), '2026-10-28', NULL),                        -- 5
('G3-20261028-0001', 5, 8, 12, 13, dbo.FN_TARIFA_VIGENTE(4, 1, 2, 6.00, '2026-10-28'), '2026-10-30', 'Artesanías de cerámica'),   -- 6
('G3-20261103-0001', 1, 7, 5, 8,  dbo.FN_TARIFA_VIGENTE(1, 2, 1, 0.20, '2026-11-03'), '2026-11-04', NULL),                        -- 7
('G3-20261110-0001', 6, 2, 7, 8,  dbo.FN_TARIFA_VIGENTE(2, 2, 1, 0.40, '2026-11-10'), '2026-11-11', NULL),                        -- 8
('G3-20261116-0001', 3, 6, 8, 14, dbo.FN_TARIFA_VIGENTE(2, 3, 2, 15.00, '2026-11-16'), '2026-11-18', NULL),                       -- 9
('G3-20261117-0001', 4, 4, 14, 12, dbo.FN_TARIFA_VIGENTE(3, 4, 1, 3.00, '2026-11-17'), '2026-11-18', NULL),                       -- 10
('G3-20261118-0001', 2, 3, 13, 11, dbo.FN_TARIFA_VIGENTE(1, 4, 3, 57.00, '2026-11-18'), '2026-11-22', 'Carga voluminosa'),        -- 11
('G3-20261118-0002', 7, 3, 6, 10, dbo.FN_TARIFA_VIGENTE(1, 3, 2, 10.00, '2026-11-18'), '2026-11-20', NULL),                       -- 12
('G3-20261120-0001', 2, 1, 13, 9, dbo.FN_TARIFA_VIGENTE(1, 3, 3, 60.00, '2026-11-20'), '2026-11-24', NULL);                       -- 13

INSERT INTO TRX_PAQUETE (id_envio, id_tipo_elemento, descripcion_contenido, peso_kg, largo_cm, ancho_cm, alto_cm, es_fragil, valor_declarado) VALUES
(1, 2, 'Libros universitarios', 1.80, 30, 22, 12, 0, 80.00),
(2, 2, 'Tablet y accesorios', 2.50, 30, 20, 15, 1, 420.00),
(3, 1, 'Contrato firmado', 0.30, NULL, NULL, NULL, 0, 0.00),
(4, 3, 'Vajilla de porcelana', 8.00, 45, 35, 30, 1, 250.00),
(5, 2, 'Ropa', 1.20, 35, 25, 10, 0, 60.00),
(6, 3, 'Jarrones de cerámica', 6.00, 40, 40, 35, 1, 180.00),
(7, 1, 'Documentos notariales', 0.20, NULL, NULL, NULL, 0, 0.00),
(8, 1, 'Facturas originales', 0.40, NULL, NULL, NULL, 0, 0.00),
(9, 3, 'Repuestos de motocicleta', 15.00, 60, 40, 30, 0, 320.00),
(10, 2, 'Medicamentos', 3.00, 30, 25, 20, 1, 150.00),
(11, 4, 'Mercadería importada', 45.00, 80, 60, 50, 0, 900.00),
(11, 3, 'Repuestos electrónicos', 12.00, 50, 40, 30, 1, 300.00),
(12, 3, 'Artículos de cocina', 10.00, 50, 35, 30, 0, 140.00),
(13, 4, 'Mercadería de temporada', 60.00, 90, 60, 60, 0, 1100.00);

INSERT INTO TRX_ENVIO_SERVICIO_ADICIONAL (id_envio, id_servicio_adicional, valor_aplicado) VALUES
(2, 1, 5.00), (3, 2, 2.00), (4, 1, 5.00), (6, 1, 5.00), (9, 2, 2.00), (10, 2, 2.00),
(11, 1, 5.00), (11, 3, 3.50), (12, 1, 5.00);

-- Historial de estados (SOLICITADO=1, RECOLECTADO=2, EN_CLASIFICACION=3, EN_TRANSITO=4,
-- EN_SUCURSAL_DESTINO=5, EN_REPARTO=6, ENTREGADO=7, ENTREGA_FALLIDA=8, DEVUELTO=9, CANCELADO=10)
INSERT INTO TRX_HISTORIAL_ESTADO (id_envio, id_estado, id_sucursal, id_empleado, fecha_hora, observacion) VALUES
(1, 1, 1, 1, '2025-12-15 08:00', 'Solicitud registrada'),
(1, 2, 1, 2, '2025-12-15 10:00', NULL),
(1, 3, 1, 5, '2025-12-15 12:00', NULL),
(1, 4, 1, 3, '2025-12-15 14:00', NULL),
(1, 5, 3, 8, '2025-12-15 22:30', NULL),
(1, 6, 3, 9, '2025-12-16 09:00', NULL),
(1, 7, NULL, 9, '2025-12-16 11:30', NULL),
(2, 1, 1, 1, '2026-10-05 08:30', 'Solicitud registrada'),
(2, 2, 1, 2, '2026-10-05 10:00', NULL),
(2, 3, 1, 5, '2026-10-05 12:00', NULL),
(2, 4, 1, 3, '2026-10-05 14:00', NULL),
(2, 5, 3, 8, '2026-10-05 22:30', NULL),
(2, 6, 3, 9, '2026-10-06 09:00', NULL),
(2, 7, NULL, 9, '2026-10-06 11:00', NULL),
(3, 1, 2, 6, '2026-10-12 09:00', 'Solicitud registrada'),
(3, 2, 2, 7, '2026-10-12 11:00', NULL),
(3, 3, 2, 6, '2026-10-12 13:00', NULL),
(3, 4, 2, 4, '2026-10-12 15:00', NULL),
(3, 5, 1, 1, '2026-10-12 16:45', NULL),
(3, 6, 1, 2, '2026-10-13 09:00', NULL),
(3, 7, NULL, 2, '2026-10-13 10:30', NULL),
(4, 1, 3, 8, '2026-10-20 08:00', 'Solicitud registrada'),
(4, 2, 3, 9, '2026-10-20 10:00', NULL),
(4, 3, 3, 8, '2026-10-20 11:30', NULL),
(4, 4, 3, 4, '2026-10-20 13:00', NULL),
(4, 5, 1, 1, '2026-10-20 21:30', NULL),
(4, 6, 1, 2, '2026-10-21 09:00', NULL),
(4, 7, NULL, 2, '2026-10-21 12:00', NULL),
(5, 1, 1, 1, '2026-10-26 09:00', 'Solicitud registrada'),
(5, 2, 1, 2, '2026-10-26 11:00', NULL),
(5, 3, 1, 5, '2026-10-26 12:00', NULL),
(5, 6, 1, 2, '2026-10-26 14:00', NULL),
(5, 8, NULL, 2, '2026-10-26 16:00', 'Destinatario ausente'),
(5, 6, 1, 2, '2026-10-27 10:00', 'Segundo intento de entrega'),
(5, 7, NULL, 2, '2026-10-27 12:00', NULL),
(6, 1, 4, 10, '2026-10-28 08:00', 'Solicitud registrada'),
(6, 2, 4, 11, '2026-10-28 10:00', NULL),
(6, 3, 4, 10, '2026-10-28 11:00', NULL),
(6, 4, 4, 3, '2026-10-28 13:00', NULL),
(6, 5, 1, 1, '2026-10-28 19:30', NULL),
(6, 6, 1, 2, '2026-10-29 09:00', NULL),
(6, 8, NULL, 2, '2026-10-29 11:00', 'Dirección incorrecta'),
(6, 4, 1, 3, '2026-10-31 08:00', 'Retorno al remitente'),
(6, 9, 4, 10, '2026-10-31 15:00', 'Devuelto al cliente'),
(7, 1, 1, 1, '2026-11-03 10:00', 'Solicitud registrada'),
(7, 10, 1, 1, '2026-11-03 15:00', 'El cliente desistió del envío'),
(8, 1, 2, 6, '2026-11-10 09:00', 'Solicitud registrada'),
(8, 2, 2, 7, '2026-11-10 10:00', NULL),
(8, 6, 2, 7, '2026-11-10 11:00', NULL),
(8, 7, NULL, 7, '2026-11-10 13:00', NULL),
(9, 1, 2, 6, '2026-11-16 09:00', 'Solicitud registrada'),
(9, 2, 2, 7, '2026-11-16 11:00', NULL),
(9, 3, 2, 6, '2026-11-16 13:00', NULL),
(9, 4, 2, 4, '2026-11-16 15:00', 'Primer tramo: Milagro - Guayaquil'),
(9, 4, 1, 3, '2026-11-17 08:00', 'Segundo tramo: Guayaquil - Quito'),
(9, 5, 3, 8, '2026-11-17 16:30', NULL),
(10, 1, 3, 8, '2026-11-17 08:00', 'Solicitud registrada'),
(10, 2, 3, 9, '2026-11-17 09:30', NULL),
(10, 3, 3, 8, '2026-11-17 11:00', NULL),
(10, 4, 3, 4, '2026-11-17 13:00', NULL),
(10, 5, 4, 10, '2026-11-17 21:30', NULL),
(10, 6, 4, 11, '2026-11-18 09:00', NULL),
(11, 1, 1, 1, '2026-11-18 10:00', 'Solicitud registrada'),
(11, 2, 1, 2, '2026-11-18 15:00', NULL),
(11, 3, 1, 5, '2026-11-18 17:00', NULL),
(11, 4, 1, 3, '2026-11-19 08:00', NULL),
(12, 1, 1, 1, '2026-11-18 11:00', 'Solicitud registrada'),
(12, 2, 1, 2, '2026-11-18 16:00', NULL),
(12, 3, 1, 5, '2026-11-18 17:30', NULL),
(12, 4, 1, 4, '2026-11-19 09:00', NULL),
(13, 1, 1, 1, '2026-11-20 09:00', 'Solicitud registrada');

INSERT INTO TRX_CONSTANCIA_ENTREGA (id_historial, nombre_receptor, identificacion_receptor)
SELECT h.id_historial, v.receptor, v.identificacion
FROM (VALUES (1, 'Gabriel Rosales', '1709876543'), (2, 'Gabriel Rosales', '1709876543'),
             (3, 'Patricia Loor', '0918765432'), (4, 'Ricardo Pincay', '0927654321'),
             (5, 'Luis Coello', '0912233445'), (8, 'Patricia Loor', '0918765432')) v (id_envio, receptor, identificacion)
INNER JOIN TRX_HISTORIAL_ESTADO h ON h.id_envio = v.id_envio AND h.id_estado = 7;

INSERT INTO TRX_NOVEDAD (id_envio, id_tipo_novedad, id_empleado, fecha_hora_registro, descripcion, fecha_hora_resolucion, accion_tomada) VALUES
(5, 2, 2, '2026-10-26 16:00', 'Nadie atendió en el domicilio', '2026-10-27 09:00', 'Se coordinó una nueva entrega con el destinatario'),
(6, 1, 2, '2026-10-29 11:00', 'La numeración de la dirección no existe', '2026-10-30 10:00', 'El cliente solicitó la devolución del envío'),
(10, 4, 11, '2026-11-18 15:00', 'El vehículo de reparto sufrió una avería', NULL, NULL);

INSERT INTO TRX_TRASLADO (id_sucursal_origen, id_sucursal_destino, id_vehiculo, id_empleado_conductor, fecha_hora_salida, fecha_hora_llegada) VALUES
(1, 3, 3, 3, '2025-12-15 14:00', '2025-12-15 22:00'),   -- 1
(1, 3, 3, 3, '2026-10-05 14:00', '2026-10-05 22:00'),   -- 2
(2, 1, 2, 4, '2026-10-12 15:00', '2026-10-12 16:30'),   -- 3
(3, 1, 4, 4, '2026-10-20 13:00', '2026-10-20 21:00'),   -- 4
(4, 1, 2, 3, '2026-10-28 13:00', '2026-10-28 19:00'),   -- 5
(1, 4, 2, 3, '2026-10-31 08:00', '2026-10-31 14:00'),   -- 6
(2, 1, 2, 4, '2026-11-16 15:00', '2026-11-16 16:30'),   -- 7
(1, 3, 3, 3, '2026-11-17 08:00', '2026-11-17 16:00'),   -- 8
(3, 4, 4, 4, '2026-11-17 13:00', '2026-11-17 21:00'),   -- 9
(1, 4, 3, 3, '2026-11-19 08:00', NULL),                 -- 10 en curso
(1, 3, 2, 4, '2026-11-19 09:00', NULL);                 -- 11 en curso

INSERT INTO TRX_TRASLADO_ENVIO (id_traslado, id_envio, fecha_hora_carga, fecha_hora_descarga) VALUES
(1, 1, '2025-12-15 13:30', '2025-12-15 22:15'),
(2, 2, '2026-10-05 13:30', '2026-10-05 22:15'),
(3, 3, '2026-10-12 14:45', '2026-10-12 16:40'),
(4, 4, '2026-10-20 12:45', '2026-10-20 21:15'),
(5, 6, '2026-10-28 12:45', '2026-10-28 19:15'),
(6, 6, '2026-10-31 07:45', '2026-10-31 14:15'),
(7, 9, '2026-11-16 14:45', '2026-11-16 16:40'),
(8, 9, '2026-11-17 07:45', '2026-11-17 16:15'),
(9, 10, '2026-11-17 12:45', '2026-11-17 21:15'),
(10, 11, '2026-11-19 07:45', NULL),
(11, 12, '2026-11-19 08:45', NULL);

INSERT INTO TRX_PAGO (id_envio, id_metodo_pago, monto, fecha_hora_pago, referencia) VALUES
(1, 1, 9.90, '2025-12-15 08:05', NULL),
(2, 1, 16.00, '2026-10-05 08:35', NULL),
(3, 3, 8.00, '2026-10-12 09:05', 'TRF-88231'),
(4, 2, 10.00, '2026-10-20 08:05', 'VOU-10234'),
(4, 2, 10.00, '2026-10-21 12:05', 'VOU-10301'),
(5, 1, 4.00, '2026-10-26 09:05', NULL),
(6, 3, 18.00, '2026-10-28 08:10', 'TRF-90112'),
(8, 1, 6.00, '2026-11-10 09:05', NULL),
(9, 1, 5.00, '2026-11-16 09:05', NULL),
(10, 2, 13.00, '2026-11-17 08:05', 'VOU-11877'),
(11, 3, 15.00, '2026-11-18 10:10', 'TRF-91550'),
(12, 2, 18.00, '2026-11-18 11:05', 'VOU-11902');
GO

/* =====================================================================
   9. EJECUCIÓN DE LAS CONSULTAS DEL NEGOCIO
   ===================================================================== */
EXEC SP_CONSULTA_TRAZABILIDAD @numero_guia = 'G3-20261028-0001';
EXEC SP_CONSULTA_SALDOS_PENDIENTES;
EXEC SP_CONSULTA_INGRESOS @fecha_desde = '2025-12-01', @fecha_hasta = '2026-11-30';
EXEC SP_CONSULTA_DESEMPENO_MENSAJEROS @fecha_desde = '2025-12-01', @fecha_hasta = '2026-11-30';
EXEC SP_CONSULTA_OCUPACION_TRASLADOS @fecha_desde = '2026-10-01', @fecha_hasta = '2026-11-30';
EXEC SP_CONSULTA_NOVEDADES @solo_abiertas = 0;
GO
