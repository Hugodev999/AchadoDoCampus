package undf.achados_api.repository;

import java.util.Locale;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.FindAndModifyOptions;
import org.springframework.data.mongodb.core.MongoOperations;
import org.springframework.data.mongodb.core.query.Criteria;
import org.springframework.data.mongodb.core.query.Query;
import org.springframework.data.mongodb.core.query.Update;
import org.springframework.stereotype.Repository;

@Repository
public class ProtocoloRepository {

    private final MongoOperations mongo;

    public ProtocoloRepository(MongoOperations mongo) {
        this.mongo = mongo;
    }

    public String proximo() {
        Contador contador = mongo.findAndModify(
                Query.query(Criteria.where("_id").is("achados")),
                new Update().inc("sequencia", 1L),
                FindAndModifyOptions.options().upsert(true).returnNew(true),
                Contador.class, "contadores");
        return String.format(Locale.ROOT, "AC-%04d", contador.sequencia());
    }

    private record Contador(@Id String id, long sequencia) {}
}
