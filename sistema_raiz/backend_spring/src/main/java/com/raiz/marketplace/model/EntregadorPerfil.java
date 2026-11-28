package com.raiz.marketplace.model;

import jakarta.persistence.*;

@Entity
@Table(name = "entregador_perfil")
public class EntregadorPerfil {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, length = 150)
    private String nome = "Lucas Motoboy";

    @Column(length = 30)
    private String telefone = "(65) 99876-5432";

    @Column(length = 100)
    private String veiculo = "Honda CG 160 Fan - Placa QRA-4210";

    @Column(nullable = false)
    private Boolean online = true;

    @Column(nullable = false)
    private Double saldoCarteira = 245.30;

    @Column(length = 150)
    private String chavePix = "lucas.motoboy@email.com";

    private Integer totalCorridasHoje = 3;
    private Double ganhosHoje = 46.40;

    public EntregadorPerfil() {}

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public String getNome() { return nome; }
    public void setNome(String nome) { this.nome = nome; }
    public String getTelefone() { return telefone; }
    public void setTelefone(String telefone) { this.telefone = telefone; }
    public String getVeiculo() { return veiculo; }
    public void setVeiculo(String veiculo) { this.veiculo = veiculo; }
    public Boolean getOnline() { return online; }
    public void setOnline(Boolean online) { this.online = online; }
    public Double getSaldoCarteira() { return saldoCarteira; }
    public void setSaldoCarteira(Double saldoCarteira) { this.saldoCarteira = saldoCarteira; }
    public String getChavePix() { return chavePix; }
    public void setChavePix(String chavePix) { this.chavePix = chavePix; }
    public Integer getTotalCorridasHoje() { return totalCorridasHoje; }
    public void setTotalCorridasHoje(Integer totalCorridasHoje) { this.totalCorridasHoje = totalCorridasHoje; }
    public Double getGanhosHoje() { return ganhosHoje; }
    public void setGanhosHoje(Double ganhosHoje) { this.ganhosHoje = ganhosHoje; }
}
