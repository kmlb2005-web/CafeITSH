package com.cafeitsh.backend.entity;

/**
 * Métodos de pago registrados por CAJA o por el cliente en el pago simulado.
 * No se almacenan datos de tarjetas bancarias.
 */
public enum MetodoPago {
    EFECTIVO,
    TRANSFERENCIA,
    SIMULADO
}
