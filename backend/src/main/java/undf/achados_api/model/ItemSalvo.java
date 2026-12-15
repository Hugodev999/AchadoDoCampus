package undf.achados_api.model;

import java.time.Instant;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;

@Document("itensSalvos")
public record ItemSalvo(@Id String id, String usuarioId, String itemId, Instant salvoEm) {}
