package undf.achados_api.repository;

import java.util.List;
import java.util.Optional;

import org.springframework.data.mongodb.repository.MongoRepository;

import undf.achados_api.model.Notificacao;

public interface NotificacaoRepository extends MongoRepository<Notificacao, String> {

    List<Notificacao> findByUsuarioIdOrderByCriadaEmDesc(String usuarioId);

    List<Notificacao> findByUsuarioIdAndLidaFalse(String usuarioId);

    long countByUsuarioIdAndLidaFalse(String usuarioId);

    Optional<Notificacao> findByIdAndUsuarioId(String id, String usuarioId);

    void deleteByUsuarioId(String usuarioId);

    void deleteByItemIdIn(List<String> itemIds);
}
