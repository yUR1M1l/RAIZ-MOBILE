package com.raiz.marketplace.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "corridas")
public class Corrida {

    @Id
    private Long id; // Mesmo ID do Pedido

    @Column(length = 30)
    private String distancia = "2,5 km";

    @Column(nullable = false)
    private Double valor = 15.00;

    @Column(length = 150)
    private String coletaLoja = "Flora Verde";

    @Column(columnDefinition = "TEXT")
    private String coletaEndereco = "Av. São João, 310 • Cáceres - MT";

    @Column(length = 150)
    private String entregaDestino = "Centro";

    @Column(nullable = false, columnDefinition = "TEXT")
    private String entregaEndereco;

    @Column(nullable = false, length = 200)
    private String itemDescricao;

    private Long produtoId;

    private Boolean fragil = true;

    @Column(length = 50)
    private String porte = "Médio porte";

    @Column(columnDefinition = "TEXT")
    private String notaInstrucao = "Manter o vaso em pé e evitar exposição direta ao sol.";

    @Column(length = 50)
    private String status = "Disponível"; // Disponível, Em andamento, Concluída, Cancelada

    private Integer etapaAtual = 0; // 0: Nova, 1: Coletada, 2: Em rota, 3: Entregue

    private Boolean checklistVasoOk = false;
    private Boolean checklistFolhagemOk = false;
    private Boolean checklistEntregaOk = false;

    private Long entregadorId;

    private LocalDateTime createdAt = LocalDateTime.now();

    public Corrida() {}

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public String getDistancia() { return distancia; }
    public void setDistancia(String distancia) { this.distancia = distancia; }
    public Double getValor() { return valor; }
    public void setValor(Double valor) { this.valor = valor; }
    public String getColetaLoja() { return coletaLoja; }
    public void setColetaLoja(String coletaLoja) { this.coletaLoja = coletaLoja; }
    public String getColetaEndereco() { return coletaEndereco; }
    public void setColetaEndereco(String coletaEndereco) { this.coletaEndereco = coletaEndereco; }
    public String getEntregaDestino() { return entregaDestino; }
    public void setEntregaDestino(String entregaDestino) { this.entregaDestino = entregaDestino; }
    public String getEntregaEndereco() { return entregaEndereco; }
    public void setEntregaEndereco(String entregaEndereco) { this.entregaEndereco = entregaEndereco; }
    public String getItemDescricao() { return itemDescricao; }
    public void setItemDescricao(String itemDescricao) { this.itemDescricao = itemDescricao; }
    public Long getProdutoId() { return produtoId; }
    public void setProdutoId(Long produtoId) { this.produtoId = produtoId; }
    public Boolean getFragil() { return fragil; }
    public void setFragil(Boolean fragil) { this.fragil = fragil; }
    public String getPorte() { return porte; }
    public void setPorte(String porte) { this.porte = porte; }
    public String getNotaInstrucao() { return notaInstrucao; }
    public void setNotaInstrucao(String notaInstrucao) { this.notaInstrucao = notaInstrucao; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public Integer getEtapaAtual() { return etapaAtual; }
    public void setEtapaAtual(Integer etapaAtual) { this.etapaAtual = etapaAtual; }
    public Boolean getChecklistVasoOk() { return checklistVasoOk; }
    public void setChecklistVasoOk(Boolean checklistVasoOk) { this.checklistVasoOk = checklistVasoOk; }
    public Boolean getChecklistFolhagemOk() { return checklistFolhagemOk; }
    public void setChecklistFolhagemOk(Boolean checklistFolhagemOk) { this.checklistFolhagemOk = checklistFolhagemOk; }
    public Boolean getChecklistEntregaOk() { return checklistEntregaOk; }
    public void setChecklistEntregaOk(Boolean checklistEntregaOk) { this.checklistEntregaOk = checklistEntregaOk; }
    public Long getEntregadorId() { return entregadorId; }
    public void setEntregadorId(Long entregadorId) { this.entregadorId = entregadorId; }
    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
}
