package undf.achados_api.controller;

import java.time.Instant;
import java.time.LocalDate;

import undf.achados_api.model.Reivindicacao;
import undf.achados_api.model.StatusReivindicacao;

public record ReivindicacaoResponse(
        String id, String itemId, String solicitanteId, String descricao, String local, LocalDate data,
        boolean declaracao, StatusReivindicacao status, String justificativaRecusa, Instant criadaEm,
        Instant atualizadaEm, Instant analisadaEm, Instant propriedadeConfirmadaEm, Instant concluidaEm,
        Instant canceladaEm) {

    public static ReivindicacaoResponse from(Reivindicacao r) {
        return new ReivindicacaoResponse(r.id(), r.itemId(), r.solicitanteId(), r.descricao(), r.local(),
                r.data(), r.declaracao(), r.status(), r.justificativaRecusa(), r.criadaEm(), r.atualizadaEm(),
                r.analisadaEm(), r.propriedadeConfirmadaEm(), r.concluidaEm(), r.canceladaEm());
    }
}
