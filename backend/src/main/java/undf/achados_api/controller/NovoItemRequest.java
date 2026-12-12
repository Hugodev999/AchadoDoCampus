package undf.achados_api.controller;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import undf.achados_api.model.Tipo;

public record NovoItemRequest(
        @NotNull Tipo tipo,
        @NotBlank String titulo,
        String descricao,
        @NotBlank String local,
        @NotBlank String categoria) {}