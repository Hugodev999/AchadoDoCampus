package undf.achados_api.config;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.mongodb.MongoDatabaseFactory;
import org.springframework.data.mongodb.MongoTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

@Configuration
public class MongoTransactionConfig {

    @Bean
    TransactionTemplate transacoesMongo(MongoDatabaseFactory factory) {
        return new TransactionTemplate(new MongoTransactionManager(factory));
    }
}
