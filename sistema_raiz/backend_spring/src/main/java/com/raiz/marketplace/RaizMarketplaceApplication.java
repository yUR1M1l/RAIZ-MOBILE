package com.raiz.marketplace;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class RaizMarketplaceApplication {

    public static void main(String[] args) {
        SpringApplication.run(RaizMarketplaceApplication.class, args);
        System.out.println("==========================================================");
        System.out.println("🌿 RAIZ MARKETPLACE — BACKEND SPRING BOOT INICIADO! 🌿");
        System.out.println("📡 Endpoints da API: http://localhost:8080/api");
        System.out.println("📖 Swagger UI: http://localhost:8080/swagger-ui.html");
        System.out.println("🗄️ Console H2: http://localhost:8080/h2-console");
        System.out.println("==========================================================");
    }
}
