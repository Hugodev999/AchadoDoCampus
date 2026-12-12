package undf.achados_api.controller;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import undf.achados_api.model.Tipo;

public record NovoItemRequest(
        @NotNull Tipo tipo,
        @NotBlank String titulo,
        @Size(max = MAX_DESCRICAO) String descricao,
        @NotBlank String local,
        @NotBlank String categoria,
        String marca,
        String cor,
        String formato,
        String sinaisParticulares) {

    public static final int MAX_DESCRICAO = 280;
}
