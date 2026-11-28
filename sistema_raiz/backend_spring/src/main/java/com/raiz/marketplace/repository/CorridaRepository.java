package com.raiz.marketplace.repository;

import com.raiz.marketplace.model.Corrida;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface CorridaRepository extends JpaRepository<Corrida, Long> {
    List<Corrida> findAllByOrderByIdDesc();
    List<Corrida> findByStatusIgnoreCaseOrderByIdDesc(String status);
}
