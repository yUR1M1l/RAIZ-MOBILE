package com.raiz.marketplace.dto;

public class EtapaUpdateDTO {
    private Integer etapaAtual;
    private String status;
    private Boolean checklistVasoOk;
    private Boolean checklistFolhagemOk;
    private Boolean checklistEntregaOk;

    public Integer getEtapaAtual() { return etapaAtual; }
    public void setEtapaAtual(Integer etapaAtual) { this.etapaAtual = etapaAtual; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public Boolean getChecklistVasoOk() { return checklistVasoOk; }
    public void setChecklistVasoOk(Boolean checklistVasoOk) { this.checklistVasoOk = checklistVasoOk; }
    public Boolean getChecklistFolhagemOk() { return checklistFolhagemOk; }
    public void setChecklistFolhagemOk(Boolean checklistFolhagemOk) { this.checklistFolhagemOk = checklistFolhagemOk; }
    public Boolean getChecklistEntregaOk() { return checklistEntregaOk; }
    public void setChecklistEntregaOk(Boolean checklistEntregaOk) { this.checklistEntregaOk = checklistEntregaOk; }
}
