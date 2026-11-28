package com.raiz.marketplace.repository;

import com.raiz.marketplace.model.HistoricoCorrida;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface HistoricoCorridaRepository extends JpaRepository<HistoricoCorrida, Long> {
    List<HistoricoCorrida> findByEntregadorIdOrderByIdDesc(Long entregadorId);
    List<HistoricoCorrida> findAllByOrderByIdDesc();
}
