package undf.achados_api.config;

import java.nio.file.Path;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.ResourceHandlerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

@Configuration
public class UploadResourceConfig implements WebMvcConfigurer {

    @Value("${app.upload.dir:uploads}")
    private String diretorioUploads;

    @Override
    public void addResourceHandlers(ResourceHandlerRegistry registry) {
        String localizacao = Path.of(diretorioUploads).toAbsolutePath().normalize().toUri().toString();
        if (!localizacao.endsWith("/")) {
            localizacao += "/";
        }
        registry.addResourceHandler("/uploads/**").addResourceLocations(localizacao);
    }
}
