package undf.achados_api.model;

import java.time.Instant;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.Indexed;
import org.springframework.data.mongodb.core.mapping.Document;

@Document("usuarios")
public record Usuario(
        @Id String id,
        String nome,
        @Indexed(unique = true) String email,
        String senhaHash,
        Instant criadoEm,
        String fotoPerfil,
        Perfil perfil) {

    public Usuario {
        perfil = perfil == null ? Perfil.USUARIO : perfil;
    }
}
