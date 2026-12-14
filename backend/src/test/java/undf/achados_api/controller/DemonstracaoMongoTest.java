package undf.achados_api.controller;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.nio.file.Path;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.junit.jupiter.api.io.TempDir;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.ApplicationContext;
import org.springframework.data.mongodb.core.MongoTemplate;
import org.springframework.data.mongodb.core.query.Criteria;
import org.springframework.data.mongodb.core.query.Query;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.util.ReflectionTestUtils;

import undf.achados_api.config.DemonstracaoSeed;
import undf.achados_api.model.Item;
import undf.achados_api.model.Perfil;
import undf.achados_api.model.Reivindicacao;
import undf.achados_api.model.Status;
import undf.achados_api.model.StatusReivindicacao;
import undf.achados_api.model.Tipo;
import undf.achados_api.model.Usuario;
import undf.achados_api.repository.ProtocoloRepository;
import undf.achados_api.service.CatalogoCategorias;
import undf.achados_api.storage.ImagemStorageService;

@SpringBootTest
@ActiveProfiles("test")
@EnabledIfEnvironmentVariable(named = "REIVINDICACOES_TEST_MONGO_PORTA", matches = "[0-9]+")
class DemonstracaoMongoTest {

    @Autowired ApplicationContext contexto;
    @Autowired MongoTemplate mongo;
    @Autowired ProtocoloRepository protocolos;
    @Autowired CatalogoCategorias categorias;
    @Autowired PasswordEncoder encoder;
    @TempDir Path temporario;

    @DynamicPropertySource
    static void configurarMongo(DynamicPropertyRegistry registro) throws InterruptedException {
        ReivindicacaoMongoTest.configurarMongo(registro);
    }

    @Test
    void seedIsoladoMantemDadosNoReinicioEResetaApenasAFatiaDemo() throws Exception {
        assertTrue(contexto.getBeansOfType(DemonstracaoSeed.class).isEmpty());
        var imagens = new ImagemStorageService();
        Path pastaUploads = temporario.resolve("uploads");
        ReflectionTestUtils.setField(imagens, "diretorioUploads", pastaUploads.toString());
        String senhaComum = UUID.randomUUID().toString();
        String senhaEquipe = UUID.randomUUID().toString();
        var seed = new DemonstracaoSeed(mongo, encoder, protocolos, imagens, categorias,
                senhaComum, senhaEquipe, "false");

        Item externo = mongo.insert(new Item("fora-do-seed", "externo", "Outra pessoa", Tipo.PERDIDO,
                "Item externo", "", "Biblioteca", "Outros", Status.ABERTO, Instant.now(),
                List.of(), List.of(), null, null, null, null, null));
        seed.run(null);

        assertEquals(6, mongo.count(demo("perdido"), Item.class));
        assertEquals(4, mongo.count(demo("achado"), Item.class));
        assertEquals(4, mongo.count(demo("categorias"), "categorias"));
        assertEquals(5, mongo.count(demo("locais"), "locais"));
        assertEquals(Perfil.USUARIO, mongo.findById("demo-b4a-usuario", Usuario.class).perfil());
        Usuario equipe = mongo.findById("demo-b4a-equipe", Usuario.class);
        assertEquals(Perfil.EQUIPE, equipe.perfil());
        assertTrue(encoder.matches(senhaEquipe, equipe.senhaHash()));
        Reivindicacao pedido = mongo.findById("demo-b4a-reivindicacao", Reivindicacao.class);
        assertEquals(StatusReivindicacao.EM_ANALISE, pedido.status());
        for (Item achado : mongo.find(demo("achado"), Item.class)) {
            assertEquals(Status.DISPONIVEL, achado.status());
            assertNotNull(achado.marca());
            assertNotNull(achado.cor());
            assertNotNull(achado.formato());
            assertNotNull(achado.sinaisParticulares());
            assertTrue(achado.imagens().getFirst().startsWith(ImagemStorageService.URL_PRIVADA));
            assertTrue(imagens.abrirPrivada(achado.imagens().getFirst()).contentLength() < 10_000);
        }

        Item primeiro = mongo.findById(pedido.itemId(), Item.class);
        Path fotoAntiga = imagens.abrirPrivada(primeiro.imagens().getFirst()).getFile().toPath();
        seed.run(null);
        assertEquals(primeiro, mongo.findById(pedido.itemId(), Item.class));
        assertEquals(4, mongo.count(demo("achado"), Item.class));

        new DemonstracaoSeed(mongo, encoder, protocolos, imagens, categorias,
                senhaComum, senhaEquipe, "true").run(null);
        Item refeito = mongo.findById(pedido.itemId(), Item.class);
        assertNotEquals(primeiro.protocolo(), refeito.protocolo());
        assertFalse(java.nio.file.Files.exists(fotoAntiga));
        assertNotNull(mongo.findById(externo.id(), Item.class));
        assertEquals(4, mongo.count(demo("achado"), Item.class));
        assertEquals("Eletrônicos", categorias.nomeCanonico(" eletronicos "));
    }

    private Query demo(String tipo) {
        return Query.query(Criteria.where("_id").regex("^demo-b4a-" + tipo + "-"));
    }
}
