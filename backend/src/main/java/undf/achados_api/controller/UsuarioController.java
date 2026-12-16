package undf.achados_api.controller;

import java.time.Instant;
import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import undf.achados_api.model.Item;
import undf.achados_api.model.Perfil;
import undf.achados_api.model.Usuario;
import undf.achados_api.repository.ComentarioRepository;
import undf.achados_api.repository.ItemRepository;
import undf.achados_api.repository.NotificacaoRepository;
import undf.achados_api.repository.UsuarioRepository;
import undf.achados_api.service.ItensPerfilService;
import undf.achados_api.storage.ImagemStorageService;

@RestController
@RequestMapping("/usuarios")
public class UsuarioController {

    public record PerfilResponse(
            String id, String nome, String email, String fotoPerfil, Instant criadoEm, Perfil perfil) {}

    public record AtualizarPerfilRequest(
            @NotBlank @Size(max = 100) String nome,
            @NotBlank @Email String email,
            @NotBlank String senhaAtual) {}

    public record AlterarSenhaRequest(
            @NotBlank String senhaAtual,
            @NotBlank @Size(min = 6, max = 72) String novaSenha) {}

    public record ExcluirContaRequest(@NotBlank String senhaAtual) {}

    private final UsuarioRepository usuarios;
    private final ItemRepository itens;
    private final NotificacaoRepository notificacoes;
    private final ComentarioRepository comentarios;
    private final PasswordEncoder encoder;
    private final ImagemStorageService imagens;
    private final ItensPerfilService itensPerfil;

    public UsuarioController(
            UsuarioRepository usuarios,
            ItemRepository itens,
            NotificacaoRepository notificacoes,
            ComentarioRepository comentarios,
            PasswordEncoder encoder,
            ImagemStorageService imagens,
            ItensPerfilService itensPerfil) {
        this.usuarios = usuarios;
        this.itens = itens;
        this.notificacoes = notificacoes;
        this.comentarios = comentarios;
        this.encoder = encoder;
        this.imagens = imagens;
        this.itensPerfil = itensPerfil;
    }

    @GetMapping("/me")
    public PerfilResponse meuPerfil(@AuthenticationPrincipal Jwt jwt) {
        return resposta(buscarUsuario(jwt.getSubject()));
    }

    @PatchMapping("/me")
    public PerfilResponse atualizarPerfil(
            @AuthenticationPrincipal Jwt jwt,
            @Valid @RequestBody AtualizarPerfilRequest req) {
        Usuario atual = buscarUsuario(jwt.getSubject());
        validarSenha(atual, req.senhaAtual());

        String email = req.email().trim().toLowerCase();
        if (!email.equalsIgnoreCase(atual.email()) && usuarios.existsByEmail(email)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Este e-mail já está em uso.");
        }

        Usuario atualizado = new Usuario(
                atual.id(), req.nome().trim(), email, atual.senhaHash(), atual.criadoEm(), atual.fotoPerfil(),
                atual.perfil());
        return resposta(usuarios.save(atualizado));
    }

    @PatchMapping("/me/senha")
    public void alterarSenha(
            @AuthenticationPrincipal Jwt jwt,
            @Valid @RequestBody AlterarSenhaRequest req) {
        Usuario atual = buscarUsuario(jwt.getSubject());
        validarSenha(atual, req.senhaAtual());
        if (encoder.matches(req.novaSenha(), atual.senhaHash())) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "A nova senha deve ser diferente da senha atual.");
        }
        usuarios.save(new Usuario(
                atual.id(), atual.nome(), atual.email(), encoder.encode(req.novaSenha()),
                atual.criadoEm(), atual.fotoPerfil(), atual.perfil()));
    }

    @PostMapping(value = "/me/foto", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public PerfilResponse atualizarFoto(
            @AuthenticationPrincipal Jwt jwt,
            @RequestPart("foto") MultipartFile foto) {
        Usuario atual = buscarUsuario(jwt.getSubject());
        List<String> salvas = imagens.salvar(List.of(foto));
        if (salvas.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Selecione uma imagem válida.");
        }
        Usuario atualizado = new Usuario(
                atual.id(), atual.nome(), atual.email(), atual.senhaHash(), atual.criadoEm(), salvas.get(0),
                atual.perfil());
        Usuario salvo = usuarios.save(atualizado);
        if (atual.fotoPerfil() != null && !atual.fotoPerfil().equals(salvas.get(0))) {
            imagens.excluir(atual.fotoPerfil());
        }
        return resposta(salvo);
    }

    @DeleteMapping("/me")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void excluirConta(
            @AuthenticationPrincipal Jwt jwt,
            @Valid @RequestBody ExcluirContaRequest req) {
        Usuario usuario = buscarUsuario(jwt.getSubject());
        validarSenha(usuario, req.senhaAtual());

        List<Item> itensDoUsuario = itens.findByAutorId(usuario.id());
        List<String> idsItens = itensDoUsuario.stream().map(Item::id).toList();
        if (!idsItens.isEmpty()) {
            notificacoes.deleteByItemIdIn(idsItens);
        }
        notificacoes.deleteByUsuarioId(usuario.id());

        for (Item item : itensDoUsuario) {
            if (item.imagens() != null) {
                item.imagens().forEach(imagens::excluir);
            }
        }
        itens.deleteAll(itensDoUsuario);
        if (!idsItens.isEmpty()) {
            comentarios.deleteByItemIdIn(idsItens);
        }
        imagens.excluir(usuario.fotoPerfil());
        usuarios.deleteById(usuario.id());
        comentarios.deleteByAutorId(usuario.id());
        itensPerfil.excluirSalvosDaConta(usuario.id(), idsItens);
    }

    private Usuario buscarUsuario(String id) {
        return usuarios.findById(id).orElseThrow(() ->
                new ResponseStatusException(HttpStatus.NOT_FOUND, "Conta não encontrada."));
    }

    private void validarSenha(Usuario usuario, String senha) {
        if (!encoder.matches(senha, usuario.senhaHash())) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "A senha atual está incorreta.");
        }
    }

    private PerfilResponse resposta(Usuario usuario) {
        return new PerfilResponse(
                usuario.id(), usuario.nome(), usuario.email(), usuario.fotoPerfil(), usuario.criadoEm(),
                usuario.perfil());
    }
}
