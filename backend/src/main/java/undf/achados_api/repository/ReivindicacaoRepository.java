package undf.achados_api.repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

import org.springframework.data.domain.Sort;
import org.springframework.data.mongodb.core.FindAndModifyOptions;
import org.springframework.data.mongodb.core.MongoOperations;
import org.springframework.data.mongodb.core.query.Criteria;
import org.springframework.data.mongodb.core.query.Query;
import org.springframework.data.mongodb.core.query.Update;
import org.springframework.stereotype.Repository;

import undf.achados_api.model.Item;
import undf.achados_api.model.Reivindicacao;
import undf.achados_api.model.Status;
import undf.achados_api.model.StatusReivindicacao;
import undf.achados_api.model.Tipo;

@Repository
public class ReivindicacaoRepository {

    private final MongoOperations mongo;

    public ReivindicacaoRepository(MongoOperations mongo) {
        this.mongo = mongo;
    }

    public Optional<Reivindicacao> buscar(String id) {
        return Optional.ofNullable(mongo.findById(id, Reivindicacao.class));
    }

    public List<Reivindicacao> listar() {
        return listar(new Query());
    }

    public List<Reivindicacao> listarDoSolicitante(String solicitanteId) {
        return listar(Query.query(Criteria.where("solicitanteId").is(solicitanteId)));
    }

    private List<Reivindicacao> listar(Query consulta) {
        return mongo.find(consulta.with(Sort.by(Sort.Direction.DESC, "criadaEm")), Reivindicacao.class);
    }

    public long contarDoSolicitanteNoItem(String solicitanteId, String itemId) {
        return mongo.count(Query.query(Criteria.where("solicitanteId").is(solicitanteId)
                .and("itemId").is(itemId)), Reivindicacao.class);
    }

    public Reivindicacao inserir(Reivindicacao reivindicacao) {
        return mongo.insert(reivindicacao);
    }

    public Item bloquearCriacaoSeDisponivel(String itemId) {
        // O mesmo documento é escrito na aprovação. A contagem e a disponibilidade
        // não podem ficar desatualizadas entre a leitura e a criação.
        return mongo.findAndModify(achadoComStatus(itemId, Status.DISPONIVEL),
                new Update().inc("versaoReivindicacoes", 1L), Item.class);
    }

    public Item alterarStatusItem(String itemId, Status esperado, Status novo) {
        return mongo.findAndModify(achadoComStatus(itemId, esperado),
                new Update().set("status", novo), FindAndModifyOptions.options().returnNew(true), Item.class);
    }

    private Query achadoComStatus(String itemId, Status status) {
        return Query.query(Criteria.where("_id").is(itemId).and("tipo").is(Tipo.ENCONTRADO)
                .and("status").is(status));
    }

    public Reivindicacao alterarStatus(String id, StatusReivindicacao esperado, StatusReivindicacao novo,
            String justificativa, Instant agora) {
        Update alteracao = new Update().set("status", novo).set("atualizadaEm", agora);
        switch (novo) {
            case APROVADA -> alteracao.set("analisadaEm", agora);
            case RECUSADA -> alteracao.set("analisadaEm", agora).set("justificativaRecusa", justificativa);
            case PROPRIEDADE_CONFIRMADA -> alteracao.set("propriedadeConfirmadaEm", agora);
            case CONCLUIDA -> alteracao.set("concluidaEm", agora);
            case CANCELADA -> alteracao.set("canceladaEm", agora);
            case EM_ANALISE -> throw new IllegalArgumentException("Use a criação para iniciar a análise.");
        }
        Query filtro = Query.query(Criteria.where("_id").is(id).and("status").is(esperado));
        return mongo.findAndModify(filtro, alteracao, FindAndModifyOptions.options().returnNew(true),
                Reivindicacao.class);
    }
}
