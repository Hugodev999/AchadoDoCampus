package undf.achados_api.controller;

import java.time.LocalDate;

import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record NovaReivindicacaoRequest(
        @NotBlank String itemId,
        @NotBlank @Size(max = 280) String descricao,
        @NotBlank String local,
        @NotNull LocalDate data,
        @AssertTrue boolean declaracao) {}
