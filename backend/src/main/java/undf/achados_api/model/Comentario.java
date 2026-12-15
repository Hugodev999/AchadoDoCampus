package undf.achados_api.model;

import java.time.Instant;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.CompoundIndex;
import org.springframework.data.mongodb.core.index.Indexed;
import org.springframework.data.mongodb.core.mapping.Document;

@Document("comentarios")
@CompoundIndex(def = "{'itemId': 1, 'criadoEm': 1}")
public record Comentario(
        @Id String id,
        String itemId,
        @Indexed String autorId,
        String texto,
        Instant criadoEm,
        String respostaA) {}
