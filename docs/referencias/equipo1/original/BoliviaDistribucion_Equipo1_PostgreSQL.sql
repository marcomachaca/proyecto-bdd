-- PROYECTO: BOLIVIADISTRIBUCION S.A.
-- EQUIPO 1: ARQUITECTURA Y BASE DE DATOS
-- MOTOR: POSTGRESQL
-- MODELO LOGICO: 8 TABLAS
--
-- EJECUCION:
-- 1) Ejecutar CREATE DATABASE por separado, conectado a postgres.
-- 2) Conectarse a bolivia_distribucion.
-- 3) Ejecutar desde BEGIN hasta el final.

CREATE DATABASE bolivia_distribucion;

-- ===== ESQUEMA: ejecutar desde aquí en bolivia_distribucion =====
BEGIN;

-- 1. DEPARTAMENTO: tabla de referencia para los seis nodos.
CREATE TABLE departamento (
    id_departamento CHAR(2) PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL UNIQUE,
    region VARCHAR(50),
    capital VARCHAR(50)
);

-- 2. PRODUCTOS_CATALOGO: réplica completa prevista N1-N6.
CREATE TABLE productos_catalogo (
    id_producto BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sku VARCHAR(50) NOT NULL UNIQUE,
    nombre VARCHAR(120) NOT NULL,
    categoria VARCHAR(40),
    precio_unitario NUMERIC(14,2) NOT NULL CHECK (precio_unitario >= 0),
    unidad_medida VARCHAR(15),
    estado VARCHAR(15) NOT NULL DEFAULT 'ACTIVO'
        CHECK (estado IN ('ACTIVO', 'INACTIVO'))
);

-- 3. CLIENTES_DATOS_GENERALES: fragmentación horizontal por departamento.
CREATE TABLE clientes_datos_generales (
    id_cliente BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nit_ci VARCHAR(20) NOT NULL UNIQUE,
    nombres VARCHAR(80) NOT NULL,
    apellidos VARCHAR(80) NOT NULL,
    telefono VARCHAR(20),
    email VARCHAR(120) UNIQUE,
    direccion VARCHAR(200),
    departamento_id CHAR(2) NOT NULL,
    fecha_registro DATE NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT fk_cliente_departamento
        FOREIGN KEY (departamento_id)
        REFERENCES departamento(id_departamento)
);

-- 4. CLIENTES_FINANCIERO: fragmento vertical previsto para Nodo 1.
-- En el esquema lógico se relaciona por id_cliente.
CREATE TABLE clientes_financiero (
    id_cliente BIGINT PRIMARY KEY,
    limite_credito NUMERIC(17,2) NOT NULL DEFAULT 0 CHECK (limite_credito >= 0),
    saldo_actual NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (saldo_actual >= 0),
    categoria VARCHAR(30),
    estado VARCHAR(15),
    fecha_actualizacion TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_financiero_cliente
        FOREIGN KEY (id_cliente)
        REFERENCES clientes_datos_generales(id_cliente)
);

-- 5. ALMACENES: distribución regional por departamento.
CREATE TABLE almacenes (
    id_almacen BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre VARCHAR(80) NOT NULL,
    direccion VARCHAR(200),
    departamento_id CHAR(2) NOT NULL,
    capacidad_m3 NUMERIC(10,2) CHECK (capacidad_m3 IS NULL OR capacidad_m3 >= 0),
    tipo VARCHAR(20),
    CONSTRAINT uq_almacen_departamento UNIQUE (id_almacen, departamento_id),
    CONSTRAINT fk_almacen_departamento
        FOREIGN KEY (departamento_id)
        REFERENCES departamento(id_departamento)
);

-- 6. VENTAS: fragmentación horizontal por departamento_id.
CREATE TABLE ventas (
    id_venta BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    cliente_id BIGINT NOT NULL,
    almacen_id BIGINT NOT NULL,
    departamento_id CHAR(2) NOT NULL,
    fecha_venta TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    metodo_pago VARCHAR(40),
    estado VARCHAR(15) NOT NULL DEFAULT 'PENDIENTE',
    total NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (total >= 0),
    CONSTRAINT fk_venta_cliente
        FOREIGN KEY (cliente_id)
        REFERENCES clientes_datos_generales(id_cliente),
    CONSTRAINT fk_venta_almacen_departamento
        FOREIGN KEY (almacen_id, departamento_id)
        REFERENCES almacenes(id_almacen, departamento_id),
    CONSTRAINT fk_venta_departamento
        FOREIGN KEY (departamento_id)
        REFERENCES departamento(id_departamento)
);

