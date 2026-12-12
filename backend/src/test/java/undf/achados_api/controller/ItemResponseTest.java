package undf.achados_api.controller;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.time.Instant;
import java.util.List;

import org.junit.jupiter.api.Test;

import undf.achados_api.model.Item;
import undf.achados_api.model.Status;
import undf.achados_api.model.Tipo;

class ItemResponseTest {

    private Item item(Tipo tipo) {
        return new Item("item-1", "autor-1", "Ana", tipo, "Mochila", "", "Biblioteca",
                "Outros", Status.ABERTO, Instant.now(), List.of(), List.of("/uploads/foto.jpg"));
    }

    @Test
    void imagensDeItensPerdidosSaoVisiveisParaUsuariosAutenticados() {
        ItemResponse response = ItemResponse.from(item(Tipo.PERDIDO), "outro-usuario");
        assertEquals(List.of("/uploads/foto.jpg"), response.imagens());
    }

    @Test
    void imagensDeItensEncontradosFicamOcultasParaOutrosUsuarios() {
        ItemResponse response = ItemResponse.from(item(Tipo.ENCONTRADO), "outro-usuario");
        assertEquals(List.of(), response.imagens());
    }

    @Test
    void autorPodeVerImagensDoProprioItemEncontrado() {
        ItemResponse response = ItemResponse.from(item(Tipo.ENCONTRADO), "autor-1");
        assertEquals(List.of("/uploads/foto.jpg"), response.imagens());
    }
}
