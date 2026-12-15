package undf.achados_api.controller;

import java.time.Instant;

import com.fasterxml.jackson.annotation.JsonInclude;

import undf.achados_api.model.Comentario;

public record ComentarioResponse(
        String id, String itemId, String autorId, String autorNome, String texto, Instant criadoEm,
        @JsonInclude(JsonInclude.Include.NON_NULL) String respostaA) {

    public static ComentarioResponse from(Comentario comentario, String autorNome) {
        return new ComentarioResponse(comentario.id(), comentario.itemId(), comentario.autorId(), autorNome,
                comentario.texto(), comentario.criadoEm(), comentario.respostaA());
    }
}
