package com.raiz.marketplace.repository;

import com.raiz.marketplace.model.Produto;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface ProdutoRepository extends JpaRepository<Produto, Long> {
    List<Produto> findByAtivoTrueOrderByIdAsc();
    List<Produto> findByAtivoTrueAndCategoriaOrderByIdAsc(String categoria);

    @Query("SELECT p FROM Produto p WHERE p.ativo = true AND " +
           "(LOWER(p.nome) LIKE LOWER(CONCAT('%', :q, '%')) OR " +
           " LOWER(p.descricao) LIKE LOWER(CONCAT('%', :q, '%')) OR " +
           " LOWER(p.tag) LIKE LOWER(CONCAT('%', :q, '%')))")
    List<Produto> searchProdutos(@Param("q") String q);
}
