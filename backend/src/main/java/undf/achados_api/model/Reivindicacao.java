package undf.achados_api.model;

import java.time.Instant;
import java.time.LocalDate;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.CompoundIndex;
import org.springframework.data.mongodb.core.mapping.Document;

@Document("reivindicacoes")
@CompoundIndex(def = "{'solicitanteId': 1, 'itemId': 1}")
public record Reivindicacao(
        @Id String id,
        String itemId,
        String solicitanteId,
        String descricao,
        String local,
        LocalDate data,
        boolean declaracao,
        StatusReivindicacao status,
        String justificativaRecusa,
        Instant criadaEm,
        Instant atualizadaEm,
        Instant analisadaEm,
        Instant propriedadeConfirmadaEm,
        Instant concluidaEm,
        Instant canceladaEm) {}