-- 7. DETALLE_VENTA: fragmentación derivada de VENTAS.
CREATE TABLE detalle_venta (
    id_venta BIGINT NOT NULL,
    nro_linea SMALLINT NOT NULL,
    producto_id BIGINT NOT NULL,
    cantidad INTEGER NOT NULL CHECK (cantidad > 0),
    precio_unitario NUMERIC(12,2) NOT NULL CHECK (precio_unitario >= 0),
    descuento NUMERIC(5,2) NOT NULL DEFAULT 0
        CHECK (descuento >= 0 AND descuento <= 100),
    subtotal NUMERIC(12,2) NOT NULL CHECK (subtotal >= 0),
    CONSTRAINT pk_detalle_venta PRIMARY KEY (id_venta, nro_linea),
    CONSTRAINT fk_detalle_venta
        FOREIGN KEY (id_venta) REFERENCES ventas(id_venta) ON DELETE CASCADE,
    CONSTRAINT fk_detalle_producto
        FOREIGN KEY (producto_id) REFERENCES productos_catalogo(id_producto)
);

-- 8. INVENTARIO: fragmentación derivada por almacén.
CREATE TABLE inventario (
    id_almacen BIGINT NOT NULL,
    id_producto BIGINT NOT NULL,
    stock_actual INTEGER NOT NULL DEFAULT 0 CHECK (stock_actual >= 0),
    stock_minimo INTEGER NOT NULL DEFAULT 0 CHECK (stock_minimo >= 0),
    fecha_actualizacion TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_inventario PRIMARY KEY (id_almacen, id_producto),
    CONSTRAINT fk_inventario_almacen
        FOREIGN KEY (id_almacen) REFERENCES almacenes(id_almacen),
    CONSTRAINT fk_inventario_producto
        FOREIGN KEY (id_producto) REFERENCES productos_catalogo(id_producto)
);

-- Departamentos de Bolivia y sus códigos para la distribución.
INSERT INTO departamento (id_departamento, nombre, region, capital) VALUES
('LP', 'La Paz', 'Occidente', 'La Paz'),
('SC', 'Santa Cruz', 'Oriente', 'Santa Cruz'),
('CB', 'Cochabamba', 'Centro', 'Cochabamba'),
('TJ', 'Tarija', 'Sur', 'Tarija'),
('CH', 'Chuquisaca', 'Sur', 'Sucre'),
('OR', 'Oruro', 'Occidente', 'Oruro'),
('PO', 'Potosi', 'Occidente', 'Potosi'),
('BE', 'Beni', 'Amazonia', 'Trinidad'),
('PA', 'Pando', 'Amazonia', 'Cobija');

-- Índices para búsquedas y uniones frecuentes.
CREATE INDEX idx_clientes_departamento ON clientes_datos_generales(departamento_id);
CREATE INDEX idx_almacenes_departamento ON almacenes(departamento_id);
CREATE INDEX idx_ventas_departamento ON ventas(departamento_id);
CREATE INDEX idx_ventas_cliente ON ventas(cliente_id);
CREATE INDEX idx_ventas_almacen ON ventas(almacen_id);
CREATE INDEX idx_ventas_fecha ON ventas(fecha_venta);
CREATE INDEX idx_detalle_producto ON detalle_venta(producto_id);
CREATE INDEX idx_inventario_producto ON inventario(id_producto);
CREATE INDEX idx_financiero_estado ON clientes_financiero(estado);

COMMIT;

-- ===== CONSULTAS DE VERIFICACION =====

-- Comprobar las ocho tablas.
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
ORDER BY table_name;

-- Consultar columnas y tipos de datos.
SELECT table_name, column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
ORDER BY table_name, ordinal_position;

-- Consultar claves primarias y foraneas.
SELECT
    tc.table_name,
    tc.constraint_name,
    tc.constraint_type,
    kcu.column_name,
    ccu.table_name AS tabla_referenciada,
    ccu.column_name AS columna_referenciada
FROM information_schema.table_constraints tc
LEFT JOIN information_schema.key_column_usage kcu
    ON tc.constraint_name = kcu.constraint_name
   AND tc.table_schema = kcu.table_schema
LEFT JOIN information_schema.constraint_column_usage ccu
    ON tc.constraint_name = ccu.constraint_name
   AND tc.table_schema = ccu.table_schema
WHERE tc.table_schema = 'public'
  AND tc.constraint_type IN ('PRIMARY KEY', 'FOREIGN KEY')
ORDER BY tc.table_name, tc.constraint_type;

-- Comprobar los departamentos cargados.
SELECT * FROM departamento ORDER BY id_departamento;

-- FIN DEL SCRIPT DEL EQUIPO 1.
