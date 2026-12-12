package undf.achados_api.service;

import java.time.Instant;
import java.util.List;
import java.util.function.Supplier;

import com.mongodb.MongoException;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpStatus;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;
import org.springframework.web.server.ResponseStatusException;

import undf.achados_api.controller.NovaReivindicacaoRequest;
import undf.achados_api.model.Item;
import undf.achados_api.model.Perfil;
import undf.achados_api.model.Reivindicacao;
import undf.achados_api.model.Status;
import undf.achados_api.model.StatusReivindicacao;
import undf.achados_api.model.Tipo;
import undf.achados_api.notification.NotificacaoService;
import undf.achados_api.repository.ItemRepository;
import undf.achados_api.repository.ReivindicacaoRepository;
import undf.achados_api.storage.ImagemStorageService;

@Service
public class ReivindicacaoService {

    private static final Logger auditoria = LoggerFactory.getLogger("auditoria.reivindicacoes");

    private final ReivindicacaoRepository reivindicacoes;
    private final ItemRepository itens;
    private final NotificacaoService notificacoes;
    private final ImagemStorageService imagens;
    private final TransactionTemplate transacoes;
    private final int limite;

    public ReivindicacaoService(ReivindicacaoRepository reivindicacoes, ItemRepository itens,
            NotificacaoService notificacoes, ImagemStorageService imagens, TransactionTemplate transacoes,
            @Value("${app.reivindicacoes.limite:3}") int limite) {
        if (limite < 1) {
            throw new IllegalArgumentException("O limite de reivindicações deve ser positivo.");
        }
        this.reivindicacoes = reivindicacoes;
        this.itens = itens;
        this.notificacoes = notificacoes;
        this.imagens = imagens;
        this.transacoes = transacoes;
        this.limite = limite;
    }

    public Reivindicacao criar(NovaReivindicacaoRequest req, Jwt jwt) {
        if (equipe(jwt)) {
            throw proibido("Só usuários podem reivindicar achados.");
        }
        return emTransacao(() -> {
            buscarAchado(req.itemId());
            if (reivindicacoes.bloquearCriacaoSeDisponivel(req.itemId()) == null) {
                throw conflito("O achado não está disponível para reivindicação.");
            }
            String solicitante = jwt.getSubject();
            if (reivindicacoes.contarDoSolicitanteNoItem(solicitante, req.itemId()) >= limite) {
                throw conflito("Limite de reivindicações atingido para este item.");
            }
            Instant agora = Instant.now();
            return reivindicacoes.inserir(new Reivindicacao(null, req.itemId(), solicitante,
                    req.descricao(), req.local(), req.data(), req.declaracao(), StatusReivindicacao.EM_ANALISE,
                    null, agora, agora, null, null, null, null));
        });
    }

    public List<Reivindicacao> minhas(Jwt jwt) {
        return reivindicacoes.listarDoSolicitante(jwt.getSubject());
    }

    public List<Reivindicacao> listar(Jwt jwt) {
        exigirEquipe(jwt);
        return reivindicacoes.listar();
    }

    public Reivindicacao aprovar(String id, Jwt jwt) {
        exigirEquipe(jwt);
        Reivindicacao aprovada = emTransacao(() -> {
            Reivindicacao atual = buscarDeOutroSolicitante(id, jwt);
            Item reservado = alterarItem(atual, Status.DISPONIVEL, Status.RESERVADO);
            Reivindicacao nova = alterarReivindicacao(atual, StatusReivindicacao.EM_ANALISE,
                    StatusReivindicacao.APROVADA, null);
            notificacoes.avisarAnalise(nova, reservado);
            return nova;
        });
        auditar("APROVAR", aprovada, jwt);
        return aprovada;
    }

    public Reivindicacao recusar(String id, String justificativa, Jwt jwt) {
        exigirEquipe(jwt);
        Reivindicacao recusada = emTransacao(() -> {
            Reivindicacao atual = buscarDeOutroSolicitante(id, jwt);
            Reivindicacao nova = alterarReivindicacao(atual, StatusReivindicacao.EM_ANALISE,
                    StatusReivindicacao.RECUSADA, justificativa);
            notificacoes.avisarAnalise(nova, buscarAchado(atual.itemId()));
            return nova;
        });
        auditar("RECUSAR", recusada, jwt);
        return recusada;
    }

    public Resource foto(String id, int indice, Jwt jwt) {
        Reivindicacao reivindicacao = buscar(id);
        if (!equipe(jwt)) {
            exigirSolicitante(reivindicacao, jwt);
            if (reivindicacao.status() != StatusReivindicacao.APROVADA
                    && reivindicacao.status() != StatusReivindicacao.PROPRIEDADE_CONFIRMADA) {
                throw proibido("A foto só fica disponível após a aprovação.");
            }
        }
        List<String> urls = buscarAchado(reivindicacao.itemId()).imagens();
        if (indice < 0 || indice >= urls.size()) {
            throw naoEncontrado("Foto não encontrada.");
        }
        return imagens.abrirPrivada(urls.get(indice));
    }

