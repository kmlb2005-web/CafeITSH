-- Especificación 013 — Rediseño e implementación de interfaces responsivas.
-- Carga de archivo (upload) de imágenes de producto: guarda el nombre del
-- archivo almacenado. Sin borrados; no modifica migraciones ya aplicadas.
-- Válido en PostgreSQL sin cambios de sintaxis.
ALTER TABLE productos ADD COLUMN imagen VARCHAR(255) NULL;
