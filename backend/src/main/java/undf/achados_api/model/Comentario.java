package undf.achados_api.model;

import java.time.Instant;

public record Comentario(String autorNome, String texto, Instant criadoEm) {}