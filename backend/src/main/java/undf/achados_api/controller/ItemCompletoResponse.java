package undf.achados_api.controller;

import java.time.Instant;
import java.util.List;

import undf.achados_api.model.Item;
import undf.achados_api.model.Item.ComentarioLegado;
import undf.achados_api.model.Status;
import undf.achados_api.model.Tipo;

public record ItemCompletoResponse(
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
        List<String> imagens,
        String protocolo,
        String marca,
        String cor,
        String formato,
        String sinaisParticulares) {

    static ItemCompletoResponse from(Item item) {
        return new ItemCompletoResponse(
                item.id(), item.autorId(), item.autorNome(), item.tipo(), item.titulo(), item.descricao(),
                item.local(), item.categoria(), item.status(), item.criadoEm(), ItemResponse.comentariosPublicos(item),
                item.imagens(),
                item.protocolo(), item.marca(), item.cor(), item.formato(), item.sinaisParticulares());
    }
}
