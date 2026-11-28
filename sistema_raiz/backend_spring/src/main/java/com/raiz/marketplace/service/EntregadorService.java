package com.raiz.marketplace.service;

import com.raiz.marketplace.dto.EtapaUpdateDTO;
import com.raiz.marketplace.dto.SaquePixDTO;
import com.raiz.marketplace.model.*;
import com.raiz.marketplace.repository.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Service
public class EntregadorService {

    private final EntregadorPerfilRepository perfilRepository;
    private final CorridaRepository corridaRepository;
    private final HistoricoCorridaRepository historicoRepository;
    private final ExtratoCarteiraRepository extratoRepository;
    private final PedidoRepository pedidoRepository;

    public EntregadorService(EntregadorPerfilRepository perfilRepository,
                             CorridaRepository corridaRepository,
                             HistoricoCorridaRepository historicoRepository,
                             ExtratoCarteiraRepository extratoRepository,
                             PedidoRepository pedidoRepository) {
        this.perfilRepository = perfilRepository;
        this.corridaRepository = corridaRepository;
        this.historicoRepository = historicoRepository;
        this.extratoRepository = extratoRepository;
        this.pedidoRepository = pedidoRepository;
    }

    public EntregadorPerfil obterPerfil() {
        return perfilRepository.findById(1L).orElseGet(() -> perfilRepository.findAll().stream().findFirst().orElse(null));
    }

    public EntregadorPerfil toggleStatusOnline(Boolean online) {
        EntregadorPerfil p = obterPerfil();
        if (p == null) return null;
        p.setOnline(online != null ? online : !p.getOnline());
        return perfilRepository.save(p);
    }

    public List<Corrida> listarCorridas(String status) {
        if (status != null && !status.trim().equalsIgnoreCase("todas")) {
            return corridaRepository.findByStatusIgnoreCaseOrderByIdDesc(status.trim());
        }
        return corridaRepository.findAllByOrderByIdDesc();
    }

    public Corrida obterCorrida(Long id) {
        return corridaRepository.findById(id).orElse(null);
    }

    public Corrida aceitarCorrida(Long id) {
        return corridaRepository.findById(id).map(c -> {
            c.setStatus("Em andamento");
            c.setEtapaAtual(1); // Coleta
            c.setEntregadorId(1L);
            return corridaRepository.save(c);
        }).orElse(null);
    }

    @Transactional
    public Corrida atualizarEtapa(Long id, EtapaUpdateDTO dto) {
        return corridaRepository.findById(id).map(c -> {
            c.setEtapaAtual(dto.getEtapaAtual());
            if (dto.getStatus() != null) c.setStatus(dto.getStatus());
            if (dto.getChecklistVasoOk() != null) c.setChecklistVasoOk(dto.getChecklistVasoOk());
            if (dto.getChecklistFolhagemOk() != null) c.setChecklistFolhagemOk(dto.getChecklistFolhagemOk());
            if (dto.getChecklistEntregaOk() != null) c.setChecklistEntregaOk(dto.getChecklistEntregaOk());

            // Etapa 2: A caminho
            if (c.getEtapaAtual() == 2) {
                c.setStatus("Em andamento");
                pedidoRepository.findById(id).ifPresent(p -> {
                    p.setStatus("Em transporte");
                    p.setTimelineStep(2);
                    pedidoRepository.save(p);
                });
            }
            // Etapa 3: Concluída
            else if (c.getEtapaAtual() == 3 || (c.getStatus() != null && c.getStatus().equalsIgnoreCase("Concluída"))) {
                c.setStatus("Concluída");
                c.setEtapaAtual(3);

                // 1. Atualiza Pedido
                pedidoRepository.findById(id).ifPresent(p -> {
                    p.setStatus("Entregue");
                    p.setTimelineStep(3);
                    pedidoRepository.save(p);
                });

                // 2. Credita valor na carteira
                EntregadorPerfil perfil = obterPerfil();
                if (perfil != null) {
                    perfil.setSaldoCarteira(perfil.getSaldoCarteira() + c.getValor());
                    perfil.setGanhosHoje(perfil.getGanhosHoje() + c.getValor());
                    perfil.setTotalCorridasHoje(perfil.getTotalCorridasHoje() + 1);
                    perfilRepository.save(perfil);
                }

                String agora = LocalDateTime.now().format(DateTimeFormatter.ofPattern("dd/MM/yyyy • HH:mm"));

                // 3. Histórico de Corridas
                HistoricoCorrida hist = new HistoricoCorrida(c.getId(), 1L, c.getValor(), "Concluída", agora);
                historicoRepository.save(hist);

                // 4. Extrato financeiro
                ExtratoCarteira extrato = new ExtratoCarteira(1L, "ganho_corrida", "Entrega #" + c.getId() + " • " + c.getItemDescricao(), c.getValor(), "Concluído", agora);
                extratoRepository.save(extrato);
            }

            return corridaRepository.save(c);
        }).orElse(null);
    }

    // Carteira
    public Map<String, Object> obterCarteira() {
        EntregadorPerfil p = obterPerfil();
        List<ExtratoCarteira> extrato = extratoRepository.findByEntregadorIdOrderByIdDesc(1L);

        Map<String, Object> res = new HashMap<>();
        res.put("saldo", p != null ? p.getSaldoCarteira() : 0.0);
        res.put("ganhosHoje", p != null ? p.getGanhosHoje() : 0.0);
        res.put("corridasHoje", p != null ? p.getTotalCorridasHoje() : 0);
        res.put("chavePix", p != null ? p.getChavePix() : "");
        res.put("extrato", extrato);
        return res;
    }

    @Transactional
    public Map<String, Object> solicitarSaquePix(SaquePixDTO dto) {
        EntregadorPerfil p = obterPerfil();
        Map<String, Object> res = new HashMap<>();
        if (p == null) {
            res.put("erro", "Perfil não encontrado.");
            return res;
        }
        if (dto.getValor() == null || dto.getValor() <= 0) {
            res.put("erro", "Valor de saque inválido.");
            return res;
        }
        if (dto.getValor() > p.getSaldoCarteira()) {
            res.put("erro", "Saldo insuficiente.");
            return res;
        }

        p.setSaldoCarteira(p.getSaldoCarteira() - dto.getValor());
        perfilRepository.save(p);

        String agora = LocalDateTime.now().format(DateTimeFormatter.ofPattern("dd/MM/yyyy • HH:mm"));
        ExtratoCarteira extrato = new ExtratoCarteira(
                1L,
                "saque_pix",
                "Saque Pix transferido para " + (dto.getChavePix() != null ? dto.getChavePix() : p.getChavePix()),
                -dto.getValor(),
                "Concluído",
                agora
        );
        extratoRepository.save(extrato);

        res.put("status", "sucesso");
        res.put("mensagem", String.format("Saque Pix de R$ %.2f realizado com sucesso!", dto.getValor()));
        res.put("novoSaldo", p.getSaldoCarteira());
        return res;
    }

    public List<HistoricoCorrida> obterHistorico() {
        return historicoRepository.findByEntregadorIdOrderByIdDesc(1L);
    }
}
