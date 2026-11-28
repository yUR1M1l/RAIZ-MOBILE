package com.raiz.marketplace.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "historico_corridas")
public class HistoricoCorrida {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false)
    private Long corridaId;

    private Long entregadorId = 1L;

    @Column(nullable = false)
    private Double valor;

    @Column(nullable = false, length = 50)
    private String status = "Concluída";

    @Column(nullable = false, length = 50)
    private String dataFormatada;

    private LocalDateTime createdAt = LocalDateTime.now();

    public HistoricoCorrida() {}

    public HistoricoCorrida(Long corridaId, Long entregadorId, Double valor, String status, String dataFormatada) {
        this.corridaId = corridaId;
        this.entregadorId = entregadorId;
        this.valor = valor;
        this.status = status;
        this.dataFormatada = dataFormatada;
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public Long getCorridaId() { return corridaId; }
    public void setCorridaId(Long corridaId) { this.corridaId = corridaId; }
    public Long getEntregadorId() { return entregadorId; }
    public void setEntregadorId(Long entregadorId) { this.entregadorId = entregadorId; }
    public Double getValor() { return valor; }
    public void setValor(Double valor) { this.valor = valor; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getDataFormatada() { return dataFormatada; }
    public void setDataFormatada(String dataFormatada) { this.dataFormatada = dataFormatada; }
    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
}
