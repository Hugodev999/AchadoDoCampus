package undf.achados_api.controller;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

import java.time.Instant;
import java.util.List;

import org.junit.jupiter.api.Test;

import undf.achados_api.model.Item;
import undf.achados_api.model.Status;
import undf.achados_api.model.Tipo;

class ItemResponseTest {

    private Item item(Tipo tipo) {
        return new Item("item-1", "autor-1", "Ana", tipo, "Mochila", "", "Biblioteca",
                "Outros", Status.ABERTO, Instant.now(), List.of(), List.of("/uploads/foto.jpg"),
                null, null, null, null, null);
    }

    @Test
    void imagensDeItensPerdidosSaoVisiveisParaUsuariosAutenticados() {
        ItemResponse response = ItemResponse.from(item(Tipo.PERDIDO));
        assertEquals(List.of("/uploads/foto.jpg"), response.imagens());
    }

    @Test
    void respostaPublicaDeAchadoLegadoOmiteFotosETextosOriginais() {
        ItemResponse response = ItemResponse.from(item(Tipo.ENCONTRADO));
        assertNull(response.imagens());
        assertEquals("Item encontrado", response.titulo());
    }
}
