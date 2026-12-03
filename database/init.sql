-- ==========================================
-- 1. TABLAS MAESTRAS / CATÁLOGOS BASE
-- ==========================================
CREATE TABLE PAIS (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    codigo_iso VARCHAR(2) NOT NULL, -- ISO 3166-1 alfa-2
    nombre VARCHAR(100) NOT NULL,
    idioma_oficial VARCHAR(50),
    moneda VARCHAR(10),
    formato_fecha VARCHAR(20),
    zona_horaria VARCHAR(50)
);

CREATE TABLE IDIOMA (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    codigo_iso VARCHAR(5) NOT NULL, -- ISO 639-1
    nombre VARCHAR(50) NOT NULL,
    direccion_escritura VARCHAR(3) CHECK (direccion_escritura IN ('LTR', 'RTL'))
);

CREATE TABLE CONFIGURACION_LOCAL (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    pais_id INT NOT NULL,
    clave_configuracion VARCHAR(100) NOT NULL,
    valor TEXT NOT NULL,
    tipo_dato VARCHAR(20) CHECK (tipo_dato IN ('String', 'Integer', 'Boolean', 'JSON')),
    descripcion TEXT,
    fecha_actualizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_configuracion_pais FOREIGN KEY (pais_id) REFERENCES PAIS(id)
);

-- ==========================================
-- 2. INSTITUCIÓN Y MARCO LEGAL
-- ==========================================
CREATE TABLE INSTITUCION (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    razon_social VARCHAR(150),
    registro_nacional VARCHAR(100), -- Número de registro en el país
    sitio_web VARCHAR(255),
    activa BOOLEAN DEFAULT TRUE,
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    pais_id INT NOT NULL,
    CONSTRAINT fk_institucion_pais FOREIGN KEY (pais_id) REFERENCES PAIS(id)
);

CREATE TABLE ACUERDO_LEGAL (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    tipo VARCHAR(50) CHECK (tipo IN ('RVOE', 'Acreditación', 'Registro Calificado', 'Autorización')),
    numero_oficial VARCHAR(100) NOT NULL, -- Número de acuerdo o resolución
    entidad_emisora VARCHAR(150) NOT NULL, -- Secretaría de Educación u organismo
    pais_id INT NOT NULL,
    documento_referencia TEXT, -- URL o identificador del documento oficial
    vigente BOOLEAN DEFAULT TRUE,
    fecha_emision DATE,
    fecha_vencimiento DATE,
    condiciones_especificas TEXT,
    CONSTRAINT fk_acuerdo_pais FOREIGN KEY (pais_id) REFERENCES PAIS(id)
);

-- ==========================================
-- 3. USUARIOS Y PERFILES
-- ==========================================
CREATE TABLE USUARIO (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    email VARCHAR(150) UNIQUE NOT NULL,
    email_verificado BOOLEAN DEFAULT FALSE,
    hash_contrasena VARCHAR(255) NOT NULL,
    nombre VARCHAR(100) NOT NULL,
    apellido VARCHAR(100) NOT NULL,
    fecha_nacimiento DATE,
    genero VARCHAR(20),
    numero_identificacion VARCHAR(50), -- Cédula, DNI, etc.
    pais_residencia_id INT NOT NULL,
    idioma_preferido_id INT NOT NULL,
    telefono VARCHAR(30),
    activo BOOLEAN DEFAULT TRUE,
    email_confirmado BOOLEAN DEFAULT FALSE,
    fecha_registro TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ultimo_acceso TIMESTAMP,
    datos_biometricos_hash TEXT, -- Hash de datos biométricos (opcional)
    CONSTRAINT fk_usuario_pais FOREIGN KEY (pais_residencia_id) REFERENCES PAIS(id),
    CONSTRAINT fk_usuario_idioma FOREIGN KEY (idioma_preferido_id) REFERENCES IDIOMA(id)
);

CREATE TABLE ESTUDIANTE (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    usuario_id INT NOT NULL UNIQUE,
    matricula VARCHAR(50) UNIQUE,
    nivel_educativo VARCHAR(50),
    ocupacion VARCHAR(100),
    intereses TEXT,
    CONSTRAINT fk_estudiante_usuario FOREIGN KEY (usuario_id) REFERENCES USUARIO(id) ON DELETE CASCADE
);

