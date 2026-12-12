package undf.achados_api.controller;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import undf.achados_api.model.Notificacao;
import undf.achados_api.repository.NotificacaoRepository;

@RestController
@RequestMapping("/notificacoes")
public class NotificacaoController {

    public record ContagemResponse(long naoLidas) {}

    private final NotificacaoRepository repository;

    public NotificacaoController(NotificacaoRepository repository) {
        this.repository = repository;
    }

    @GetMapping
    public List<Notificacao> listar(@AuthenticationPrincipal Jwt jwt) {
        return repository.findByUsuarioIdOrderByCriadaEmDesc(jwt.getSubject());
    }

    @GetMapping("/nao-lidas/contagem")
    public ContagemResponse contarNaoLidas(@AuthenticationPrincipal Jwt jwt) {
        return new ContagemResponse(repository.countByUsuarioIdAndLidaFalse(jwt.getSubject()));
    }

    @PatchMapping("/{id}/lida")
    public Notificacao marcarComoLida(
            @PathVariable String id,
            @AuthenticationPrincipal Jwt jwt) {
        Notificacao atual = buscarDoUsuario(id, jwt.getSubject());
        if (atual.lida()) {
            return atual;
        }
        return repository.save(new Notificacao(
                atual.id(), atual.usuarioId(), atual.tipo(), atual.titulo(),
                atual.mensagem(), atual.itemId(), atual.itemTitulo(), true, atual.criadaEm()));
    }

    @PatchMapping("/lidas")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void marcarTodasComoLidas(@AuthenticationPrincipal Jwt jwt) {
        String usuarioId = jwt.getSubject();
        List<Notificacao> atualizadas = repository.findByUsuarioIdAndLidaFalse(usuarioId).stream()
                .map(n -> new Notificacao(
                        n.id(), n.usuarioId(), n.tipo(), n.titulo(), n.mensagem(),
                        n.itemId(), n.itemTitulo(), true, n.criadaEm()))
                .toList();
        if (!atualizadas.isEmpty()) {
            repository.saveAll(atualizadas);
        }
    }

    private Notificacao buscarDoUsuario(String id, String usuarioId) {
        return repository.findByIdAndUsuarioId(id, usuarioId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Notificação não encontrada."));
    }
}
