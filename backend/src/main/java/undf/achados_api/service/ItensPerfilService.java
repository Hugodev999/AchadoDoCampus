package undf.achados_api.service;

import java.time.Instant;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;

import org.springframework.data.mongodb.core.FindAndModifyOptions;
import org.springframework.data.mongodb.core.MongoTemplate;
import org.springframework.data.mongodb.core.query.Criteria;
import org.springframework.data.mongodb.core.query.Query;
import org.springframework.data.mongodb.core.query.Update;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import undf.achados_api.model.Item;
import undf.achados_api.model.ItemSalvo;
import undf.achados_api.model.Status;
import undf.achados_api.model.Tipo;
import undf.achados_api.repository.ItemRepository;
import undf.achados_api.repository.ItemSalvoRepository;

@Service
public class ItensPerfilService {
    private final ItemRepository itens;
    private final ItemSalvoRepository salvos;
    private final MongoTemplate mongo;

    public ItensPerfilService(ItemRepository itens, ItemSalvoRepository salvos, MongoTemplate mongo) {
        this.itens = itens;
        this.salvos = salvos;
        this.mongo = mongo;
    }

    public List<Item> meus(String usuarioId) {
        return itens.findByAutorId(usuarioId).stream()
                .sorted(Comparator.comparing(Item::criadoEm, Comparator.nullsLast(Comparator.reverseOrder())))
                .toList();
    }

    public List<Item> salvos(String usuarioId) {
        List<String> ids = salvos.findByUsuarioIdOrderBySalvoEmDesc(usuarioId)
                .stream().map(ItemSalvo::itemId).toList();
        if (ids.isEmpty()) {
            return List.of();
        }
        Map<String, Item> porId = new HashMap<>();
        itens.findAllById(ids).forEach(item -> porId.put(item.id(), item));
        return ids.stream().map(porId::get).filter(Objects::nonNull).toList();
    }

    public void salvar(String usuarioId, String itemId) {
        if (!itens.existsById(itemId)) {
            throw naoEncontrado();
        }
        String id = chave(usuarioId, itemId);
        mongo.upsert(Query.query(Criteria.where("_id").is(id)),
                new Update().setOnInsert("usuarioId", usuarioId)
                        .setOnInsert("itemId", itemId)
                        .setOnInsert("salvoEm", Instant.now()), ItemSalvo.class);
    }

    public void removerSalvo(String usuarioId, String itemId) {
        salvos.deleteById(chave(usuarioId, itemId));
    }

    public void excluirSalvosDaConta(String usuarioId, List<String> itensExcluidos) {
        salvos.deleteByUsuarioId(usuarioId);
        if (!itensExcluidos.isEmpty()) {
            salvos.deleteByItemIdIn(itensExcluidos);
        }
    }

    public Item resolverPerdido(String usuarioId, String itemId) {
        Criteria filtro = Criteria.where("_id").is(itemId).and("autorId").is(usuarioId).and("tipo").is(Tipo.PERDIDO);
        Item atualizado = mongo.findAndModify(Query.query(filtro),
                Update.update("status", Status.RESOLVIDO), FindAndModifyOptions.options().returnNew(true), Item.class);
        if (atualizado == null) {
            throw naoEncontrado();
        }
        return atualizado;
    }

    private static String chave(String usuarioId, String itemId) {
        return usuarioId.length() + ":" + usuarioId + itemId;
    }

    private static ResponseStatusException naoEncontrado() {
        return new ResponseStatusException(HttpStatus.NOT_FOUND, "Item não encontrado.");
    }
}
