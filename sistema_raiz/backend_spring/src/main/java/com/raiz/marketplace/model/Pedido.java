package com.raiz.marketplace.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "pedidos")
public class Pedido {

    @Id
    private Long id;

    @Column(name = "cliente_id", length = 36)
    private String clienteId;

    @Column(nullable = false, length = 150)
    private String clienteNome = "Ana Beatriz";

    @Column(nullable = false, length = 60)
    private String dataFormatada;

    @Column(nullable = false, length = 50)
    private String status = "Confirmado"; // Confirmado, Em preparação, Em transporte, Entregue, Cancelado

    @Column(nullable = false)
    private Integer timelineStep = 0; // 0 a 3

    @Column(nullable = false)
    private Double subtotal = 0.0;

    @Column(nullable = false)
    private Double frete = 15.0;

    @Column(nullable = false)
    private Double total = 0.0;

    @Column(length = 50)
    private String formaPagamento = "Pix";

    @Column(nullable = false, columnDefinition = "TEXT")
    private String enderecoEntrega;

    private Integer avaliacaoNota;

    @Column(columnDefinition = "TEXT")
    private String avaliacaoComentario;

    private LocalDateTime createdAt = LocalDateTime.now();

    @OneToMany(mappedBy = "pedido", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<PedidoItem> itens = new ArrayList<>();

    public Pedido() {}

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public String getClienteId() { return clienteId; }
    public void setClienteId(String clienteId) { this.clienteId = clienteId; }
    public String getClienteNome() { return clienteNome; }
    public void setClienteNome(String clienteNome) { this.clienteNome = clienteNome; }
    public String getDataFormatada() { return dataFormatada; }
    public void setDataFormatada(String dataFormatada) { this.dataFormatada = dataFormatada; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public Integer getTimelineStep() { return timelineStep; }
    public void setTimelineStep(Integer timelineStep) { this.timelineStep = timelineStep; }
    public Double getSubtotal() { return subtotal; }
    public void setSubtotal(Double subtotal) { this.subtotal = subtotal; }
    public Double getFrete() { return frete; }
    public void setFrete(Double frete) { this.frete = frete; }
    public Double getTotal() { return total; }
    public void setTotal(Double total) { this.total = total; }
    public String getFormaPagamento() { return formaPagamento; }
    public void setFormaPagamento(String formaPagamento) { this.formaPagamento = formaPagamento; }
    public String getEnderecoEntrega() { return enderecoEntrega; }
    public void setEnderecoEntrega(String enderecoEntrega) { this.enderecoEntrega = enderecoEntrega; }
    public Integer getAvaliacaoNota() { return avaliacaoNota; }
    public void setAvaliacaoNota(Integer avaliacaoNota) { this.avaliacaoNota = avaliacaoNota; }
    public String getAvaliacaoComentario() { return avaliacaoComentario; }
    public void setAvaliacaoComentario(String avaliacaoComentario) { this.avaliacaoComentario = avaliacaoComentario; }
    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
    public List<PedidoItem> getItens() { return itens; }
    public void setItens(List<PedidoItem> itens) { this.itens = itens; }
}
