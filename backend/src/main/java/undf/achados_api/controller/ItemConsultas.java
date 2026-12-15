package undf.achados_api.controller;

import java.text.Normalizer;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

import undf.achados_api.model.Item;
import undf.achados_api.model.Tipo;

/**
 * Regras de busca e de estatística sobre itens. Fica separada do controller
 * (sem dependência do Spring) para poder ser testada sem subir o Mongo.
 */
public final class ItemConsultas {

    private ItemConsultas() {}

    /** Minúsculas e sem acentos: "Cálculo" e "calculo" passam a ser iguais. */
    public static String normalizar(String texto) {
        if (texto == null) {
            return "";
        }
        String semAcento = Normalizer.normalize(texto, Normalizer.Form.NFD)
                .replaceAll("\\p{M}+", "");
        return semAcento.toLowerCase(Locale.ROOT).trim();
    }

    /**
     * Um item combina com a busca quando TODAS as palavras digitadas aparecem
     * nos textos públicos, no protocolo, no local ou na categoria. Busca vazia combina com tudo.
     */
    public static boolean combinaComBusca(Item item, String busca) {
        String termo = normalizar(busca);
        if (termo.isEmpty()) {
            return true;
        }
        String texto = normalizar(String.join(" ",
                nuloParaVazio(ItemResponse.tituloPublico(item)),
                nuloParaVazio(ItemResponse.descricaoPublica(item)),
                nuloParaVazio(item.protocolo()),
                nuloParaVazio(item.local()),
                nuloParaVazio(item.categoria())));
        for (String palavra : termo.split("\\s+")) {
            if (!texto.contains(palavra)) {
                return false;
            }
        }
        return true;
    }

    public static List<Item> filtrar(List<Item> itens, String busca) {
        return itens.stream().filter(i -> combinaComBusca(i, busca)).toList();
    }

    public static EstatisticasResponse estatisticas(List<Item> itens) {
        int perdidos = 0;
        int encontrados = 0;
        Map<String, Integer> porCategoria = new LinkedHashMap<>();
        Map<String, int[]> porLocal = new LinkedHashMap<>(); // [perdidos, encontrados]

        for (Item item : itens) {
            boolean perdido = item.tipo() == Tipo.PERDIDO;
            if (perdido) {
                perdidos++;
            } else {
                encontrados++;
            }
            if (perdido) { // o gráfico por categoria é "Distribuição dos itens perdidos"
                porCategoria.merge(nomeOuOutros(item.categoria()), 1, Integer::sum);
            }
            int[] contagem = porLocal.computeIfAbsent(nomeOuOutros(item.local()), k -> new int[2]);
            contagem[perdido ? 0 : 1]++;
        }

        List<EstatisticasResponse.Categoria> categorias = porCategoria.entrySet().stream()
                .map(e -> new EstatisticasResponse.Categoria(e.getKey(), e.getValue()))
                .sorted(Comparator.comparingInt(EstatisticasResponse.Categoria::total).reversed()
                        .thenComparing(EstatisticasResponse.Categoria::nome))
                .toList();

        List<EstatisticasResponse.Local> locais = porLocal.entrySet().stream()
                .map(e -> new EstatisticasResponse.Local(e.getKey(), e.getValue()[0], e.getValue()[1]))
                .sorted(Comparator.comparingInt((EstatisticasResponse.Local l) -> l.perdidos() + l.encontrados())
                        .reversed()
                        .thenComparing(EstatisticasResponse.Local::nome))
                .toList();

        List<ItemResponse> itensRecentes = itens.stream()
                .sorted(Comparator.comparing(Item::criadoEm).reversed())
                .limit(5)
                .map(ItemResponse::from)
                .toList();
        return new EstatisticasResponse(perdidos, encontrados, categorias, locais, itensRecentes);
    }

    private static String nuloParaVazio(String texto) {
        return texto == null ? "" : texto;
    }

    private static String nomeOuOutros(String nome) {
        return nome == null || nome.isBlank() ? "Outros" : nome.trim();
    }
}
