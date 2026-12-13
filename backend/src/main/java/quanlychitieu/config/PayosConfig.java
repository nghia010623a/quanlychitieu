package quanlychitieu.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import vn.payos.PayOS;

@Configuration
public class PayosConfig {
    @Bean
    PayOS payOS(
            @Value("${payos.client-id:missing-client-id}") String clientId,
            @Value("${payos.api-key:missing-api-key}") String apiKey,
            @Value("${payos.checksum-key:missing-checksum-key}") String checksumKey) {
        return new PayOS(clientId, apiKey, checksumKey);
    }
}
