package undf.achados_api.repository;

import java.time.Instant;
import java.util.List;

import org.springframework.data.mongodb.repository.MongoRepository;

import undf.achados_api.model.Item;
import undf.achados_api.model.Status;
import undf.achados_api.model.Tipo;

public interface ItemRepository extends MongoRepository<Item, String> {

    List<Item> findAllByOrderByCriadoEmDesc();

    List<Item> findByTipoOrderByCriadoEmDesc(Tipo tipo);

    List<Item> findByCriadoEmGreaterThanEqual(Instant desde);

    List<Item> findByAutorId(String autorId);

    List<Item> findByTipoAndStatusAndCriadoEmBetweenOrderByCriadoEmDesc(
            Tipo tipo, Status status, Instant inicio, Instant fim);
}
