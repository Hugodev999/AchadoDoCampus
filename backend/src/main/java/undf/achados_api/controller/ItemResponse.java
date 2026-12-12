package undf.achados_api.controller;

import java.time.Instant;
import java.util.List;
import java.util.Objects;

import undf.achados_api.model.Comentario;
import undf.achados_api.model.Item;
import undf.achados_api.model.Status;
import undf.achados_api.model.Tipo;

/** Resposta pública do item; fotos de itens encontrados só aparecem para o autor. */
public record ItemResponse(
        String id,
        String autorId,
        String autorNome,
        Tipo tipo,
        String titulo,
        String descricao,
        String local,
        String categoria,
        Status status,
        Instant criadoEm,
        List<Comentario> comentarios,
        List<String> imagens) {

    public static ItemResponse from(Item item, String usuarioAtualId) {
        boolean podeVerImagens = item.tipo() == Tipo.PERDIDO
                || Objects.equals(item.autorId(), usuarioAtualId);
        return new ItemResponse(
                item.id(), item.autorId(), item.autorNome(), item.tipo(), item.titulo(),
                item.descricao(), item.local(), item.categoria(), item.status(), item.criadoEm(),
                item.comentarios(), podeVerImagens ? item.imagens() : List.of());
    }
}
