package com.raiz.marketplace.controller;

import com.raiz.marketplace.dto.EtapaUpdateDTO;
import com.raiz.marketplace.dto.SaquePixDTO;
import com.raiz.marketplace.model.*;
import com.raiz.marketplace.service.EntregadorService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/entregador")
@Tag(name = "Entregador Parceiro", description = "Gestão de corridas, GPS, checklists botânicos, carteira Pix e extrato")
public class EntregadorController {

    private final EntregadorService entregadorService;

    public EntregadorController(EntregadorService entregadorService) {
        this.entregadorService = entregadorService;
    }

    // Perfil
    @GetMapping("/perfil")
    @Operation(summary = "Obter perfil do entregador (Lucas Motoboy)")
    public ResponseEntity<EntregadorPerfil> obterPerfil() {
        EntregadorPerfil p = entregadorService.obterPerfil();
        return p != null ? ResponseEntity.ok(p) : ResponseEntity.notFound().build();
    }

    @PatchMapping("/perfil/status")
    @Operation(summary = "Alternar status Online/Offline")
    public ResponseEntity<EntregadorPerfil> toggleOnline(@RequestBody Map<String, Boolean> body) {
        Boolean online = body.get("online");
        return ResponseEntity.ok(entregadorService.toggleStatusOnline(online));
    }

    // Corridas
    @GetMapping("/corridas")
    @Operation(summary = "Listar corridas disponíveis ou em andamento")
    public List<Corrida> listarCorridas(@RequestParam(required = false) String status) {
        return entregadorService.listarCorridas(status);
    }

    @GetMapping("/corridas/{id}")
    @Operation(summary = "Obter detalhes da rota GPS e instruções botânicas da corrida")
    public ResponseEntity<Corrida> obterCorrida(@PathVariable Long id) {
        Corrida c = entregadorService.obterCorrida(id);
        return c != null ? ResponseEntity.ok(c) : ResponseEntity.notFound().build();
    }

    @PostMapping("/corridas/{id}/aceitar")
    @Operation(summary = "Aceitar corrida para entrega")
    public ResponseEntity<Corrida> aceitarCorrida(@PathVariable Long id) {
        Corrida c = entregadorService.aceitarCorrida(id);
        return c != null ? ResponseEntity.ok(c) : ResponseEntity.notFound().build();
    }

    @PatchMapping("/corridas/{id}/etapa")
    @Operation(summary = "Atualizar etapa da rota (0 a 3) e checklists botânicos")
    public ResponseEntity<Corrida> atualizarEtapa(@PathVariable Long id, @RequestBody EtapaUpdateDTO dto) {
        Corrida c = entregadorService.atualizarEtapa(id, dto);
        return c != null ? ResponseEntity.ok(c) : ResponseEntity.notFound().build();
    }

    // Carteira & Saque Pix
    @GetMapping("/carteira")
    @Operation(summary = "Consultar saldo, ganhos do dia e extrato financeiro da carteira")
    public ResponseEntity<Map<String, Object>> obterCarteira() {
        return ResponseEntity.ok(entregadorService.obterCarteira());
    }

    @PostMapping("/carteira/saque")
    @Operation(summary = "Solicitar saque instantâneo via Pix")
    public ResponseEntity<Map<String, Object>> solicitarSaque(@RequestBody SaquePixDTO dto) {
        Map<String, Object> res = entregadorService.solicitarSaquePix(dto);
        if (res.containsKey("erro")) {
            return ResponseEntity.badRequest().body(res);
        }
        return ResponseEntity.ok(res);
    }

    // Histórico
    @GetMapping("/historico")
    @Operation(summary = "Listar histórico de corridas finalizadas ou canceladas")
    public List<HistoricoCorrida> obterHistorico() {
        return entregadorService.obterHistorico();
    }
}
