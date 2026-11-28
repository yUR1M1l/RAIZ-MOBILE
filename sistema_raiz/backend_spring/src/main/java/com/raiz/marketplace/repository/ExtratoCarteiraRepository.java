package com.raiz.marketplace.repository;

import com.raiz.marketplace.model.ExtratoCarteira;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface ExtratoCarteiraRepository extends JpaRepository<ExtratoCarteira, Long> {
    List<ExtratoCarteira> findByEntregadorIdOrderByIdDesc(Long entregadorId);
    List<ExtratoCarteira> findAllByOrderByIdDesc();
}
