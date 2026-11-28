package com.raiz.marketplace.controller;

import com.raiz.marketplace.dto.ProdutoDTO;
import com.raiz.marketplace.dto.StatusUpdateDTO;
import com.raiz.marketplace.model.*;
import com.raiz.marketplace.service.VendedorService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/vendedor")
@Tag(name = "Vendedor / Lojista", description = "Gestão da loja Flora Verde, produtos, estoque, pedidos e vendas")
public class VendedorController {

    private final VendedorService vendedorService;

    public VendedorController(VendedorService vendedorService) {
        this.vendedorService = vendedorService;
    }

    // Perfil da Loja
    @GetMapping("/loja")
    @Operation(summary = "Obter dados e faturamento da loja Flora Verde")
    public ResponseEntity<Loja> obterLoja() {
        Loja l = vendedorService.obterLoja();
        return l != null ? ResponseEntity.ok(l) : ResponseEntity.notFound().build();
    }

    @PutMapping("/loja")
    @Operation(summary = "Atualizar perfil da loja")
    public ResponseEntity<Loja> atualizarLoja(@RequestBody Loja dados) {
        Loja l = vendedorService.atualizarLoja(dados);
        return l != null ? ResponseEntity.ok(l) : ResponseEntity.notFound().build();
    }

    // Produtos
    @GetMapping("/produtos")
    @Operation(summary = "Listar produtos da loja (ativos e pausados)")
    public List<Produto> listarProdutos() {
        return vendedorService.listarProdutos();
    }

    @PostMapping("/produtos")
    @Operation(summary = "Cadastrar novo produto botânico")
    public ResponseEntity<Produto> criarProduto(@RequestBody ProdutoDTO dto) {
        return ResponseEntity.ok(vendedorService.criarProduto(dto));
    }

    @PutMapping("/produtos/{id}")
    @Operation(summary = "Editar informações ou estoque do produto")
    public ResponseEntity<Produto> atualizarProduto(@PathVariable Long id, @RequestBody ProdutoDTO dto) {
        Produto p = vendedorService.atualizarProduto(id, dto);
        return p != null ? ResponseEntity.ok(p) : ResponseEntity.notFound().build();
    }

    @PatchMapping("/produtos/{id}/status")
    @Operation(summary = "Pausar ou reativar anúncio do produto")
    public ResponseEntity<Produto> toggleStatus(@PathVariable Long id) {
        Produto p = vendedorService.toggleStatusProduto(id);
        return p != null ? ResponseEntity.ok(p) : ResponseEntity.notFound().build();
    }

    @DeleteMapping("/produtos/{id}")
    @Operation(summary = "Excluir produto")
    public ResponseEntity<?> deletarProduto(@PathVariable Long id) {
        vendedorService.deletarProduto(id);
        return ResponseEntity.ok(Map.of("status", "deleted", "id", id));
    }

    // Pedidos
    @GetMapping("/pedidos")
    @Operation(summary = "Listar pedidos recebidos com filtro de status")
    public List<Pedido> listarPedidos(@RequestParam(required = false) String status) {
        return vendedorService.listarPedidos(status);
    }

    @GetMapping("/pedidos/{id}")
    @Operation(summary = "Obter detalhes de pedido recebido")
    public ResponseEntity<Pedido> obterPedido(@PathVariable Long id) {
        Pedido p = vendedorService.obterPedido(id);
        return p != null ? ResponseEntity.ok(p) : ResponseEntity.notFound().build();
    }

    @PatchMapping("/pedidos/{id}/status")
    @Operation(summary = "Avançar status do pedido (sincroniza com cliente e entregador)")
    public ResponseEntity<Pedido> atualizarStatus(@PathVariable Long id, @RequestBody StatusUpdateDTO dto) {
        Pedido p = vendedorService.atualizarStatusPedido(id, dto);
        return p != null ? ResponseEntity.ok(p) : ResponseEntity.notFound().build();
    }

    // Estatísticas
    @GetMapping("/estatisticas")
    @Operation(summary = "Obter vendas diárias da semana para o gráfico de desempenho")
    public List<VendaDiaria> obterEstatisticas() {
        return vendedorService.obterEstatisticas();
    }
}
