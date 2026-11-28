package com.raiz.marketplace.model;

import jakarta.persistence.*;

@Entity
@Table(name = "vendas_diarias")
public class VendaDiaria {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long lojaId = 1L;

    @Column(nullable = false, length = 20)
    private String diaSemana; // Seg, Ter, Qua, Qui, Sex, Sáb, Dom

    @Column(nullable = false)
    private Double valor = 0.0;

    public VendaDiaria() {}

    public VendaDiaria(Long lojaId, String diaSemana, Double valor) {
        this.lojaId = lojaId;
        this.diaSemana = diaSemana;
        this.valor = valor;
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public Long getLojaId() { return lojaId; }
    public void setLojaId(Long lojaId) { this.lojaId = lojaId; }
    public String getDiaSemana() { return diaSemana; }
    public void setDiaSemana(String diaSemana) { this.diaSemana = diaSemana; }
    public Double getValor() { return valor; }
    public void setValor(Double valor) { this.valor = valor; }
}
