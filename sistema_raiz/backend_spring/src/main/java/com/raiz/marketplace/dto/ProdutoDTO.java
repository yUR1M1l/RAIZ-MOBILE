package com.raiz.marketplace.dto;

public class ProdutoDTO {
    private String nome;
    private String categoria;
    private String vendedorNome = "Flora Verde";
    private Double preco;
    private String emoji = "🌿";
    private String tag;
    private Integer estoque = 10;
    private Boolean ativo = true;
    private String descricao;
    private String cuidados;
    private String porte = "Médio porte";
    private Boolean fragil = true;

    public String getNome() { return nome; }
    public void setNome(String nome) { this.nome = nome; }
    public String getCategoria() { return categoria; }
    public void setCategoria(String categoria) { this.categoria = categoria; }
    public String getVendedorNome() { return vendedorNome; }
    public void setVendedorNome(String vendedorNome) { this.vendedorNome = vendedorNome; }
    public Double getPreco() { return preco; }
    public void setPreco(Double preco) { this.preco = preco; }
    public String getEmoji() { return emoji; }
    public void setEmoji(String emoji) { this.emoji = emoji; }
    public String getTag() { return tag; }
    public void setTag(String tag) { this.tag = tag; }
    public Integer getEstoque() { return estoque; }
    public void setEstoque(Integer estoque) { this.estoque = estoque; }
    public Boolean getAtivo() { return ativo; }
    public void setAtivo(Boolean ativo) { this.ativo = ativo; }
    public String getDescricao() { return descricao; }
    public void setDescricao(String descricao) { this.descricao = descricao; }
    public String getCuidados() { return cuidados; }
    public void setCuidados(String cuidados) { this.cuidados = cuidados; }
    public String getPorte() { return porte; }
    public void setPorte(String porte) { this.porte = porte; }
    public Boolean getFragil() { return fragil; }
    public void setFragil(Boolean fragil) { this.fragil = fragil; }
}