CREATE TABLE INSTRUCTOR (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    usuario_id INT NOT NULL UNIQUE,
    especialidad VARCHAR(150),
    biografia TEXT,
    curriculum_url TEXT,
    verificado BOOLEAN DEFAULT FALSE,
    CONSTRAINT fk_instructor_usuario FOREIGN KEY (usuario_id) REFERENCES USUARIO(id) ON DELETE CASCADE
);

-- ==========================================
-- 4. CURSOS Y ESTRUCTURA ACADÉMICA
-- ==========================================
CREATE TABLE CURSO (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    codigo_interno VARCHAR(50) UNIQUE NOT NULL,
    titulo VARCHAR(200) NOT NULL,
    descripcion_general TEXT,
    objetivos TEXT,
    nivel VARCHAR(20) CHECK (nivel IN ('Básico', 'Intermedio', 'Avanzado')),
    duracion_horas INT,
    creditos INT,
    idioma_imparticion_id INT NOT NULL,
    institucion_id INT NOT NULL,
    requiere_validacion_oficial BOOLEAN DEFAULT FALSE,
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    creado_por INT, -- FK a USUARIO
    CONSTRAINT fk_curso_idioma FOREIGN KEY (idioma_imparticion_id) REFERENCES IDIOMA(id),
    CONSTRAINT fk_curso_institucion FOREIGN KEY (institucion_id) REFERENCES INSTITUCION(id),
    CONSTRAINT fk_curso_usuario FOREIGN KEY (creado_por) REFERENCES USUARIO(id)
);

CREATE TABLE CURSO_ACUERDO (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    curso_id INT NOT NULL,
    acuerdo_legal_id INT NOT NULL,
    fecha_vinculacion DATE DEFAULT CURRENT_DATE,
    vigente BOOLEAN DEFAULT TRUE,
    notas TEXT,
    CONSTRAINT fk_ca_curso FOREIGN KEY (curso_id) REFERENCES CURSO(id) ON DELETE CASCADE,
    CONSTRAINT fk_ca_acuerdo FOREIGN KEY (acuerdo_legal_id) REFERENCES ACUERDO_LEGAL(id)
);

CREATE TABLE OFERTA_CURSO (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    curso_id INT NOT NULL,
    pais_id INT NOT NULL,
    idioma_oferta_id INT NOT NULL, -- Idioma en que se comercializa
    moneda_precio VARCHAR(10) NOT NULL,
    precio DECIMAL(12, 2) NOT NULL,
    precio_original DECIMAL(12, 2), -- Para descuentos
    fecha_inicio DATE,
    fecha_fin DATE,
    capacidad_maxima INT,
    inscritos_actuales INT DEFAULT 0,
    activa BOOLEAN DEFAULT TRUE,
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_oferta_curso FOREIGN KEY (curso_id) REFERENCES CURSO(id),
    CONSTRAINT fk_oferta_pais FOREIGN KEY (pais_id) REFERENCES PAIS(id),
    CONSTRAINT fk_oferta_idioma FOREIGN KEY (idioma_oferta_id) REFERENCES IDIOMA(id)
);

CREATE TABLE MODULO (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    curso_id INT NOT NULL,
    titulo VARCHAR(150) NOT NULL,
    descripcion TEXT,
    orden INT NOT NULL,
    duracion_estimada_minutos INT,
    CONSTRAINT fk_modulo_curso FOREIGN KEY (curso_id) REFERENCES CURSO(id) ON DELETE CASCADE
);

CREATE TABLE ACTIVIDAD (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    modulo_id INT NOT NULL,
    titulo VARCHAR(150) NOT NULL,
    descripcion TEXT,
    tipo VARCHAR(30) CHECK (tipo IN ('Cuestionario', 'Tarea', 'Foro', 'Proyecto', 'Examen')),
    orden INT NOT NULL,
    puntaje_maximo INT DEFAULT 100,
    tiempo_estimado_minutos INT,
    fecha_publicacion DATE,
    fecha_limite_entrega DATE,
    obligatoria BOOLEAN DEFAULT TRUE,
    calificable BOOLEAN DEFAULT TRUE,
    CONSTRAINT fk_actividad_modulo FOREIGN KEY (modulo_id) REFERENCES MODULO(id) ON DELETE CASCADE
);

