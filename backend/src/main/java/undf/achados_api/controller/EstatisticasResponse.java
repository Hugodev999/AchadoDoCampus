package undf.achados_api.controller;

import java.util.List;

public record EstatisticasResponse(
        int perdidos,
        int encontrados,
        List<Categoria> categorias,
        List<Local> locais,
        List<ItemResponse> itensRecentes) {

    public record Categoria(String nome, int total) {}

    public record Local(String nome, int perdidos, int encontrados) {}
}
