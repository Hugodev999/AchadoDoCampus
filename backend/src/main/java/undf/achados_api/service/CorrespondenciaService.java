package undf.achados_api.service;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Comparator;
import java.util.List;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import undf.achados_api.controller.ItemConsultas;
import undf.achados_api.dto.CorrespondenciaResponse;
import undf.achados_api.model.Item;
import undf.achados_api.model.Status;
import undf.achados_api.model.Tipo;
import undf.achados_api.repository.ItemRepository;

@Service
public class CorrespondenciaService {

    private final ItemRepository itens;
    private final long janelaDias;

    public CorrespondenciaService(ItemRepository itens,
            @Value("${app.correspondencias.janela-dias:7}") long janelaDias) {
        this.itens = itens;
        this.janelaDias = janelaDias;
    }

    public List<CorrespondenciaResponse> sugerir(Item perdido) {
        String categoria = ItemConsultas.normalizar(perdido.categoria());
        if (perdido.tipo() != Tipo.PERDIDO || perdido.status() == Status.RESOLVIDO
                || perdido.criadoEm() == null || categoria.isEmpty()) {
            return List.of();
        }
        Instant data = perdido.criadoEm();
        String local = ItemConsultas.normalizar(perdido.local());
        return itens.findByTipoAndStatusAndCriadoEmBetweenOrderByCriadoEmDesc(
                        Tipo.ENCONTRADO, Status.DISPONIVEL,
                        data.minus(janelaDias, ChronoUnit.DAYS), data.plus(janelaDias, ChronoUnit.DAYS))
                .stream()
                .filter(achado -> categoria.equals(ItemConsultas.normalizar(achado.categoria())))
                .map(achado -> new CorrespondenciaResponse(achado.id(), achado.local(),
                        !local.isEmpty() && local.equals(ItemConsultas.normalizar(achado.local()))))
                .sorted(Comparator.comparing(CorrespondenciaResponse::mesmoLocal).reversed())
                .limit(1)
                .toList();
    }
}