CREATE TABLE RECURSO_MULTIMEDIA (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    actividad_id INT NOT NULL,
    tipo VARCHAR(20) CHECK (tipo IN ('Video', 'Audio', 'Imagen', 'Documento', 'Enlace')),
    url TEXT NOT NULL,
    titulo VARCHAR(150),
    descripcion TEXT,
    orden INT,
    formato VARCHAR(20),
    tamanio_bytes BIGINT,
    hash_checksum VARCHAR(128), -- Para verificar integridad
    CONSTRAINT fk_recurso_actividad FOREIGN KEY (actividad_id) REFERENCES ACTIVIDAD(id) ON DELETE CASCADE
);

CREATE TABLE EVALUACION_FINAL (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    curso_id INT NOT NULL,
    titulo VARCHAR(150) NOT NULL,
    descripcion TEXT,
    puntaje_maximo INT DEFAULT 100,
    duracion_minutos INT,
    numero_intentos_permitidos INT DEFAULT 1,
    fecha_publicacion DATE,
    fecha_limite DATE,
    requiere_supervision BOOLEAN DEFAULT FALSE, -- Proctoring o similar
    CONSTRAINT fk_evaluacion_curso FOREIGN KEY (curso_id) REFERENCES CURSO(id) ON DELETE CASCADE
);

-- ==========================================
-- 5. INSCRIPCIONES Y SEGUIMIENTO ACADÉMICO
-- ==========================================
CREATE TABLE INSCRIPCION (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    estudiante_id INT NOT NULL,
    oferta_curso_id INT NOT NULL,
    estado VARCHAR(20) CHECK (estado IN ('Pendiente', 'Activo', 'Completado', 'Abandonado', 'Suspendido')),
    precio_pagado DECIMAL(12, 2) NOT NULL,
    moneda_pagado VARCHAR(10) NOT NULL,
    fecha_inscripcion DATE DEFAULT CURRENT_DATE,
    fecha_inicio_real DATE,
    fecha_completado DATE,
    progreso_porcentaje INT DEFAULT 0 CHECK (progreso_porcentaje BETWEEN 0 AND 100),
    calificacion_final DECIMAL(5, 2),
    certificado_emitido BOOLEAN DEFAULT FALSE,
    fecha_ultimo_acceso TIMESTAMP,
    CONSTRAINT fk_inscripcion_estudiante FOREIGN KEY (estudiante_id) REFERENCES ESTUDIANTE(id),
    CONSTRAINT fk_inscripcion_oferta FOREIGN KEY (oferta_curso_id) REFERENCES OFERTA_CURSO(id)
);

CREATE TABLE ENTREGA_ACTIVIDAD (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    inscripcion_id INT NOT NULL,
    actividad_id INT NOT NULL,
    respuesta_texto TEXT,
    archivo_url TEXT,
    estado VARCHAR(20) CHECK (estado IN ('Pendiente', 'Entregado', 'Calificado', 'Revisión')),
    fecha_entrega TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_calificacion TIMESTAMP,
    puntaje_obtenido DECIMAL(5, 2),
    retroalimentacion TEXT,
    calificado_por INT, -- FK a USUARIO (Instructor)
    CONSTRAINT fk_entrega_inscripcion FOREIGN KEY (inscripcion_id) REFERENCES INSCRIPCION(id) ON DELETE CASCADE,
    CONSTRAINT fk_entrega_actividad FOREIGN KEY (actividad_id) REFERENCES ACTIVIDAD(id),
    CONSTRAINT fk_entrega_calificador FOREIGN KEY (calificado_por) REFERENCES USUARIO(id)
);

CREATE TABLE INTENTO_EVALUACION_FINAL (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    inscripcion_id INT NOT NULL,
    evaluacion_final_id INT NOT NULL,
    numero_intento INT NOT NULL,
    fecha_inicio TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_fin TIMESTAMP,
    puntaje_obtenido DECIMAL(5, 2),
    estado VARCHAR(20) CHECK (estado IN ('En curso', 'Completado', 'Anulado')),
    respuestas_json TEXT, -- Almacenar respuestas en formato JSON
    CONSTRAINT fk_intento_inscripcion FOREIGN KEY (inscripcion_id) REFERENCES INSCRIPCION(id) ON DELETE CASCADE,
    CONSTRAINT fk_intento_evaluacion FOREIGN KEY (evaluacion_final_id) REFERENCES EVALUACION_FINAL(id)
);

