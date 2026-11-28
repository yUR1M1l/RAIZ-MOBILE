package com.raiz.marketplace.service;

import com.raiz.marketplace.dto.AvaliacaoDTO;
import com.raiz.marketplace.dto.PedidoRequestDTO;
import com.raiz.marketplace.model.*;
import com.raiz.marketplace.repository.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Random;

@Service
public class ClienteService {

    private final ProdutoRepository produtoRepository;
    private final CarrinhoItemRepository carrinhoItemRepository;
    private final PedidoRepository pedidoRepository;
    private final PedidoItemRepository pedidoItemRepository;
    private final CorridaRepository corridaRepository;

    public static final String DEFAULT_CLIENTE_ID = "a0000000-0000-0000-0000-000000000001";

    public ClienteService(ProdutoRepository produtoRepository,
                          CarrinhoItemRepository carrinhoItemRepository,
                          PedidoRepository pedidoRepository,
                          PedidoItemRepository pedidoItemRepository,
                          CorridaRepository corridaRepository) {
        this.produtoRepository = produtoRepository;
        this.carrinhoItemRepository = carrinhoItemRepository;
        this.pedidoRepository = pedidoRepository;
        this.pedidoItemRepository = pedidoItemRepository;
        this.corridaRepository = corridaRepository;
    }

    public List<Produto> listarProdutos(String categoria, String q) {
        if (q != null && !q.trim().isEmpty()) {
            return produtoRepository.searchProdutos(q.trim());
        }
        if (categoria != null && !categoria.trim().equalsIgnoreCase("todos")) {
            return produtoRepository.findByAtivoTrueAndCategoriaOrderByIdAsc(categoria.trim().toLowerCase());
        }
        return produtoRepository.findByAtivoTrueOrderByIdAsc();
    }

    public Produto obterProduto(Long id) {
        return produtoRepository.findById(id).orElse(null);
    }

    // Carrinho
    public List<CarrinhoItem> listarCarrinho(String clienteId) {
        return carrinhoItemRepository.findByClienteId(clienteId != null ? clienteId : DEFAULT_CLIENTE_ID);
    }

    public CarrinhoItem adicionarAoCarrinho(Long produtoId, Integer quantidade, String clienteId) {
        String cId = clienteId != null ? clienteId : DEFAULT_CLIENTE_ID;
        Produto produto = produtoRepository.findById(produtoId).orElse(null);
        if (produto == null) return null;

        var existente = carrinhoItemRepository.findByClienteIdAndProdutoId(cId, produtoId);
        if (existente.isPresent()) {
            CarrinhoItem item = existente.get();
            item.setQuantidade(item.getQuantidade() + (quantidade != null ? quantidade : 1));
            return carrinhoItemRepository.save(item);
        }

        CarrinhoItem novo = new CarrinhoItem(cId, produto, quantidade != null ? quantidade : 1);
        return carrinhoItemRepository.save(novo);
    }

    public CarrinhoItem atualizarQuantidadeCarrinho(Long itemId, Integer quantidade) {
        return carrinhoItemRepository.findById(itemId).map(item -> {
            if (quantidade <= 0) {
                carrinhoItemRepository.delete(item);
                return null;
            }
            item.setQuantidade(quantidade);
            return carrinhoItemRepository.save(item);
        }).orElse(null);
    }

    public void removerItemCarrinho(Long itemId) {
        carrinhoItemRepository.deleteById(itemId);
    }

    @Transactional
    public void limparCarrinho(String clienteId) {
        carrinhoItemRepository.deleteByClienteId(clienteId != null ? clienteId : DEFAULT_CLIENTE_ID);
    }

