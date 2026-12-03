package com.cafeitsh.backend.repository;

import com.cafeitsh.backend.entity.MenuDelDia;
import java.time.LocalDate;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface MenuDelDiaRepository extends JpaRepository<MenuDelDia, Long> {

    Optional<MenuDelDia> findByFecha(LocalDate fecha);

    boolean existsByFecha(LocalDate fecha);

    boolean existsByFechaAndPublicadoTrue(LocalDate fecha);
}
