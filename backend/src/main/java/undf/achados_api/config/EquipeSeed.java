package undf.achados_api.config;

import java.time.Instant;
import java.util.Locale;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

import undf.achados_api.model.Perfil;
import undf.achados_api.model.Usuario;
import undf.achados_api.repository.UsuarioRepository;

@Component
public class EquipeSeed implements ApplicationRunner {

    private final UsuarioRepository usuarios;
    private final PasswordEncoder encoder;
    private final String email;
    private final String senha;

    public EquipeSeed(UsuarioRepository usuarios, PasswordEncoder encoder,
            @Value("${EQUIPE_EMAIL:}") String email, @Value("${EQUIPE_SENHA:}") String senha) {
        this.usuarios = usuarios;
        this.encoder = encoder;
        this.email = email.trim().toLowerCase(Locale.ROOT);
        this.senha = senha;
    }

    @Override
    public void run(ApplicationArguments args) {
        if (email.isEmpty() && senha.isEmpty()) {
            return;
        }
        if (email.isEmpty() || senha.isBlank()) {
            throw new IllegalStateException("Defina EQUIPE_EMAIL e EQUIPE_SENHA juntos.");
        }

        Usuario atual = usuarios.findByEmail(email).orElse(null);
        if (atual == null) {
            usuarios.save(new Usuario(null, "Equipe", email, encoder.encode(senha), Instant.now(), null,
                    Perfil.EQUIPE));
        } else if (atual.perfil() != Perfil.EQUIPE) {
            // Uma conta comum com esse e-mail não pode manter a senha ao receber privilégios.
            usuarios.save(new Usuario(atual.id(), "Equipe", email, encoder.encode(senha), atual.criadoEm(), null,
                    Perfil.EQUIPE));
        }
    }
}
