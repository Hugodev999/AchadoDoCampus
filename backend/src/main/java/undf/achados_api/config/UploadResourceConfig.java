package undf.achados_api.config;

import java.nio.file.Path;

import org.springframework.context.annotation.Configuration;
import org.springframework.http.CacheControl;
import org.springframework.web.servlet.config.annotation.ResourceHandlerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

import undf.achados_api.storage.ImagemStorageService;

@Configuration
public class UploadResourceConfig implements WebMvcConfigurer {

    private final ImagemStorageService imagens;

    public UploadResourceConfig(ImagemStorageService imagens) {
        this.imagens = imagens;
    }

    @Override
    public void addResourceHandlers(ResourceHandlerRegistry registry) {
        registry.addResourceHandler(ImagemStorageService.URL_PUBLICA + "**")
                .addResourceLocations(localizacao(imagens.diretorio(false)));
        registry.addResourceHandler(ImagemStorageService.URL_PRIVADA + "**")
                .addResourceLocations(localizacao(imagens.diretorio(true)))
                .setCacheControl(CacheControl.noStore());
    }

    private String localizacao(Path diretorio) {
        String uri = diretorio.toUri().toString();
        return uri.endsWith("/") ? uri : uri + "/";
    }
}
