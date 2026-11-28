package com.raiz.marketplace.config;

import com.raiz.marketplace.model.*;
import com.raiz.marketplace.repository.*;
import org.springframework.boot.CommandLineRunner;
import org.springframework.stereotype.Component;

import java.util.List;

@Component
public class DataInitializer implements CommandLineRunner {

    private final UsuarioRepository usuarioRepository;
    private final LojaRepository lojaRepository;
    private final ProdutoRepository produtoRepository;
    private final VendaDiariaRepository vendaDiariaRepository;
    private final EntregadorPerfilRepository entregadorPerfilRepository;
    private final CorridaRepository corridaRepository;
    private final HistoricoCorridaRepository historicoCorridaRepository;
    private final ExtratoCarteiraRepository extratoCarteiraRepository;
    private final PedidoRepository pedidoRepository;
    private final PedidoItemRepository pedidoItemRepository;

    public DataInitializer(UsuarioRepository usuarioRepository,
                           LojaRepository lojaRepository,
                           ProdutoRepository produtoRepository,
                           VendaDiariaRepository vendaDiariaRepository,
                           EntregadorPerfilRepository entregadorPerfilRepository,
                           CorridaRepository corridaRepository,
                           HistoricoCorridaRepository historicoCorridaRepository,
                           ExtratoCarteiraRepository extratoCarteiraRepository,
                           PedidoRepository pedidoRepository,
                           PedidoItemRepository pedidoItemRepository) {
        this.usuarioRepository = usuarioRepository;
        this.lojaRepository = lojaRepository;
        this.produtoRepository = produtoRepository;
        this.vendaDiariaRepository = vendaDiariaRepository;
        this.entregadorPerfilRepository = entregadorPerfilRepository;
        this.corridaRepository = corridaRepository;
        this.historicoCorridaRepository = historicoCorridaRepository;
        this.extratoCarteiraRepository = extratoCarteiraRepository;
        this.pedidoRepository = pedidoRepository;
        this.pedidoItemRepository = pedidoItemRepository;
    }

