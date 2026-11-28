package com.raiz.marketplace.repository;

import com.raiz.marketplace.model.VendaDiaria;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface VendaDiariaRepository extends JpaRepository<VendaDiaria, Long> {
    List<VendaDiaria> findByLojaIdOrderByIdAsc(Long lojaId);
}