    // Pedidos & Sincronização em tempo real
    @Transactional
    public Pedido criarPedido(PedidoRequestDTO req, String clienteId) {
        String cId = clienteId != null ? clienteId : DEFAULT_CLIENTE_ID;
        Long pedidoId = req.getId();
        if (pedidoId == null || pedidoRepository.existsById(pedidoId)) {
            pedidoId = (long) (10000 + new Random().nextInt(90000));
            while (pedidoRepository.existsById(pedidoId)) {
                pedidoId = (long) (10000 + new Random().nextInt(90000));
            }
        }

        String dataFormatada = req.getDataFormatada() != null ? req.getDataFormatada()
                : LocalDateTime.now().format(DateTimeFormatter.ofPattern("dd/MM/yyyy • HH:mm"));

        Pedido pedido = new Pedido();
        pedido.setId(pedidoId);
        pedido.setClienteId(cId);
        pedido.setClienteNome(req.getClienteNome() != null ? req.getClienteNome() : "Ana Beatriz");
        pedido.setDataFormatada(dataFormatada);
        pedido.setStatus("Confirmado");
        pedido.setTimelineStep(0);
        pedido.setSubtotal(req.getSubtotal());
        pedido.setFrete(req.getFrete() != null ? req.getFrete() : 15.0);
        pedido.setTotal(req.getTotal());
        pedido.setFormaPagamento(req.getFormaPagamento() != null ? req.getFormaPagamento() : "Pix");
        pedido.setEnderecoEntrega(req.getEnderecoEntrega());

        Pedido salvo = pedidoRepository.save(pedido);

        // Itens
        String primeiroItem = "Plantas & Insumos RAIZ";
        Long primeiroProdId = null;
        boolean fragil = true;
        String porte = "Médio porte";

        if (req.getItens() != null) {
            int i = 0;
            for (PedidoRequestDTO.ItemDTO it : req.getItens()) {
                PedidoItem item = new PedidoItem(
                        salvo,
                        it.getProdutoId(),
                        it.getProdutoNome(),
                        it.getQuantidade() != null ? it.getQuantidade() : 1,
                        it.getPrecoUnitario() != null ? it.getPrecoUnitario() : 0.0,
                        it.getEmoji() != null ? it.getEmoji() : "🌿"
                );
                pedidoItemRepository.save(item);

                if (it.getProdutoId() != null) {
                    produtoRepository.findById(it.getProdutoId()).ifPresent(p -> {
                        if (p.getEstoque() >= item.getQuantidade()) {
                            p.setEstoque(p.getEstoque() - item.getQuantidade());
                            produtoRepository.save(p);
                        }
                    });

                    if (i == 0) {
                        primeiroItem = it.getProdutoNome();
                        primeiroProdId = it.getProdutoId();
                        Produto p = produtoRepository.findById(it.getProdutoId()).orElse(null);
                        if (p != null) {
                            fragil = p.getFragil() != null ? p.getFragil() : true;
                            porte = p.getPorte() != null ? p.getPorte() : "Médio porte";
                        }
                    }
                }
                i++;
            }
        }

        // Sincroniza corrida em entregador.corridas
        if (!corridaRepository.existsById(pedidoId)) {
            Corrida corrida = new Corrida();
            corrida.setId(pedidoId);
            corrida.setDistancia("2,8 km");
            corrida.setValor(salvo.getFrete());
            corrida.setColetaLoja("Flora Verde");
            corrida.setColetaEndereco("Av. São João, 310 • Cáceres - MT");
            corrida.setEntregaDestino(salvo.getEnderecoEntrega().contains("•") ? salvo.getEnderecoEntrega().split("•")[0].trim() : "Centro");
            corrida.setEntregaEndereco(salvo.getEnderecoEntrega());
            corrida.setItemDescricao(primeiroItem);
            corrida.setProdutoId(primeiroProdId);
            corrida.setFragil(fragil);
            corrida.setPorte(porte);
            corrida.setNotaInstrucao("Cuidado no transporte: manter em pé e proteger folhagem.");
            corrida.setStatus("Disponível");
            corrida.setEtapaAtual(0);
            corridaRepository.save(corrida);
        }

        // Limpa carrinho após compra
        carrinhoItemRepository.deleteByClienteId(cId);

        return salvo;
    }

    public List<Pedido> listarPedidos(String clienteId) {
        return pedidoRepository.findAllByOrderByIdDesc();
    }

    public Pedido obterPedido(Long id) {
        return pedidoRepository.findById(id).orElse(null);
    }

    public Pedido avaliarPedido(Long id, AvaliacaoDTO dto) {
        return pedidoRepository.findById(id).map(p -> {
            p.setAvaliacaoNota(dto.getNota());
            p.setAvaliacaoComentario(dto.getComentario());
            return pedidoRepository.save(p);
        }).orElse(null);
    }
}
