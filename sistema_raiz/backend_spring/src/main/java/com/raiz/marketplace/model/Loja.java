package com.raiz.marketplace.model;

import jakarta.persistence.*;

@Entity
@Table(name = "lojas")
public class Loja {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, length = 150)
    private String nome = "Flora Verde";

    @Column(length = 255)
    private String tagline = "Plantas que transformam espaços";

    @Column(columnDefinition = "TEXT")
    private String descricao = "Especializada em plantas de interior, vasos de cerâmica artesanal e substratos nobres em Cáceres - MT.";

    @Column(length = 100)
    private String horarioFuncionamento = "Seg–Sáb, 08:00–18:00";

    @Column(columnDefinition = "TEXT")
    private String endereco = "Av. São João, 310 • Cáceres - MT";

    @Column(length = 30)
    private String cnpj = "12.345.678/0001-90";

    private Double faturamentoMensal = 1250.00;
    private Double faturamentoCrescimentoPct = 12.0;
    private Integer visualizacoesVitrine = 342;

    public Loja() {}

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public String getNome() { return nome; }
    public void setNome(String nome) { this.nome = nome; }
    public String getTagline() { return tagline; }
    public void setTagline(String tagline) { this.tagline = tagline; }
    public String getDescricao() { return descricao; }
    public void setDescricao(String descricao) { this.descricao = descricao; }
    public String getHorarioFuncionamento() { return horarioFuncionamento; }
    public void setHorarioFuncionamento(String horarioFuncionamento) { this.horarioFuncionamento = horarioFuncionamento; }
    public String getEndereco() { return endereco; }
    public void setEndereco(String endereco) { this.endereco = endereco; }
    public String getCnpj() { return cnpj; }
    public void setCnpj(String cnpj) { this.cnpj = cnpj; }
    public Double getFaturamentoMensal() { return faturamentoMensal; }
    public void setFaturamentoMensal(Double faturamentoMensal) { this.faturamentoMensal = faturamentoMensal; }
    public Double getFaturamentoCrescimentoPct() { return faturamentoCrescimentoPct; }
    public void setFaturamentoCrescimentoPct(Double faturamentoCrescimentoPct) { this.faturamentoCrescimentoPct = faturamentoCrescimentoPct; }
    public Integer getVisualizacoesVitrine() { return visualizacoesVitrine; }
    public void setVisualizacoesVitrine(Integer visualizacoesVitrine) { this.visualizacoesVitrine = visualizacoesVitrine; }
}
