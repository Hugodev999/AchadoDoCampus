package undf.achados_api.controller;

import java.time.Instant;
import java.util.List;

import com.fasterxml.jackson.annotation.JsonInclude;

import undf.achados_api.model.Item;
import undf.achados_api.model.Item.ComentarioLegado;
import undf.achados_api.model.Status;
import undf.achados_api.model.Tipo;

/** Visão pública, usada inclusive quando o solicitante faz parte da equipe. */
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
        List<ComentarioLegado> comentarios,
        @JsonInclude(JsonInclude.Include.NON_NULL) List<String> imagens,
        @JsonInclude(JsonInclude.Include.NON_NULL) String protocolo) {

    public static ItemResponse from(Item item) {
        boolean achado = item.tipo() == Tipo.ENCONTRADO;
        return new ItemResponse(
                item.id(), item.autorId(), item.autorNome(), item.tipo(), tituloPublico(item),
                descricaoPublica(item), item.local(), item.categoria(), item.status(), item.criadoEm(),
                comentariosPublicos(item), achado ? null : item.imagens(), item.protocolo());
    }

    static List<ComentarioLegado> comentariosPublicos(Item item) {
        return item.tipo() == Tipo.PERDIDO && item.status() != Status.RESOLVIDO
                ? item.comentarios() : List.of();
    }

    static String tituloPublico(Item item) {
        return achadoLegado(item) ? "Item encontrado" : item.titulo();
    }

    static String descricaoPublica(Item item) {
        return achadoLegado(item) ? "" : item.descricao();
    }

    private static boolean achadoLegado(Item item) {
        return item.tipo() == Tipo.ENCONTRADO && item.protocolo() == null;
    }
}
