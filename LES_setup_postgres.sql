-- ============================================================
-- LES - Setup PostgreSQL (Neon)
-- Ejecutar en: console.neon.tech → SQL Editor
-- ============================================================

-- ------------------------------------------------------------
-- TABLA 1: Log de ejecuciones del workflow diagnóstico
-- Registra cada llamada al pipeline de diagnóstico LES
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS les_ejecuciones_diagnostico (
    id                      SERIAL PRIMARY KEY,
    patient_id              VARCHAR(100)    NOT NULL,
    timestamp_ejecucion     TIMESTAMPTZ     NOT NULL,
    score_total             INTEGER,
    criterio_entrada_ana    BOOLEAN,
    nivel_probabilidad      VARCHAR(20),        -- BAJO | MEDIO | ALTO
    clasificacion_les       BOOLEAN,
    requiere_revision_medica BOOLEAN,
    rag_chunks_recuperados  INTEGER,
    tiene_imagen            BOOLEAN         DEFAULT FALSE,
    modelo                  VARCHAR(100),
    es_fallback             BOOLEAN         DEFAULT FALSE,
    tokens_total            INTEGER,
    -- Datos HITL (null si no requirió revisión médica)
    hitl_decision           VARCHAR(50),        -- CONFIRMADO | RECHAZADO | MODIFICADO
    hitl_comentario         TEXT,
    hitl_medico_id          VARCHAR(100),
    hitl_timestamp          TIMESTAMPTZ,
    -- Metadata
    version_workflow        VARCHAR(50),
    created_at              TIMESTAMPTZ     DEFAULT NOW()
);

-- Índices para consultas frecuentes (auto-mejora y reportes)
CREATE INDEX IF NOT EXISTS idx_diag_patient_id       ON les_ejecuciones_diagnostico(patient_id);
CREATE INDEX IF NOT EXISTS idx_diag_timestamp        ON les_ejecuciones_diagnostico(timestamp_ejecucion);
CREATE INDEX IF NOT EXISTS idx_diag_nivel            ON les_ejecuciones_diagnostico(nivel_probabilidad);
CREATE INDEX IF NOT EXISTS idx_diag_hitl             ON les_ejecuciones_diagnostico(hitl_decision) WHERE hitl_decision IS NOT NULL;

-- ------------------------------------------------------------
-- TABLA 2: Log de ejecuciones del sub-workflow monitoreo
-- Registra cada llamada al pipeline de monitoreo de efectos adversos
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS les_ejecuciones_monitoreo (
    id                      SERIAL PRIMARY KEY,
    patient_id              VARCHAR(100)    NOT NULL,
    timestamp_ejecucion     TIMESTAMPTZ     NOT NULL,
    estado_general          VARCHAR(20),        -- OK | ALERTA
    farmacos_evaluados      JSONB,              -- array de { farmaco, nivel_alerta, estado }
    estudios_pendientes     JSONB,              -- array de strings
    rag_chunks_recuperados  INTEGER,
    modelo                  VARCHAR(100),
    es_fallback             BOOLEAN         DEFAULT FALSE,
    tokens_total            INTEGER,
    version_workflow        VARCHAR(50),
    created_at              TIMESTAMPTZ     DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_mon_patient_id   ON les_ejecuciones_monitoreo(patient_id);
CREATE INDEX IF NOT EXISTS idx_mon_timestamp    ON les_ejecuciones_monitoreo(timestamp_ejecucion);
CREATE INDEX IF NOT EXISTS idx_mon_estado       ON les_ejecuciones_monitoreo(estado_general);

-- ------------------------------------------------------------
-- TABLA 3: Reportes de auto-mejora (generados por cron semanal)
-- Almacena el análisis de calidad del sistema semana a semana
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS les_reportes_automejora (
    id                      SERIAL PRIMARY KEY,
    periodo_desde           TIMESTAMPTZ     NOT NULL,
    periodo_hasta           TIMESTAMPTZ     NOT NULL,
    total_diagnosticos      INTEGER,
    total_monitorizaciones  INTEGER,
    casos_alto              INTEGER,
    casos_hitl_revisados    INTEGER,
    tasa_confirmacion_hitl  NUMERIC(5,2),   -- % casos HITL confirmados por médico
    tasa_fallback           NUMERIC(5,2),   -- % ejecuciones que usaron fallback
    reporte_narrativo       TEXT,           -- Texto generado por LLM
    reporte_json            JSONB,          -- Datos estructurados del reporte
    modelo_reporte          VARCHAR(100),
    created_at              TIMESTAMPTZ     DEFAULT NOW()
);

-- ------------------------------------------------------------
-- Verificación
-- ------------------------------------------------------------
SELECT
    table_name,
    (SELECT COUNT(*) FROM information_schema.columns
     WHERE table_name = t.table_name
     AND table_schema = 'public') AS columnas
FROM information_schema.tables t
WHERE table_schema = 'public'
  AND table_name IN (
    'les_ejecuciones_diagnostico',
    'les_ejecuciones_monitoreo',
    'les_reportes_automejora'
  )
ORDER BY table_name;
