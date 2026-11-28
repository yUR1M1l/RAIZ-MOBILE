package com.raiz.marketplace.repository;

import com.raiz.marketplace.model.CarrinhoItem;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface CarrinhoItemRepository extends JpaRepository<CarrinhoItem, Long> {
    List<CarrinhoItem> findByClienteId(String clienteId);
    Optional<CarrinhoItem> findByClienteIdAndProdutoId(String clienteId, Long produtoId);
    void deleteByClienteId(String clienteId);
}