    @Override
    public void run(String... args) {
        // 1. Usuários Padrão
        if (usuarioRepository.count() == 0) {
            usuarioRepository.saveAll(List.of(
                    new Usuario(
                            "a0000000-0000-0000-0000-000000000001", "Ana Beatriz", "ana.beatriz@email.com",
                            "123456", "cliente", "(65) 99654-3210", "Rua das Flores, 123 • Cáceres - MT",
                            "Jardim Primavera", "Cáceres", "MT", "78200-000",
                            "https://images.unsplash.com/photo-1544005313-94ddf0286df2?auto=format&fit=crop&w=120&h=120&q=80"
                    ),
                    new Usuario(
                            "b0000000-0000-0000-0000-000000000002", "Flora Verde", "contato@floraverde.com",
                            "123456", "vendedor", "(65) 99888-1122", "Av. São João, 310 • Cáceres - MT",
                            "Centro", "Cáceres", "MT", "78200-000",
                            "https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?auto=format&fit=crop&w=120&h=120&q=80"
                    ),
                    new Usuario(
                            "c0000000-0000-0000-0000-000000000003", "Lucas Motoboy", "lucas.motoboy@email.com",
                            "123456", "entregador", "(65) 99876-5432", "Rua Cuiabá, 789 • Cáceres - MT",
                            "Centro", "Cáceres", "MT", "78200-000",
                            "https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=120&h=120&q=80"
                    )
            ));
        }

        // 2. Loja Flora Verde
        if (lojaRepository.count() == 0) {
            Loja loja = new Loja();
            loja.setNome("Flora Verde");
            loja.setTagline("Plantas que transformam espaços");
            loja.setDescricao("Especializada em plantas de interior, vasos de cerâmica artesanal e substratos nobres em Cáceres - MT.");
            loja.setHorarioFuncionamento("Seg–Sáb, 08:00–18:00");
            loja.setEndereco("Av. São João, 310 • Cáceres - MT");
            loja.setCnpj("12.345.678/0001-90");
            loja.setFaturamentoMensal(1250.00);
            loja.setFaturamentoCrescimentoPct(12.0);
            loja.setVisualizacoesVitrine(342);
            lojaRepository.save(loja);
        }

        // 3. Produtos Oficiais
        if (produtoRepository.count() == 0) {
            criarProduto("Costela de Adão", "plantas", 79.90, "🌿", "Interior", 4.8, 120, 14,
                    "Planta de interior de folhagem marcante, ideal para ambientes com luz indireta. Acrescenta um toque tropical e elegante ao espaço.",
                    "Manter em luz indireta, regar quando a camada superficial do substrato estiver seca e evitar encharcamento.", "Médio porte", true);

            criarProduto("Zamioculca", "plantas", 49.90, "🌱", "Fácil cuidado", 4.9, 86, 18,
                    "Espécie resistente e indicada para quem busca uma planta de baixa manutenção, com folhas brilhantes e crescimento compacto.",
                    "Tolera meia-sombra. Regar moderadamente, deixando o substrato secar entre as regas.", "Pequeno porte", true);

            criarProduto("Lírio da Paz", "plantas", 49.90, "🌾", "Interior", 4.7, 73, 9,
                    "Planta ornamental de interior com folhagem verde intensa e flores claras, adequada para ambientes protegidos do sol direto.",
                    "Prefere luz filtrada e substrato levemente úmido. Evitar exposição prolongada ao sol forte.", "Médio porte", true);

            criarProduto("Jiboia", "plantas", 39.90, "🍃", "Pendente", 4.9, 142, 22,
                    "Planta pendente versátil, indicada para prateleiras e vasos suspensos. Possui crescimento rápido em condições adequadas.",
                    "Luz indireta ou meia-sombra. Regas moderadas, sem manter o solo constantemente encharcado.", "Pequeno porte", true);

            criarProduto("Vaso de Cerâmica Terracota", "vasos", 34.90, "🏺", "Cerâmica", 4.8, 54, 31,
                    "Vaso decorativo de cerâmica artesanal para plantas de pequeno e médio porte, com acabamento neutro e uso em ambientes internos.",
                    "Manusear com cuidado para evitar impactos. Conferir drenagem conforme a necessidade da espécie cultivada.", "Médio porte", true);

            criarProduto("Substrato Orgânico Premium", "insumos", 19.90, "🧺", "Orgânico", 4.6, 61, 40,
                    "Mistura pronta para uso em vasos e jardineiras, desenvolvida para oferecer estrutura e matéria orgânica ao cultivo.",
                    "Armazenar em local seco e protegido. Utilizar conforme a necessidade da espécie e do recipiente.", "Pacote 2 kg", false);

            criarProduto("Kit de Jardinagem Manual", "ferramentas", 59.90, "🧰", "3 peças", 4.8, 47, 15,
                    "Conjunto básico para manutenção de vasos e pequenos jardins, composto por ferramentas manuais para plantio e cuidado.",
                    "Limpar e secar as ferramentas após o uso. Guardar em local protegido da umidade.", "Kit compacto", false);

            criarProduto("Cachepô Artesanal", "vasos", 44.90, "🪴", "Decorativo", 4.7, 39, 11,
                    "Cachepô decorativo para composição de ambientes internos, pensado para acomodar vasos menores e valorizar a apresentação da planta.",
                    "Evitar contato prolongado com água. Utilize um vaso interno para facilitar a drenagem.", "Médio porte", true);
        }

        // 4. Vendas Diárias
        if (vendaDiariaRepository.count() == 0) {
            vendaDiariaRepository.saveAll(List.of(
                    new VendaDiaria(1L, "Seg", 240.00),
                    new VendaDiaria(1L, "Ter", 180.00),
                    new VendaDiaria(1L, "Qua", 320.00),
                    new VendaDiaria(1L, "Qui", 290.00),
                    new VendaDiaria(1L, "Sex", 450.00),
                    new VendaDiaria(1L, "Sáb", 520.00),
                    new VendaDiaria(1L, "Dom", 150.00)
            ));
        }

        // 5. Entregador Perfil
        if (entregadorPerfilRepository.count() == 0) {
            EntregadorPerfil p = new EntregadorPerfil();
            p.setNome("Lucas Motoboy");
            p.setTelefone("(65) 99876-5432");
            p.setVeiculo("Honda CG 160 Fan - Placa QRA-4210");
            p.setOnline(true);
            p.setSaldoCarteira(245.30);
            p.setChavePix("lucas.motoboy@email.com");
            p.setTotalCorridasHoje(3);
            p.setGanhosHoje(46.40);
            entregadorPerfilRepository.save(p);
        }

        // 6. Corridas Iniciais
        if (corridaRepository.count() == 0) {
            criarCorrida(5842L, "2,1 km", 12.50, "Floricultura Verde Vida", "Rua das Flores, 123 • Cáceres - MT",
                    "Jardim Primavera", "Rua Ipê, 456 • Cáceres - MT", "Costela de Adão", 1L, true, "Médio porte",
                    "Manter a planta em pé e evitar exposição direta ao sol.", "Disponível", 0);

            criarCorrida(5841L, "4,8 km", 18.90, "Viveiro Raízes", "Av. Getúlio Vargas, 321 • Cáceres - MT",
                    "Centro", "Rua Cuiabá, 789 • Cáceres - MT", "Zamioculca", 2L, true, "Pequeno porte",
                    "Transportar o vaso em posição estável e sem pressionar a folhagem.", "Disponível", 0);

            criarCorrida(5839L, "3,6 km", 15.00, "Casa Botânica", "Rua Tiradentes, 119 • Cáceres - MT",
                    "Jardim Guanabara", "Rua 13 de Junho, 402 • Cáceres - MT", "Substrato Orgânico Premium", 6L, false, "Pacote 2 kg",
                    "Conferir se a embalagem está lacrada antes da coleta.", "Disponível", 0);
        }

        // 7. Histórico & Extrato
        if (historicoCorridaRepository.count() == 0) {
            historicoCorridaRepository.saveAll(List.of(
                    new HistoricoCorrida(5837L, 1L, 9.50, "Cancelada", "Ontem, 10:10"),
                    new HistoricoCorrida(5835L, 1L, 22.00, "Concluída", "12/09/2026")
            ));
        }

        if (extratoCarteiraRepository.count() == 0) {
            extratoCarteiraRepository.saveAll(List.of(
                    new ExtratoCarteira(1L, "ganho_corrida", "Entrega #5835 • Kit de Jardinagem", 22.00, "Concluído", "12/09/2026"),
                    new ExtratoCarteira(1L, "saque_pix", "Transferência Pix para chave cadastrada", -50.00, "Concluído", "10/09/2026")
            ));
        }

        // 8. Pedidos Iniciais
        if (pedidoRepository.count() == 0) {
            Pedido p1 = new Pedido();
            p1.setId(12345L);
            p1.setClienteId("a0000000-0000-0000-0000-000000000001");
            p1.setClienteNome("Ana Beatriz");
            p1.setDataFormatada("Hoje, 14:30");
            p1.setStatus("Em preparação");
            p1.setTimelineStep(1);
            p1.setSubtotal(114.80);
            p1.setFrete(15.00);
            p1.setTotal(129.80);
            p1.setFormaPagamento("Cartão de Crédito");
            p1.setEnderecoEntrega("Rua das Flores, 123 • Cáceres - MT");
            pedidoRepository.save(p1);

            Pedido p2 = new Pedido();
            p2.setId(12344L);
            p2.setClienteId("a0000000-0000-0000-0000-000000000001");
            p2.setClienteNome("Carlos M. Silva");
            p2.setDataFormatada("Ontem, 11:20");
            p2.setStatus("Em transporte");
            p2.setTimelineStep(2);
            p2.setSubtotal(49.90);
            p2.setFrete(15.00);
            p2.setTotal(64.90);
            p2.setFormaPagamento("Pix");
            p2.setEnderecoEntrega("Av. São João, 310 • Cáceres - MT");
            pedidoRepository.save(p2);

            Pedido p3 = new Pedido();
            p3.setId(12343L);
            p3.setClienteId("a0000000-0000-0000-0000-000000000001");
            p3.setClienteNome("Juliana Pereira");
            p3.setDataFormatada("09/09/2026 • 16:45");
            p3.setStatus("Entregue");
            p3.setTimelineStep(3);
            p3.setSubtotal(159.80);
            p3.setFrete(15.00);
            p3.setTotal(174.80);
            p3.setFormaPagamento("Cartão de Crédito");
            p3.setEnderecoEntrega("Rua dos Ipês, 88 • Cáceres - MT");
            p3.setAvaliacaoNota(5);
            p3.setAvaliacaoComentario("Plantas chegaram impecáveis e super hidratadas!");
            pedidoRepository.save(p3);

            pedidoItemRepository.saveAll(List.of(
                    new PedidoItem(p1, 1L, "Costela de Adão", 1, 79.90, "🌿"),
                    new PedidoItem(p1, 5L, "Vaso de Cerâmica Terracota", 1, 34.90, "🏺"),
                    new PedidoItem(p2, 2L, "Zamioculca", 1, 49.90, "🌱"),
                    new PedidoItem(p3, 1L, "Costela de Adão", 2, 79.90, "🌿")
            ));
        }
    }

