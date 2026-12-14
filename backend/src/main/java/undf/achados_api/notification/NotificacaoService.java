package undf.achados_api.notification;

import java.time.Instant;
import java.util.List;
import java.util.stream.StreamSupport;

import org.springframework.stereotype.Service;

import undf.achados_api.model.Item;
import undf.achados_api.model.Notificacao;
import undf.achados_api.model.Reivindicacao;
import undf.achados_api.model.StatusReivindicacao;
import undf.achados_api.model.Tipo;
import undf.achados_api.model.TipoNotificacao;
import undf.achados_api.model.Usuario;
import undf.achados_api.repository.NotificacaoRepository;
import undf.achados_api.repository.UsuarioRepository;

@Service
public class NotificacaoService {

    private final NotificacaoRepository notificacoes;
    private final UsuarioRepository usuarios;

    public NotificacaoService(NotificacaoRepository notificacoes, UsuarioRepository usuarios) {
        this.notificacoes = notificacoes;
        this.usuarios = usuarios;
    }

    /**
     * Avisa os demais usuários quando um novo item entra no mural do campus.
     * O autor não recebe uma notificação sobre a própria publicação.
     */
    public void avisarNovoItem(Item item) {
        Iterable<Usuario> todosUsuarios = usuarios.findAll();
        List<Notificacao> novas = StreamSupport.stream(todosUsuarios.spliterator(), false)
                .filter(usuario -> !usuario.id().equals(item.autorId()))
                .map(usuario -> construirNotificacao(
                        usuario,
                        TipoNotificacao.NOVO_ITEM,
                        item.tipo() == Tipo.PERDIDO
                                ? "Novo item perdido no campus"
                                : "Novo item encontrado no campus",
                        item.autorNome() + " publicou: " + item.titulo(),
                        item.id(),
                        item.titulo()))
                .toList();
        if (!novas.isEmpty()) {
            notificacoes.saveAll(novas);
        }
    }

    public void avisarAnalise(Reivindicacao reivindicacao, Item item) {
        boolean aprovada = reivindicacao.status() == StatusReivindicacao.APROVADA;
        String titulo = aprovada ? "Reivindicação aprovada" : "Reivindicação recusada";
        String mensagem = aprovada ? "Confira a foto do achado e confirme se o item é seu."
                : "Consulte suas reivindicações para ver a justificativa.";
        notificacoes.save(new Notificacao(null, reivindicacao.solicitanteId(),
                aprovada ? TipoNotificacao.REIVINDICACAO_APROVADA : TipoNotificacao.REIVINDICACAO_RECUSADA,
                titulo, mensagem, item.id(), item.titulo(), false, Instant.now()));
    }

    private Notificacao construirNotificacao(
            Usuario destinatario,
            TipoNotificacao tipo,
            String titulo,
            String mensagem,
            String itemId,
            String itemTitulo) {
        return new Notificacao(
                null,
                destinatario.id(),
                tipo,
                titulo,
                mensagem,
                itemId,
                itemTitulo,
                false,
                Instant.now());
    }
}
