package com.raiz.marketplace.dto;

import java.util.List;

public class PedidoRequestDTO {

    private Long id;
    private String clienteNome;
    private String dataFormatada;
    private Double subtotal;
    private Double frete = 15.0;
    private Double total;
    private String formaPagamento = "Pix";
    private String enderecoEntrega;
    private List<ItemDTO> itens;

    public static class ItemDTO {
        private Long produtoId;
        private String produtoNome;
        private Integer quantidade = 1;
        private Double precoUnitario;
        private String emoji = "🌿";

        public Long getProdutoId() { return produtoId; }
        public void setProdutoId(Long produtoId) { this.produtoId = produtoId; }
        public String getProdutoNome() { return produtoNome; }
        public void setProdutoNome(String produtoNome) { this.produtoNome = produtoNome; }
        public Integer getQuantidade() { return quantidade; }
        public void setQuantidade(Integer quantidade) { this.quantidade = quantidade; }
        public Double getPrecoUnitario() { return precoUnitario; }
        public void setPrecoUnitario(Double precoUnitario) { this.precoUnitario = precoUnitario; }
        public String getEmoji() { return emoji; }
        public void setEmoji(String emoji) { this.emoji = emoji; }
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public String getClienteNome() { return clienteNome; }
    public void setClienteNome(String clienteNome) { this.clienteNome = clienteNome; }
    public String getDataFormatada() { return dataFormatada; }
    public void setDataFormatada(String dataFormatada) { this.dataFormatada = dataFormatada; }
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
    public List<ItemDTO> getItens() { return itens; }
    public void setItens(List<ItemDTO> itens) { this.itens = itens; }
}
