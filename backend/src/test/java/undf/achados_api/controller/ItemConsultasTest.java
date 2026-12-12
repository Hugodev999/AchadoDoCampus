package undf.achados_api.controller;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;

import org.junit.jupiter.api.Test;

import undf.achados_api.model.Item;
import undf.achados_api.model.Status;
import undf.achados_api.model.Tipo;

class ItemConsultasTest {

    private static Item item(Tipo tipo, String titulo, String descricao, String local, String categoria) {
        return new Item(null, "u1", "Ana", tipo, titulo, descricao, local, categoria,
                Status.ABERTO, Instant.now(), new ArrayList<>(), List.of(), null, null, null, null, null);
    }

    @Test
    void buscaIgnoraAcentoEMaiuscula() {
        Item caderno = item(Tipo.PERDIDO, "Caderno de Cálculo", "", "Biblioteca", "Outros");
        assertTrue(ItemConsultas.combinaComBusca(caderno, "calculo"));
        assertTrue(ItemConsultas.combinaComBusca(caderno, "CÁLCULO"));
    }

    @Test
    void buscaExigeTodasAsPalavras() {
        Item mochila = item(Tipo.PERDIDO, "Mochila preta", "com zíper azul", "Bloco A", "Outros");
        assertTrue(ItemConsultas.combinaComBusca(mochila, "mochila preta"));
        assertTrue(ItemConsultas.combinaComBusca(mochila, "preta bloco"));
        assertFalse(ItemConsultas.combinaComBusca(mochila, "mochila vermelha"));
    }

    @Test
    void buscaVaziaOuNulaCombinaComTudo() {
        Item chave = item(Tipo.ENCONTRADO, "Chaves", null, "RU", "Outros");
        assertTrue(ItemConsultas.combinaComBusca(chave, null));
        assertTrue(ItemConsultas.combinaComBusca(chave, "   "));
    }

    @Test
    void buscaTrataCaracteresEspeciaisComoTexto() {
        Item chave = item(Tipo.ENCONTRADO, "Chaves", null, "RU", "Outros");
        assertFalse(ItemConsultas.combinaComBusca(chave, ".*"));
    }

    @Test
    void buscaUsaProtocoloEOmiteTextosDeAchadosLegados() {
        Item legado = item(Tipo.ENCONTRADO, "Chaves", "Chaveiro dourado", "RU", "Outros");
        assertFalse(ItemConsultas.combinaComBusca(legado, "dourado"));
        assertTrue(ItemConsultas.combinaComBusca(legado, "RU"));

        Item achado = new Item(null, "u1", "Ana", Tipo.ENCONTRADO, "Chaves", "", "RU", "Outros",
                Status.DISPONIVEL, Instant.now(), List.of(), List.of(), "AC-0001",
                "Fabricante", "Dourado", "Redondo", "Risco");
        assertTrue(ItemConsultas.combinaComBusca(achado, "ac-0001"));
        assertFalse(ItemConsultas.combinaComBusca(achado, "fabricante"));
        assertFalse(ItemConsultas.combinaComBusca(achado, "dourado"));
        assertFalse(ItemConsultas.combinaComBusca(achado, "redondo"));
        assertFalse(ItemConsultas.combinaComBusca(achado, "risco"));
    }

    @Test
    void estatisticasContamPorTipoCategoriaELocal() {
        List<Item> itens = List.of(
                item(Tipo.PERDIDO, "iPhone", "", "Biblioteca", "Eletrônicos"),
                item(Tipo.ENCONTRADO, "Fone", "", "Biblioteca", "Eletrônicos"),
                item(Tipo.PERDIDO, "Carteira", "", "Bloco A", "Documentos"),
                item(Tipo.PERDIDO, "Boné", "", "Bloco A", " "));

        EstatisticasResponse r = ItemConsultas.estatisticas(itens);

        assertEquals(3, r.perdidos());
        assertEquals(1, r.encontrados());
        // categorias contam só itens PERDIDOS (o fone encontrado não entra)
        assertEquals(3, r.categorias().stream().mapToInt(EstatisticasResponse.Categoria::total).sum());
        assertTrue(r.categorias().stream().anyMatch(c -> c.nome().equals("Eletrônicos") && c.total() == 1));
        assertTrue(r.categorias().stream().anyMatch(c -> c.nome().equals("Outros") && c.total() == 1));
        assertEquals(2, r.locais().size());
        EstatisticasResponse.Local biblioteca = r.locais().stream()
                .filter(l -> l.nome().equals("Biblioteca")).findFirst().orElseThrow();
        assertEquals(1, biblioteca.perdidos());
        assertEquals(1, biblioteca.encontrados());
    }

    @Test
    void estatisticasSemItensRetornamZeros() {
        EstatisticasResponse r = ItemConsultas.estatisticas(List.of());
        assertEquals(0, r.perdidos());
        assertEquals(0, r.encontrados());
        assertTrue(r.categorias().isEmpty());
        assertTrue(r.locais().isEmpty());
    }
}