    private void criarProduto(String nome, String categoria, Double preco, String emoji, String tag, Double rating, Integer reviews, Integer estoque, String descricao, String cuidados, String porte, boolean fragil) {
        Produto p = new Produto();
        p.setNome(nome);
        p.setCategoria(categoria);
        p.setVendedorNome("Flora Verde");
        p.setPreco(preco);
        p.setEmoji(emoji);
        p.setTag(tag);
        p.setRating(rating);
        p.setReviews(reviews);
        p.setEstoque(estoque);
        p.setAtivo(true);
        p.setDescricao(descricao);
        p.setCuidados(cuidados);
        p.setPorte(porte);
        p.setFragil(fragil);
        produtoRepository.save(p);
    }

    private void criarCorrida(Long id, String distancia, Double valor, String coletaLoja, String coletaEndereco, String entregaDestino, String entregaEndereco, String itemDescricao, Long produtoId, boolean fragil, String porte, String notaInstrucao, String status, int etapaAtual) {
        Corrida c = new Corrida();
        c.setId(id);
        c.setDistancia(distancia);
        c.setValor(valor);
        c.setColetaLoja(coletaLoja);
        c.setColetaEndereco(coletaEndereco);
        c.setEntregaDestino(entregaDestino);
        c.setEntregaEndereco(entregaEndereco);
        c.setItemDescricao(itemDescricao);
        c.setProdutoId(produtoId);
        c.setFragil(fragil);
        c.setPorte(porte);
        c.setNotaInstrucao(notaInstrucao);
        c.setStatus(status);
        c.setEtapaAtual(etapaAtual);
        corridaRepository.save(c);
    }
}
