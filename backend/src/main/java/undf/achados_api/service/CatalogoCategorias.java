package undf.achados_api.service;

import java.text.Normalizer;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

import org.springframework.stereotype.Component;

// Usado pela API para localizar o nome canônico da categoria no cadastro de itens.
@Component
public class CatalogoCategorias {

    private static final List<String> NOMES = List.of("Eletrônicos", "Documentos", "Vestuário", "Outros");
    private final Map<String, String> porChave = new HashMap<>();

    public CatalogoCategorias() {
        NOMES.forEach(nome -> porChave.put(chave(nome), nome));
    }

    public List<String> nomes() {
        return NOMES;
    }

    public String nomeCanonico(String categoria) {
        return porChave.getOrDefault(chave(categoria), categoria);
    }

    private String chave(String nome) {
        return Normalizer.normalize(nome.strip(), Normalizer.Form.NFD)
                .replaceAll("\\p{M}+", "").toLowerCase(Locale.ROOT);
    }
}
