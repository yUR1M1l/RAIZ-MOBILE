package com.raiz.marketplace.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "extrato_carteira")
public class ExtratoCarteira {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long entregadorId = 1L;

    @Column(nullable = false, length = 50)
    private String tipo; // ganho_corrida, saque_pix

    @Column(nullable = false, length = 255)
    private String descricao;

    @Column(nullable = false)
    private Double valor;

    @Column(nullable = false, length = 50)
    private String status = "Concluído";

    @Column(nullable = false, length = 50)
    private String dataFormatada;

    private LocalDateTime createdAt = LocalDateTime.now();

    public ExtratoCarteira() {}

    public ExtratoCarteira(Long entregadorId, String tipo, String descricao, Double valor, String status, String dataFormatada) {
        this.entregadorId = entregadorId;
        this.tipo = tipo;
        this.descricao = descricao;
        this.valor = valor;
        this.status = status;
        this.dataFormatada = dataFormatada;
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public Long getEntregadorId() { return entregadorId; }
    public void setEntregadorId(Long entregadorId) { this.entregadorId = entregadorId; }
    public String getTipo() { return tipo; }
    public void setTipo(String tipo) { this.tipo = tipo; }
    public String getDescricao() { return descricao; }
    public void setDescricao(String descricao) { this.descricao = descricao; }
    public Double getValor() { return valor; }
    public void setValor(Double valor) { this.valor = valor; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getDataFormatada() { return dataFormatada; }
    public void setDataFormatada(String dataFormatada) { this.dataFormatada = dataFormatada; }
    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
}
