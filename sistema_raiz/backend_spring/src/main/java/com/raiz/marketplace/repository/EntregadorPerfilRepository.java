package com.raiz.marketplace.repository;

import com.raiz.marketplace.model.EntregadorPerfil;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

@Repository
public interface EntregadorPerfilRepository extends JpaRepository<EntregadorPerfil, Long> {
}
