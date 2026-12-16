package undf.achados_api.service;

import java.time.Instant;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Stream;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import undf.achados_api.controller.ComentarioResponse;
import undf.achados_api.model.Comentario;
import undf.achados_api.model.Item;
import undf.achados_api.model.Status;
import undf.achados_api.model.Tipo;
import undf.achados_api.model.Usuario;
import undf.achados_api.repository.ComentarioRepository;
import undf.achados_api.repository.ItemRepository;
import undf.achados_api.repository.UsuarioRepository;

@Service
public class ComentarioService {

    private final ComentarioRepository comentarios;
    private final ItemRepository itens;
    private final UsuarioRepository usuarios;

    public ComentarioService(ComentarioRepository comentarios, ItemRepository itens, UsuarioRepository usuarios) {
        this.comentarios = comentarios;
        this.itens = itens;
        this.usuarios = usuarios;
    }

    public List<ComentarioResponse> listar(String itemId) {
        Item item = perdidoAberto(itemId);
        List<Comentario> atuais = comentarios.findByItemIdOrderByCriadoEmAsc(itemId);
        List<String> ids = atuais.stream().map(Comentario::autorId).distinct().toList();
        Map<String, String> nomes = new HashMap<>();
        if (!ids.isEmpty()) {
            usuarios.findAllById(ids).forEach(usuario -> nomes.put(usuario.id(), usuario.nome()));
        }
        return Stream.concat(
                item.comentarios().stream().map(legado -> new ComentarioResponse(
                        null, itemId, null, legado.autorNome(), legado.texto(), legado.criadoEm(), null)),
                atuais.stream().map(comentario -> ComentarioResponse.from(comentario,
                        nomes.getOrDefault(comentario.autorId(), "Conta excluída"))))
                .sorted(Comparator.comparing(ComentarioResponse::criadoEm,
                        Comparator.nullsLast(Comparator.naturalOrder())))
                .toList();
    }

    public ComentarioResponse criar(String itemId, String autorId, String texto, String respostaA) {
        perdidoAberto(itemId);
        Usuario autor = usuarios.findById(autorId).orElseThrow(() ->
                new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Conta não encontrada."));
        if (respostaA != null) {
            comentarios.findById(respostaA)
                    .filter(pai -> pai.itemId().equals(itemId) && pai.respostaA() == null)
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST,
                            "Selecione um comentário deste item para responder."));
        }
        Comentario salvo = comentarios.insert(
                new Comentario(null, itemId, autorId, texto.strip(), Instant.now(), respostaA));
        return ComentarioResponse.from(salvo, autor.nome());
    }

    private Item perdidoAberto(String id) {
        Item item = itens.findById(id).orElseThrow(() ->
                new ResponseStatusException(HttpStatus.NOT_FOUND, "Item não encontrado."));
        if (item.tipo() != Tipo.PERDIDO) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Comentários são exclusivos de itens perdidos.");
        }
        if (item.status() == Status.RESOLVIDO) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "O item perdido já está resolvido.");
        }
        return item;
    }
}
