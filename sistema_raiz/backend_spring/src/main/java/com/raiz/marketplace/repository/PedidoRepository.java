package com.raiz.marketplace.repository;

import com.raiz.marketplace.model.Pedido;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface PedidoRepository extends JpaRepository<Pedido, Long> {
    List<Pedido> findAllByOrderByIdDesc();
    List<Pedido> findByClienteIdOrderByIdDesc(String clienteId);
    List<Pedido> findByStatusIgnoreCaseOrderByIdDesc(String status);
}
