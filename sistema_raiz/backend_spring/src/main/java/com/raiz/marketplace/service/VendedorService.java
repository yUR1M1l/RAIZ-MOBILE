package com.raiz.marketplace.service;

import com.raiz.marketplace.dto.ProdutoDTO;
import com.raiz.marketplace.dto.StatusUpdateDTO;
import com.raiz.marketplace.model.*;
import com.raiz.marketplace.repository.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class VendedorService {

    private final LojaRepository lojaRepository;
    private final ProdutoRepository produtoRepository;
    private final PedidoRepository pedidoRepository;
    private final CorridaRepository corridaRepository;
    private final VendaDiariaRepository vendaDiariaRepository;

    public VendedorService(LojaRepository lojaRepository,
                           ProdutoRepository produtoRepository,
                           PedidoRepository pedidoRepository,
                           CorridaRepository corridaRepository,
                           VendaDiariaRepository vendaDiariaRepository) {
        this.lojaRepository = lojaRepository;
        this.produtoRepository = produtoRepository;
        this.pedidoRepository = pedidoRepository;
        this.corridaRepository = corridaRepository;
        this.vendaDiariaRepository = vendaDiariaRepository;
    }

    public Loja obterLoja() {
        return lojaRepository.findById(1L).orElseGet(() -> lojaRepository.findAll().stream().findFirst().orElse(null));
    }

    public Loja atualizarLoja(Loja dados) {
        Loja loja = obterLoja();
        if (loja == null) return null;
        if (dados.getNome() != null) loja.setNome(dados.getNome());
        if (dados.getTagline() != null) loja.setTagline(dados.getTagline());
        if (dados.getDescricao() != null) loja.setDescricao(dados.getDescricao());
        if (dados.getHorarioFuncionamento() != null) loja.setHorarioFuncionamento(dados.getHorarioFuncionamento());
        if (dados.getEndereco() != null) loja.setEndereco(dados.getEndereco());
        return lojaRepository.save(loja);
    }

    // Produtos
    public List<Produto> listarProdutos() {
        return produtoRepository.findAll();
    }

    public Produto criarProduto(ProdutoDTO dto) {
        Produto p = new Produto();
        p.setNome(dto.getNome());
        p.setCategoria(dto.getCategoria());
        p.setVendedorNome(dto.getVendedorNome() != null ? dto.getVendedorNome() : "Flora Verde");
        p.setPreco(dto.getPreco());
        p.setEmoji(dto.getEmoji() != null ? dto.getEmoji() : "🌿");
        p.setTag(dto.getTag());
        p.setEstoque(dto.getEstoque() != null ? dto.getEstoque() : 10);
        p.setAtivo(dto.getAtivo() != null ? dto.getAtivo() : true);
        p.setDescricao(dto.getDescricao());
        p.setCuidados(dto.getCuidados());
        p.setPorte(dto.getPorte() != null ? dto.getPorte() : "Médio porte");
        p.setFragil(dto.getFragil() != null ? dto.getFragil() : true);
        return produtoRepository.save(p);
    }

    public Produto atualizarProduto(Long id, ProdutoDTO dto) {
        return produtoRepository.findById(id).map(p -> {
            if (dto.getNome() != null) p.setNome(dto.getNome());
            if (dto.getCategoria() != null) p.setCategoria(dto.getCategoria());
            if (dto.getPreco() != null) p.setPreco(dto.getPreco());
            if (dto.getEmoji() != null) p.setEmoji(dto.getEmoji());
            if (dto.getTag() != null) p.setTag(dto.getTag());
            if (dto.getEstoque() != null) p.setEstoque(dto.getEstoque());
            if (dto.getAtivo() != null) p.setAtivo(dto.getAtivo());
            if (dto.getDescricao() != null) p.setDescricao(dto.getDescricao());
            if (dto.getCuidados() != null) p.setCuidados(dto.getCuidados());
            if (dto.getPorte() != null) p.setPorte(dto.getPorte());
            if (dto.getFragil() != null) p.setFragil(dto.getFragil());
            return produtoRepository.save(p);
        }).orElse(null);
    }

    public Produto toggleStatusProduto(Long id) {
        return produtoRepository.findById(id).map(p -> {
            p.setAtivo(!p.getAtivo());
            return produtoRepository.save(p);
        }).orElse(null);
    }

    public void deletarProduto(Long id) {
        produtoRepository.deleteById(id);
    }

    // Pedidos
    public List<Pedido> listarPedidos(String status) {
        if (status != null && !status.trim().equalsIgnoreCase("todos")) {
            return pedidoRepository.findByStatusIgnoreCaseOrderByIdDesc(status.trim());
        }
        return pedidoRepository.findAllByOrderByIdDesc();
    }

    public Pedido obterPedido(Long id) {
        return pedidoRepository.findById(id).orElse(null);
    }

    @Transactional
    public Pedido atualizarStatusPedido(Long id, StatusUpdateDTO dto) {
        return pedidoRepository.findById(id).map(p -> {
            String novoStatus = dto.getStatus().trim();
            p.setStatus(novoStatus);

            // Sincronização em cascata
            if (novoStatus.equalsIgnoreCase("Em preparo") || novoStatus.equalsIgnoreCase("Em preparação")) {
                p.setStatus("Em preparação");
                p.setTimelineStep(1);
            } else if (novoStatus.equalsIgnoreCase("Enviado") || novoStatus.equalsIgnoreCase("Em transporte")) {
                p.setStatus("Em transporte");
                p.setTimelineStep(2);

                corridaRepository.findById(id).ifPresent(c -> {
                    c.setStatus("Em andamento");
                    c.setEtapaAtual(2);
                    corridaRepository.save(c);
                });
            } else if (novoStatus.equalsIgnoreCase("Entregue")) {
                p.setStatus("Entregue");
                p.setTimelineStep(3);

                corridaRepository.findById(id).ifPresent(c -> {
                    c.setStatus("Concluída");
                    c.setEtapaAtual(3);
                    corridaRepository.save(c);
                });
            }

            return pedidoRepository.save(p);
        }).orElse(null);
    }

    // Estatísticas
    public List<VendaDiaria> obterEstatisticas() {
        return vendaDiariaRepository.findByLojaIdOrderByIdAsc(1L);
    }
}
