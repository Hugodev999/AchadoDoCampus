package undf.achados_api.model;

import java.time.Instant;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.Indexed;
import org.springframework.data.mongodb.core.mapping.Document;

@Document("notificacoes")
public record Notificacao(
        @Id String id,
        @Indexed String usuarioId,
        TipoNotificacao tipo,
        String titulo,
        String mensagem,
        String itemId,
        String itemTitulo,
        boolean lida,
        @Indexed Instant criadaEm) {}
