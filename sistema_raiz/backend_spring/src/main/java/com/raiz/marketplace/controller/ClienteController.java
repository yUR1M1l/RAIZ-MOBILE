package com.raiz.marketplace.controller;

import com.raiz.marketplace.dto.AvaliacaoDTO;
import com.raiz.marketplace.dto.PedidoRequestDTO;
import com.raiz.marketplace.model.*;
import com.raiz.marketplace.service.ClienteService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/cliente")
@Tag(name = "Cliente Botânico", description = "Catálogo de plantas, carrinho, pedidos, rastreio e avaliações")
public class ClienteController {

    private final ClienteService clienteService;

    public ClienteController(ClienteService clienteService) {
        this.clienteService = clienteService;
    }

    // Catálogo
    @GetMapping("/produtos")
    @Operation(summary = "Listar produtos com filtros opcionais por categoria e busca textual")
    public List<Produto> listarProdutos(
            @RequestParam(required = false) String categoria,
            @RequestParam(required = false) String q) {
        return clienteService.listarProdutos(categoria, q);
    }

    @GetMapping("/produtos/{id}")
    @Operation(summary = "Obter detalhes de um produto botânico")
    public ResponseEntity<Produto> obterProduto(@PathVariable Long id) {
        Produto p = clienteService.obterProduto(id);
        return p != null ? ResponseEntity.ok(p) : ResponseEntity.notFound().build();
    }

    // Carrinho
    @GetMapping("/carrinho")
    @Operation(summary = "Listar itens do carrinho de compras")
    public List<CarrinhoItem> listarCarrinho(@RequestParam(required = false) String clienteId) {
        return clienteService.listarCarrinho(clienteId);
    }

    @PostMapping("/carrinho")
    @Operation(summary = "Adicionar item ao carrinho")
    public ResponseEntity<CarrinhoItem> adicionarCarrinho(@RequestBody Map<String, Object> body,
                                                          @RequestParam(required = false) String clienteId) {
        Long produtoId = Long.valueOf(body.get("produto_id").toString());
        Integer quantidade = body.containsKey("quantidade") ? Integer.valueOf(body.get("quantidade").toString()) : 1;
        CarrinhoItem item = clienteService.adicionarAoCarrinho(produtoId, quantidade, clienteId);
        return item != null ? ResponseEntity.ok(item) : ResponseEntity.badRequest().build();
    }

    @PutMapping("/carrinho/{itemId}")
    @Operation(summary = "Atualizar quantidade do item no carrinho")
    public ResponseEntity<CarrinhoItem> atualizarCarrinho(@PathVariable Long itemId, @RequestBody Map<String, Integer> body) {
        Integer quantidade = body.getOrDefault("quantidade", 1);
        CarrinhoItem item = clienteService.atualizarQuantidadeCarrinho(itemId, quantidade);
        return item != null ? ResponseEntity.ok(item) : ResponseEntity.ok().build();
    }

    @DeleteMapping("/carrinho/{itemId}")
    @Operation(summary = "Remover item do carrinho")
    public ResponseEntity<?> removerCarrinhoItem(@PathVariable Long itemId) {
        clienteService.removerItemCarrinho(itemId);
        return ResponseEntity.ok(Map.of("status", "deleted", "id", itemId));
    }

    @DeleteMapping("/carrinho")
    @Operation(summary = "Limpar todo o carrinho")
    public ResponseEntity<?> limparCarrinho(@RequestParam(required = false) String clienteId) {
        clienteService.limparCarrinho(clienteId);
        return ResponseEntity.ok(Map.of("status", "cleared"));
    }

    // Pedidos
    @PostMapping("/pedidos")
    @Operation(summary = "Realizar Checkout / Criar Pedido (dispara sincronização em cascata)")
    public ResponseEntity<Pedido> criarPedido(@RequestBody PedidoRequestDTO req,
                                              @RequestParam(required = false) String clienteId) {
        Pedido pedido = clienteService.criarPedido(req, clienteId);
        return ResponseEntity.ok(pedido);
    }

    @GetMapping("/pedidos")
    @Operation(summary = "Listar pedidos do cliente")
    public List<Pedido> listarPedidos(@RequestParam(required = false) String clienteId) {
        return clienteService.listarPedidos(clienteId);
    }

    @GetMapping("/pedidos/{id}")
    @Operation(summary = "Obter detalhes e timeline de rastreamento do pedido (step 0 a 3)")
    public ResponseEntity<Pedido> obterPedido(@PathVariable Long id) {
        Pedido p = clienteService.obterPedido(id);
        return p != null ? ResponseEntity.ok(p) : ResponseEntity.notFound().build();
    }

    @PostMapping("/pedidos/{id}/avaliar")
    @Operation(summary = "Enviar avaliação de 1 a 5 estrelas do pedido")
    public ResponseEntity<Pedido> avaliarPedido(@PathVariable Long id, @RequestBody AvaliacaoDTO dto) {
        Pedido p = clienteService.avaliarPedido(id, dto);
        return p != null ? ResponseEntity.ok(p) : ResponseEntity.notFound().build();
    }
}
