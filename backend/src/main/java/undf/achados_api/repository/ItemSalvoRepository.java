package undf.achados_api.repository;

import java.util.List;

import org.springframework.data.mongodb.repository.MongoRepository;

import undf.achados_api.model.ItemSalvo;

public interface ItemSalvoRepository extends MongoRepository<ItemSalvo, String> {
    List<ItemSalvo> findByUsuarioIdOrderBySalvoEmDesc(String usuarioId);

    void deleteByUsuarioId(String usuarioId);

    void deleteByItemIdIn(List<String> itemIds);
}
