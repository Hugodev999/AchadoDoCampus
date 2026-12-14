package undf.achados_api.repository;

import java.util.Collection;
import java.util.List;

import org.springframework.data.mongodb.repository.MongoRepository;

import undf.achados_api.model.Comentario;

public interface ComentarioRepository extends MongoRepository<Comentario, String> {
    List<Comentario> findByItemIdOrderByCriadoEmAsc(String itemId);

    void deleteByItemIdIn(Collection<String> itemIds);

    void deleteByAutorId(String autorId);
}