    public Reivindicacao confirmarPropriedade(String id, Jwt jwt) {
        Reivindicacao atual = buscar(id);
        exigirSolicitante(atual, jwt);
        return alterarReivindicacao(atual, StatusReivindicacao.APROVADA,
                StatusReivindicacao.PROPRIEDADE_CONFIRMADA, null);
    }

    public Reivindicacao negarPropriedade(String id, Jwt jwt) {
        return emTransacao(() -> {
            Reivindicacao atual = buscar(id);
            exigirSolicitante(atual, jwt);
            Reivindicacao cancelada = alterarReivindicacao(atual, StatusReivindicacao.APROVADA,
                    StatusReivindicacao.CANCELADA, null);
            alterarItem(atual, Status.RESERVADO, Status.DISPONIVEL);
            return cancelada;
        });
    }

    public Reivindicacao entregar(String id, Jwt jwt) {
        exigirEquipe(jwt);
        Reivindicacao concluida = emTransacao(() -> {
            Reivindicacao atual = buscarDeOutroSolicitante(id, jwt);
            Reivindicacao nova = alterarReivindicacao(atual, StatusReivindicacao.PROPRIEDADE_CONFIRMADA,
                    StatusReivindicacao.CONCLUIDA, null);
            alterarItem(atual, Status.RESERVADO, Status.RESOLVIDO);
            return nova;
        });
        auditar("ENTREGAR", concluida, jwt);
        return concluida;
    }

    private Item alterarItem(Reivindicacao atual, Status esperado, Status novo) {
        Item item = reivindicacoes.alterarStatusItem(atual.itemId(), esperado, novo);
        if (item == null) {
            throw conflito("O achado mudou de status.");
        }
        return item;
    }

    private Reivindicacao alterarReivindicacao(Reivindicacao atual, StatusReivindicacao esperado,
            StatusReivindicacao novo, String justificativa) {
        Reivindicacao alterada = reivindicacoes.alterarStatus(atual.id(), esperado, novo,
                justificativa, Instant.now());
        if (alterada == null) {
            throw conflito("A reivindicação não está no status esperado.");
        }
        return alterada;
    }

    private <T> T emTransacao(Supplier<T> operacao) {
        try {
            return transacoes.execute(transacao -> operacao.get());
        } catch (RuntimeException erro) {
            for (Throwable causa = erro; causa != null; causa = causa.getCause()) {
                if (causa instanceof MongoException mongo
                        && mongo.hasErrorLabel(MongoException.TRANSIENT_TRANSACTION_ERROR_LABEL)) {
                    throw conflito("O achado ou a reivindicação foi alterado simultaneamente.");
                }
            }
            throw erro;
        }
    }

    private Reivindicacao buscarDeOutroSolicitante(String id, Jwt jwt) {
        Reivindicacao atual = buscar(id);
        if (atual.solicitanteId().equals(jwt.getSubject())) {
            throw proibido("A equipe não pode analisar ou entregar a própria reivindicação.");
        }
        return atual;
    }

    private Reivindicacao buscar(String id) {
        return reivindicacoes.buscar(id).orElseThrow(() -> naoEncontrado("Reivindicação não encontrada."));
    }

    private Item buscarAchado(String id) {
        return itens.findById(id).filter(item -> item.tipo() == Tipo.ENCONTRADO)
                .orElseThrow(() -> naoEncontrado("Achado não encontrado."));
    }

    private boolean equipe(Jwt jwt) {
        return Perfil.EQUIPE.name().equals(jwt.getClaimAsString("perfil"));
    }

    private void exigirEquipe(Jwt jwt) {
        if (!equipe(jwt)) {
            throw proibido("Acesso exclusivo da equipe.");
        }
    }

    private void exigirSolicitante(Reivindicacao reivindicacao, Jwt jwt) {
        if (!reivindicacao.solicitanteId().equals(jwt.getSubject())) {
            throw proibido("Acesso exclusivo do solicitante.");
        }
    }

    private void auditar(String acao, Reivindicacao reivindicacao, Jwt jwt) {
        auditoria.info("acao={} ator={} reivindicacao={} item={}",
                acao, jwt.getSubject(), reivindicacao.id(), reivindicacao.itemId());
    }

    private ResponseStatusException proibido(String mensagem) {
        return new ResponseStatusException(HttpStatus.FORBIDDEN, mensagem);
    }

    private ResponseStatusException conflito(String mensagem) {
        return new ResponseStatusException(HttpStatus.CONFLICT, mensagem);
    }

    private ResponseStatusException naoEncontrado(String mensagem) {
        return new ResponseStatusException(HttpStatus.NOT_FOUND, mensagem);
    }
}
