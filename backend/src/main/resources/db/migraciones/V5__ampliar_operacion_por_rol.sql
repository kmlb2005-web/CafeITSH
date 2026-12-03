ALTER TABLE productos
    ADD COLUMN activo BOOLEAN NOT NULL DEFAULT TRUE,
    ADD COLUMN especial BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE pedidos
    ADD COLUMN tipo VARCHAR(20) NOT NULL DEFAULT 'ANTICIPADO',
    ADD COLUMN cliente_nombre_mostrador VARCHAR(100) NULL,
    ADD COLUMN archivado BOOLEAN NOT NULL DEFAULT FALSE;

CREATE TABLE menu_del_dia (
    id BIGINT NOT NULL AUTO_INCREMENT,
    fecha DATE NOT NULL,
    publicado BOOLEAN NOT NULL DEFAULT FALSE,
    creado_en DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actualizado_en DATETIME NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_menu_del_dia_fecha (fecha)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci;

CREATE TABLE menu_del_dia_producto (
    id BIGINT NOT NULL AUTO_INCREMENT,
    menu_del_dia_id BIGINT NOT NULL,
    producto_id BIGINT NOT NULL,
    precio DECIMAL(10,2) NOT NULL,
    especial BOOLEAN NOT NULL DEFAULT FALSE,
    disponible BOOLEAN NOT NULL DEFAULT TRUE,
    PRIMARY KEY (id),
    CONSTRAINT uq_menu_del_dia_producto UNIQUE (menu_del_dia_id, producto_id),
    CONSTRAINT fk_menu_del_dia_producto_menu
        FOREIGN KEY (menu_del_dia_id) REFERENCES menu_del_dia (id),
    CONSTRAINT fk_menu_del_dia_producto_producto
        FOREIGN KEY (producto_id) REFERENCES productos (id),
    CONSTRAINT ck_menu_del_dia_producto_precio CHECK (precio >= 0)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci;

UPDATE pedidos SET archivado = TRUE;
UPDATE productos SET activo = FALSE, disponible = FALSE, especial = FALSE;
UPDATE categorias SET activa = FALSE;

CREATE INDEX idx_pedidos_archivado ON pedidos (archivado);
CREATE INDEX idx_pedidos_tipo ON pedidos (tipo);
CREATE INDEX idx_menu_del_dia_producto_menu ON menu_del_dia_producto (menu_del_dia_id);