-- ==========================================
-- 6. CERTIFICACIÓN Y AUDITORÍA DE VALIDEZ
-- ==========================================
CREATE TABLE CERTIFICADO (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    inscripcion_id INT NOT NULL UNIQUE,
    numero_certificado VARCHAR(100) UNIQUE NOT NULL, -- Identificador único legible
    hash_sha256 VARCHAR(64) NOT NULL, -- Hash criptográfico del contenido
    hash_algoritmo VARCHAR(20) DEFAULT 'SHA-256',
    blockchain_tx_id VARCHAR(128), -- ID de transacción en blockchain
    blockchain_red VARCHAR(50), -- Ethereum | Bitcoin | Hyperledger
    timestamp_blockchain TIMESTAMPTZ, -- Sello de tiempo en blockchain
    documento_url TEXT NOT NULL, -- URL del PDF firmado
    firma_digital TEXT, -- Firma digital codificada
    autoridad_firmante VARCHAR(150),
    fecha_emision DATE DEFAULT CURRENT_DATE,
    estado VARCHAR(20) CHECK (estado IN ('Activo', 'Revocado', 'Suspendido')),
    motivo_revocacion TEXT,
    fecha_revocacion TIMESTAMP,
    fecha_expiracion DATE,
    qr_code_data TEXT, -- Datos para código QR de verificación
    verificado_publicamente BOOLEAN DEFAULT TRUE,
    CONSTRAINT fk_certificado_inscripcion FOREIGN KEY (inscripcion_id) REFERENCES INSCRIPCION(id)
);

CREATE TABLE VERIFICACION_CERTIFICADO (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    certificado_id INT NOT NULL,
    ip_verificador VARCHAR(45), -- Soporta IPv4 e IPv6
    agente_usuario TEXT,
    fecha_verificacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    resultado_valido BOOLEAN NOT NULL,
    metodo_verificacion VARCHAR(50), -- Blockchain | Hash | Firma Digital
    CONSTRAINT fk_verificacion_certificado FOREIGN KEY (certificado_id) REFERENCES CERTIFICADO(id) ON DELETE CASCADE
);

-- ==========================================
-- 7. PAGOS Y SEGURIDAD
-- ==========================================
CREATE TABLE TRANSACCION_PAGO (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    inscripcion_id INT NOT NULL,
    id_transaccion_gateway VARCHAR(150) NOT NULL, -- ID del proveedor de pago
    gateway VARCHAR(50) CHECK (gateway IN ('Stripe', 'PayPal', 'MercadoPago', 'Local')),
    monto DECIMAL(12, 2) NOT NULL,
    moneda VARCHAR(10) NOT NULL,
    metodo_pago VARCHAR(50), -- Tarjeta | Transferencia | Boleto | PIX | etc.
    estado VARCHAR(20) CHECK (estado IN ('Pendiente', 'Completado', 'Fallido', 'Reembolsado')),
    fecha_transaccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ultimos_digitos_tarjeta VARCHAR(19), -- XXXX-XXXX-XXXX-1234
    tipo_tarjeta VARCHAR(20), -- Visa | MasterCard | etc.
    codigo_autorizacion VARCHAR(100),
    metadata_adicional TEXT, -- JSON con datos específicos del gateway
    pci_compliant BOOLEAN DEFAULT TRUE,
    CONSTRAINT fk_pago_inscripcion FOREIGN KEY (inscripcion_id) REFERENCES INSCRIPCION(id)
);

CREATE TABLE AUDITORIA_SEGURIDAD (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    usuario_id INT, -- Puede ser NULL para acciones anónimas
    accion VARCHAR(100) NOT NULL, -- Login | Logout | Ver_Certificado | Descargar_Certificado | etc.
    recurso_afectado VARCHAR(100),
    recurso_id INT,
    ip_origen VARCHAR(45),
    agente_usuario TEXT,
    fecha_hora TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    exito BOOLEAN DEFAULT TRUE,
    detalles TEXT, -- JSON con contexto adicional
    CONSTRAINT fk_auditoria_usuario FOREIGN KEY (usuario_id) REFERENCES USUARIO(id) ON DELETE SET NULL
);

CREATE TABLE TOKEN_SESION (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    usuario_id INT NOT NULL,
    token_hash VARCHAR(255) NOT NULL, -- Hash del token JWT o similar
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_expiracion TIMESTAMP NOT NULL,
    ip_origen VARCHAR(45),
    agente_usuario TEXT,
    revocado BOOLEAN DEFAULT FALSE,
    fecha_revocacion TIMESTAMP,
    CONSTRAINT fk_token_usuario FOREIGN KEY (usuario_id) REFERENCES USUARIO(id) ON DELETE CASCADE
);