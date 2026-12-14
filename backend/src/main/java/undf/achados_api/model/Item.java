package undf.achados_api.model;

import java.time.Instant;
import java.util.List;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;

@Document("itens")
public record Item(
        @Id String id,
        String autorId,
        String autorNome,
        Tipo tipo,
        String titulo,
        String descricao,
        String local,
        String categoria,
        Status status,
        Instant criadoEm,
        List<ComentarioLegado> comentarios,
        List<String> imagens,
        String protocolo,
        String marca,
        String cor,
        String formato,
        String sinaisParticulares) {

    public Item {
        comentarios = comentarios == null ? List.of() : List.copyOf(comentarios);
        imagens = imagens == null ? List.of() : List.copyOf(imagens);
    }

    public record ComentarioLegado(String autorNome, String texto, Instant criadoEm) {}
}
